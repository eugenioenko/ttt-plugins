# TODO Scanner

Scans the folders open in ttt for TODO, FIXME, HACK, and NOTE comments.
For example, running `ttt my-project` scans only `my-project`, even when you launch ttt from its parent directory.

## Commands

| Command | Description |
|---|---|
| `TODOs: Scan Workspace` | Rescan the workspace for comment markers |

## Bottom Panel Shortcuts

| Key | Action |
|---|---|
| `R` | Refresh scan |

## Requirements

Requires ttt 1.9 or newer and [ripgrep](https://github.com/BurntSushi/ripgrep) (`rg`).
The scanner uses `editor.read` to get the workspace folder paths from the current session.
