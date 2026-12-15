# Bash Debugger for ttt

Debug Bash scripts with [Bash Debug](https://github.com/rogalmic/vscode-bash-debug) and its bundled bashdb. Install the debugger, then let the plugin configure ttt or add the settings yourself. The ttt compatibility matrix tests Bash Debug 0.3.9 on Linux.

## Install the debugger

Install Node.js, Bash 4 or 5, `curl`, `unzip`, `cat`, `mkfifo`, and `pkill`. On macOS, install a current Bash with `brew install bash node` and ensure `bash --version` finds it on PATH; the system Bash 3.2 is too old. On Windows, install and run ttt and these tools inside WSL.

Download the adapter and its bundled bashdb to the location the plugin uses:

```sh
mkdir -p "$HOME/.local/share/bash-debug"
cd "$HOME/.local/share/bash-debug"
curl -fL --retry 3 -o bash-debug-0.3.9.vsix \
  https://github.com/rogalmic/vscode-bash-debug/releases/download/untagged-438733f35feb8659d939/bash-debug-0.3.9.vsix
unzip -o bash-debug-0.3.9.vsix 'extension/*'
chmod +x extension/bashdb_dir/bashdb
```

Verify with `node --version`, `bash --version`, and `test -f "$HOME/.local/share/bash-debug/extension/out/bashDebug.js"`. A separate bashdb installation is unnecessary.

## Configure ttt

Install **Bash Debugger** from the Plugins panel. It reads `HOME` to locate the debugger and installs only `debug.adapters.bashdb`. Existing entries remain unchanged; uninstall removes an entry only if the plugin created it and you have not edited it.

For manual configuration, add the following to `~/.config/ttt/settings.json`, replacing **every `/home/YOU`** with your absolute home directory. On macOS, also change both `pathPkill` values to `/usr/bin/pkill`; the plugin chooses this automatically.

```json
{
  "debug": {
    "adapters": {
      "bashdb": {
        "command": [
          "node",
          "/home/YOU/.local/share/bash-debug/extension/out/bashDebug.js"
        ],
        "transport": "stdio",
        "languages": [
          "shellscript"
        ],
        "markers": [
          "*.sh",
          "*.bash",
          ".bashrc",
          ".bash_profile"
        ],
        "fileLaunch": {
          "program": "${file}",
          "cwd": "${workspaceFolder}",
          "pathBash": "bash",
          "pathBashdb": "/home/YOU/.local/share/bash-debug/extension/bashdb_dir/bashdb",
          "pathBashdbLib": "/home/YOU/.local/share/bash-debug/extension/bashdb_dir",
          "pathCat": "cat",
          "pathMkfifo": "mkfifo",
          "pathPkill": "pkill",
          "args": [],
          "argsString": "",
          "env": {
            "BASH_ENV": ""
          },
          "terminalKind": "debugConsole"
        },
        "configurations": [
          {
            "program": "${workspaceFolder}/main.sh",
            "cwd": "${workspaceFolder}",
            "pathBash": "bash",
            "pathBashdb": "/home/YOU/.local/share/bash-debug/extension/bashdb_dir/bashdb",
            "pathBashdbLib": "/home/YOU/.local/share/bash-debug/extension/bashdb_dir",
            "pathCat": "cat",
            "pathMkfifo": "mkfifo",
            "pathPkill": "pkill",
            "args": [],
            "argsString": "",
            "env": {
              "BASH_ENV": ""
            },
            "terminalKind": "debugConsole",
            "name": "Launch Bash script",
            "request": "launch"
          }
        ]
      }
    }
  }
}
```

If ttt is running, run **Reload Settings** after saving manual edits to apply the changes.

These explicit launch options replace defaults normally supplied by the VS Code extension. `BASH_ENV` is empty for the launched script so it does not source a noninteractive shell startup file. If you install the adapter elsewhere, update `command`, `pathBashdb`, and `pathBashdbLib` in both launch recipes.

## Launch a script

Open a saved Bash script, set a gutter breakpoint, and choose **Debug File**. Bash Debug always pauses at the first command; use **Continue** to reach your breakpoint. Step Over, Step Into, Step Out, output, normal exit, Stop, and editor quit are covered by the compatibility matrix.

**Configure** in the Debug sidebar writes a **Launch Bash script** target to `.ttt/launch.json`. Change its `program` from `${workspaceFolder}/main.sh` to your entry point, then use **Run & Debug**. Set `args` to pass script arguments. For a script that reads stdin, set `terminalKind` to `integrated` in its launch target.

The Local scope exposes only `$PWD` and `$?`. Add expressions such as `$count` through **Add Watch Expression** to inspect script variables. Bash Debug supports launch only; attaching to an already running shell is unavailable. This adapter debugs Bash, even though ttt's shared shell language ID also covers other shells.
