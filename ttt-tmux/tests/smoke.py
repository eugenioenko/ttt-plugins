"""Run with python3 tests/smoke.py /path/to/bin/ttt. Uses real, isolated tmux servers."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

PLUGIN = Path(__file__).resolve().parents[1] / "init.lua"
SHOW = 'exec "tmux: Show Sessions"'
FIRST_ROW = "click 3 6"
MENU = "click 39 6; wait 200"
OPEN_PANEL = MENU + "; key enter"
OPEN_EDITOR = MENU + "; key down; key enter"
RENAME = MENU + "; key down; key down; key enter"
DETACH = MENU + "; key down; key down; key down; key enter"
DEFAULT_EDITOR = 'exec "Open in Editor by Default"'
DEFAULT_PANEL = 'exec "Open in Panel by Default"'
KILL = MENU + "; key up; key enter"


class Sandbox:
    def __init__(self, binary):
        self.binary = binary
        # Unix socket paths are limited to about 100 bytes.
        self.root = Path(tempfile.mkdtemp(prefix="tx", dir="/tmp"))
        for name in ("home", "config", "workspace", "launch"):
            (self.root / name).mkdir()
        (self.root / "config/state.json").write_text(json.dumps({"sidebarWidth": 40}))
        self.env = {k: v for k, v in os.environ.items() if k not in ("TMUX", "TMUX_PANE")}
        self.env.update(HOME=str(self.root / "home"), XDG_CONFIG_HOME=str(self.root / "home"),
                        TTT_CONFIG_DIR=str(self.root / "config"), TMUX_TMPDIR=str(self.root), SHELL="/bin/sh")
        self.socket = []
        self.processes = []

    def tmux(self, *args, check=True):
        result = subprocess.run(["tmux", "-u", *self.socket, "-f", "/dev/null", *args],
                                env=self.env, capture_output=True, text=True)
        assert not check or result.returncode == 0, result.stderr
        return result.stdout.strip()

    def names(self):
        return self.tmux("list-sessions", "-F", "#{session_name}", check=False).splitlines()

    def start(self, script, show=SHOW, **env):
        self.screen = self.root / "screen.txt"
        process = subprocess.Popen(
            [self.binary, "--size", "110x24", "--plugin", str(PLUGIN), "--exec",
             f"{show}; {script}; screenshot {self.screen}; quit", str(self.root / "workspace")],
            cwd=self.root / "launch", env={**self.env, **env}, stderr=subprocess.PIPE, text=True)
        self.processes.append(process)
        return process

    def finish(self, process):
        _, err = process.communicate(timeout=30)
        assert process.returncode == 0, err
        return self.screen.read_text()

    def run(self, script, show=SHOW, **env):
        return self.finish(self.start(script, show, **env))

    def close(self):
        for process in self.processes:
            if process.poll() is None:
                process.kill()
            process.communicate()
        self.tmux("kill-server", check=False)
        shutil.rmtree(self.root, ignore_errors=True)


def wait_until(check, message):
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        if check():
            return
        time.sleep(0.05)
    raise AssertionError(message)


def test_new_uses_workspace_and_survives_quit(box):
    box.run('wait-for "No tmux sessions"; key enter; wait-for "⏵ tmux"; wait 1000; ' + FIRST_ROW + "; wait 500")
    assert box.names() == ["0"], box.names()
    assert box.tmux("show-options", "-v", "-t", "$0", "status") == "off"
    assert box.tmux("show-options", "-gv", "status") == "on", "changed the status bar for every session"
    assert box.tmux("display-message", "-p", "-t", "$0", "#{pane_current_path}") == str(box.root / "workspace")
    wait_until(lambda: box.tmux("list-clients") == "", "quitting ttt left a client attached")


def test_new_tab_is_reused(box):
    process = box.start('wait-for "No tmux sessions"; key enter; wait-for "⏵ tmux"; wait 1000; '
                        + FIRST_ROW + "; wait 2000")
    wait_until(lambda: box.tmux("list-clients", check=False), "new session was not attached")
    time.sleep(2)
    clients = box.tmux("list-clients").splitlines()
    box.finish(process)
    assert len(clients) == 1, clients


def test_open_focuses_existing_tab_and_detach_keeps_session(box):
    box.tmux("new-session", "-d", "-s", "work")
    screen = box.run(f'wait-for work; {FIRST_ROW}; wait-for "[work]"; {FIRST_ROW}; wait 500')
    assert screen.splitlines()[2].count("⏵ work") == 1, screen
    screen = box.run(f'wait-for work; {FIRST_ROW}; wait-for "[work]"; {DETACH}; wait 500')
    assert "⏵ work" not in screen and "│ work " in screen, screen
    assert box.names() == ["work"]


def test_open_in_moves_the_session(box):
    box.tmux("new-session", "-d", "-s", "work")
    in_panel = f'wait-for work; {OPEN_PANEL}; wait-for "[>1]"; wait 500; {FIRST_ROW}; wait 500'
    screen = box.run(in_panel)
    assert "[>1]" in screen and "[>2]" not in screen and "⏵ work" not in screen, screen

    ready = box.root / "ready.txt"
    process = box.start(f'wait-for work; {FIRST_ROW}; wait-for "⏵ work"; wait 500; {OPEN_PANEL}; wait-for "[>1]"; '
                        f'wait 500; screenshot {ready}; wait 2000')
    wait_until(ready.exists, "session did not move to the bottom panel")
    clients = box.tmux("list-clients").splitlines()
    screen = box.finish(process)
    assert "⏵ work" not in screen and len(clients) == 1, (clients, screen)

    ready.unlink()
    process = box.start(f'{in_panel}; {OPEN_EDITOR}; wait-for "⏵ work"; wait 500; '
                        f'screenshot {ready}; wait 2000')
    wait_until(ready.exists, "session did not move to an editor tab")
    clients = box.tmux("list-clients").splitlines()
    screen = box.finish(process)
    assert "[>1]" not in screen and len(clients) == 1, (clients, screen)
    assert box.names() == ["work"]


def test_menu_checks_the_default(box):
    menu = "; wait 300; click 38 2; wait 300"
    for default, label in ((DEFAULT_PANEL, "Panel"), (DEFAULT_EDITOR, "Editor")):
        for script in (f'wait-for "No tmux sessions"; {default}{menu}', f'wait-for "No tmux sessions"{menu}'):
            screen = box.run(script)
            checked = [line for line in screen.splitlines() if "✓" in line]
            assert len(checked) == 1 and f"Open in {label} by Default" in checked[0], screen


def test_default_location_is_saved(box):
    box.run(f'wait-for "No tmux sessions"; {DEFAULT_PANEL}; wait-for "open in: Panel"')
    screen = box.run('wait-for "No tmux sessions"; key enter; wait-for "[>1]"; wait 1000; '
                     + FIRST_ROW + "; wait 500")
    assert "[>1]" in screen and "[>2]" not in screen and "⏵" not in screen, screen
    assert box.names() == ["0"], box.names()
    screen = box.run(f'wait-for "│ 0 "; {FIRST_ROW}; wait-for "[>1]"; wait 500; {DETACH}; wait 500')
    assert "⏵" not in screen and "Diagnostics" not in screen, screen
    assert box.names() == ["0"], box.names()
    screen = box.run(f'wait-for "│ 0 "; {DEFAULT_EDITOR}; wait-for "open in: Editor"; {FIRST_ROW}; wait-for "⏵ 0"')
    assert "Diagnostics" not in screen, screen


def test_rename_is_literal(box):
    box.tmux("new-session", "-d", "-s", "work")
    marker = box.root / "ran"
    name = f"a#(touch {marker})é"
    box.run(f'wait-for work; {RENAME}; wait-for "Rename tmux"; key ctrl+a; type {name}; key enter; wait-for "a#(touch"')
    assert box.names() == [name], box.names()
    time.sleep(0.3)
    assert not marker.exists(), "rename ran a tmux format command"


def test_rename_error_stays_in_dialog(box):
    box.tmux("new-session", "-d", "-s", "work")
    box.tmux("new-session", "-d", "-s", "zeta")
    screen = box.run(f'wait-for zeta; {RENAME}; wait-for "Rename tmux"; key ctrl+a; type zeta; key enter; '
                     'wait-for "duplicate session"')
    assert "Rename tmux Session" in screen, screen
    assert box.names() == ["work", "zeta"]


def test_kill_asks_first(box):
    box.tmux("new-session", "-d", "-s", "work")
    box.tmux("new-session", "-d", "-s", "zeta")
    box.run(f'wait-for zeta; {KILL}; wait-for "Kill tmux session"; key enter; wait 500')
    assert box.names() == ["work", "zeta"], "Cancel killed the session"
    box.run(f'wait-for zeta; {KILL}; wait-for "Kill tmux session"; key tab; key enter; wait 800')
    assert box.names() == ["zeta"], box.names()


def test_inline_kill_asks_first(box):
    box.tmux("new-session", "-d", "-s", "work")
    screen = box.run("wait-for work")
    lines = screen.splitlines()
    y, row = next((y, row) for y, row in enumerate(lines) if "│ work " in row)
    assert "✕ ⋮" in row, row
    click = f"click {row.index('✕')} {y}"
    box.run(f'wait-for work; {click}; wait-for "Kill tmux session"; key enter')
    assert box.names() == ["work"], "Cancel killed the session"
    box.run(f'wait-for work; {click}; wait-for "Kill tmux session"; key tab; key enter; '
            'wait-for "No tmux sessions"')
    assert box.names() == [], box.names()


def test_reused_session_id_is_not_killed(box):
    box.tmux("new-session", "-d", "-s", "work")
    ready = box.root / "ready.txt"
    process = box.start(f'wait-for "work"; screenshot {ready}; wait 2500; {KILL}; wait-for "has ended"')
    wait_until(ready.exists, "session list did not load")
    box.tmux("kill-server")
    wait_until(lambda: not box.names(), "server did not stop")
    box.tmux("new-session", "-d", "-s", "other")
    assert box.tmux("list-sessions", "-F", "#{session_id}") == "$0"
    box.finish(process)
    assert box.names() == ["other"], box.names()


def test_own_session_and_group_are_protected(box):
    box.socket = ["-S", str(box.root / "custom,sock")]
    box.tmux("new-session", "-d", "-s", "work")
    box.tmux("new-session", "-d", "-t", "work", "-s", "grouped")
    env = {"TMUX": box.tmux("display-message", "-p", "-t", "work", "#{socket_path},#{pid},0"),
           "TMUX_PANE": box.tmux("display-message", "-p", "-t", "work", "#{pane_id}")}
    for action in (FIRST_ROW, KILL):
        screen = box.run(f'wait-for grouped; {action}; wait-for "ttt is running in"', **env)
        assert "⏵" not in screen, screen
    assert box.names() == ["grouped", "work"]


def test_nested_open_uses_the_same_server(box):
    box.socket = ["-S", str(box.root / "custom,sock")]
    box.tmux("new-session", "-d", "-s", "host")
    box.tmux("new-session", "-d", "-s", "able")
    env = {"TMUX": box.tmux("display-message", "-p", "-t", "host", "#{socket_path},#{pid},0"),
           "TMUX_PANE": box.tmux("display-message", "-p", "-t", "host", "#{pane_id}")}
    box.run(f'wait-for host; {FIRST_ROW}; wait-for "[able]"', **env)
    assert box.tmux("show-options", "-v", "-t", "able", "status") == "", "changed an existing session"


def test_detach_all_keeps_sessions(box):
    box.tmux("new-session", "-d", "-s", "work")
    box.tmux("new-session", "-d", "-s", "zeta")
    screen = box.run('wait-for zeta; click 3 6; wait-for "⏵ work"; wait 300; click 3 7; wait-for "⏵ zeta"; '
                     'wait 300; exec "Detach All"; wait 800')
    assert "⏵" not in screen, screen
    assert sorted(box.names()) == ["work", "zeta"]


def test_kill_all_asks_first_and_spares_new_sessions(box):
    box.tmux("new-session", "-d", "-s", "work")
    box.tmux("new-session", "-d", "-s", "zeta")
    box.run('wait-for zeta; exec "Kill All"; wait-for "sessions (2)"; key enter; wait 500')
    assert sorted(box.names()) == ["work", "zeta"], "Cancel killed sessions"

    ready = box.root / "ready.txt"
    process = box.start('wait-for zeta; exec "Kill All"; wait-for "sessions (2)"; '
                        f'screenshot {ready}; wait 2000; key tab; key enter; wait 1000')
    wait_until(ready.exists, "confirmation did not open")
    box.tmux("new-session", "-d", "-s", "later")
    box.finish(process)
    assert box.names() == ["later"], box.names()


def test_kill_all_spares_own_session_and_group(box):
    box.tmux("new-session", "-d", "-s", "host")
    box.tmux("new-session", "-d", "-t", "host", "-s", "grouped")
    box.tmux("new-session", "-d", "-s", "work")
    env = {"TMUX": box.tmux("display-message", "-p", "-t", "host", "#{socket_path},#{pid},0"),
           "TMUX_PANE": box.tmux("display-message", "-p", "-t", "host", "#{pane_id}")}
    box.run('wait-for work; exec "Kill All"; wait-for "sessions (1)"; key tab; key enter; wait 1000', **env)
    assert sorted(box.names()) == ["grouped", "host"], box.names()
    box.run('wait-for host; exec "Kill All"; wait-for "No tmux sessions to kill"', **env)


def test_kill_all_before_the_panel_renders(box):
    box.tmux("new-session", "-d", "-s", "host")
    box.tmux("new-session", "-d", "-s", "work")
    env = {"TMUX": box.tmux("display-message", "-p", "-t", "host", "#{socket_path},#{pid},0"),
           "TMUX_PANE": box.tmux("display-message", "-p", "-t", "host", "#{pane_id}")}
    box.run('exec "Kill All"; wait-for "Kill all tmux sessions"; key tab; key enter; wait 1000',
            show="wait-for Explore", **env)
    assert box.names() == ["host"], box.names()


def test_rename_does_not_touch_a_reused_session_id(box):
    box.tmux("new-session", "-d", "-s", "work")
    ready = box.root / "ready.txt"
    process = box.start(f'wait-for work; {RENAME}; wait-for "Rename tmux"; screenshot {ready}; wait 2500; '
                        'key ctrl+a; type renamed; key enter; wait 800')
    wait_until(ready.exists, "rename dialog did not open")
    box.tmux("kill-server")
    wait_until(lambda: not box.names(), "server did not stop")
    box.tmux("new-session", "-d", "-s", "other")
    screen = box.finish(process)
    assert box.names() == ["other"], box.names()
    assert "has ended" in screen, screen


def test_names_match_tmux(box):
    box.tmux("new-session", "-d")
    box.tmux("new-session", "-d")
    box.tmux("new-session", "-d", "-s", "named")
    box.tmux("rename-session", "-t", "$1", "renamed")
    screen = box.run("wait-for named")
    rows = sorted(line[1:37].strip() for line in screen.splitlines()[6:9])
    assert rows == sorted(box.names()) == ["0", "named", "renamed"], rows


def test_missing_tmux(box):
    (box.root / "bin").mkdir()
    box.run('wait-for "tmux is not installed"', PATH=str(box.root / "bin"))


def main():
    binary = str(Path(sys.argv[1]).resolve())
    for name, test in list(globals().items()):
        if name.startswith("test_"):
            box = Sandbox(binary)
            try:
                test(box)
                print("ok", name)
            finally:
                box.close()


if __name__ == "__main__":
    main()
