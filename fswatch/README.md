# fswatch

Updates the Changes panel as soon as files change on disk, for example when an agent, a script or another editor edits files in your project. Without it, those edits show up on the next status poll, every few seconds.

It only refreshes when files change. During a burst of changes it refreshes at most once a second. Only workspace folders in a git repository are watched, and directories git ignores, such as build output, are skipped.

## Requirements

Requires ttt 2.0 or newer.

fswatch reports file changes, and git tells the plugin which folders are repositories and which files to ignore.

Install [fswatch](https://github.com/emcrisostomo/fswatch); git is usually already installed:

| Platform | Command |
|---|---|
| macOS | `brew install fswatch` |
| Debian, Ubuntu | `sudo apt install fswatch` |
| Fedora | `sudo dnf install fswatch` |
| Arch | `sudo pacman -S fswatch` |

If fswatch is not installed, the plugin shows a warning and the Changes panel keeps refreshing on its normal poll.
