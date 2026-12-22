"""Run with python3 tests/smoke.py /path/to/bin/ttt. Both runtime CLIs are stubs."""

import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

PLUGIN = Path(__file__).resolve().parents[1] / "init.lua"
SWITCH = 'exec "Docker: Switch Runtime (Docker / Podman)"'


def main(binary):
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        config = root / "config"
        config.mkdir()
        settings = config / "settings.json"
        original = json.dumps({
            "docker": {"runtime": "podman"},
            "sidebar": {"tabStyle": "icon", "panelOrder": ["plugin.docker-manager", "explorer"]},
        })
        settings.write_text(original)
        store = config / "state/plugins/docker-manager.json"

        for name in ("docker", "podman"):
            cli = root / name
            cli.write_text(f"""#!/bin/sh
if [ "$1" = ps ]; then
    printf '{name}-app\\tUp 1m\\timage\\t123\\n'
fi
""")
            cli.chmod(0o755)

        env = {**os.environ, "TTT_CONFIG_DIR": str(config), "PATH": f"{root}{os.pathsep}{os.environ['PATH']}"}

        def run(actions):
            subprocess.run(
                [binary, "--size", "120x32", "--plugin", PLUGIN, ".", "--exec",
                 f"click 2 2; {actions}; screenshot screen.txt; quit"],
                cwd=root, env=env, check=True, timeout=15,
            )
            assert settings.read_text() == original
            return (root / "screen.txt").read_text()

        # The first sidebar tab is Docker Manager. The old setting must be ignored.
        run(f"wait-for docker-app; {SWITCH}; wait-for podman-app")
        assert json.loads(store.read_text())["runtime"] == "podman"
        run(f"wait-for podman-app; {SWITCH}; wait-for docker-app")
        assert json.loads(store.read_text())["runtime"] == "docker"

        store.write_text("{")
        run('wait-for "Could not read the saved runtime"; wait-for docker-app')
        assert store.read_text() == "{"

        # Exceed the host's storage limit to force a failed switch.
        store.write_text(json.dumps({"runtime": "docker", "padding": "x" * 1024**2}))
        screen = run(f'wait-for docker-app; {SWITCH}; wait-for "Could not save the container runtime"')
        assert "Docker ▼" in screen and "docker-app" in screen, screen


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve())
