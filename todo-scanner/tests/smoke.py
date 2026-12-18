"""Run with python3 tests/smoke.py /path/to/ttt and ripgrep on PATH."""

import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

PLUGIN = Path(__file__).resolve().parents[1] / "plugin.lua"


def scan(binary, parent, folders, marker, actions=""):
    with tempfile.TemporaryDirectory() as config:
        script = (
            f'panel plugin.todo-scanner; wait-for "{marker}"; screenshot panel.txt; '
            f'{actions}debug state.json; quit'
        )
        subprocess.run(
            [binary, "--size", "115x36", "--plugin", PLUGIN, *folders, "--exec", script],
            cwd=parent, env={**os.environ, "TTT_CONFIG_DIR": config}, check=True, timeout=15,
        )
        return (parent / "panel.txt").read_text(), json.loads((parent / "state.json").read_text())


def main(binary):
    with tempfile.TemporaryDirectory() as tmp:
        parent = Path(tmp).resolve()
        selected = parent / "chosen dir"
        source = selected / "src" / "main.go"
        source.parent.mkdir(parents=True)
        source.write_text("package selected\n\n// TODO: inside-selected\n")
        (parent / "parent.go").write_text("// TODO: parent-only\n")
        (parent / "sibling").mkdir()
        (parent / "sibling/main.go").write_text("// FIXME: sibling-only\n")
        (parent / "empty").mkdir()

        screen, state = scan(binary, parent, [selected.name], "inside-selected",
                             'key down; key enter; wait-for "package selected"; ')
        assert "parent-only" not in screen and "sibling-only" not in screen, screen
        assert str(source.relative_to(selected)) in screen and str(source) not in screen, screen
        assert Path(state["buffer"]["path"]) == source, state["buffer"]
        assert state["cursor"]["line"] == 2, state["cursor"]  # zero-based

        folders = [selected.name, selected / "src", "sibling"]
        screen, _ = scan(binary, parent, folders, "sibling-only")
        assert screen.count("inside-selected") == 1 and "parent-only" not in screen, screen

        workspace = parent / "partial.ttt"
        workspace.write_text(json.dumps({"folders": [{"path": selected.name}, {"path": "missing"}]}))
        screen, state = scan(binary, parent, ["--workspace", workspace], "Scan incomplete",
                             'key r; wait-for "inside-selected"; screenshot refreshed.txt; ')
        for panel in (screen, (parent / "refreshed.txt").read_text()):
            assert "Scan incomplete" in panel and "inside-selected" in panel, panel
            assert "No TODOs found" not in panel, panel
        assert sum("Scan incomplete" in line and "missing" in line for line in state["output"]) == 2

        source.unlink()
        screen, _ = scan(binary, parent, ["--workspace", workspace], "Scan incomplete")
        assert "No TODOs found" not in screen, screen

        scan(binary, parent, ["empty"], "No TODOs found")
        scan(binary, parent, ["--welcome"], "No workspace folders open")


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve())
