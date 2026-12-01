# tmux

A simple UI for [tmux](https://github.com/tmux/tmux) in the ttt sidebar. tmux runs and manages the sessions; this plugin lists them and opens them in editor tabs.

**tmux must be installed** and available in your `PATH`. The plugin does not include it.

## Usage

Run `tmux: Show Sessions` from the command palette, or open the **tmux** sidebar panel.

- Click `+` to start a session without the tmux status bar. Existing sessions keep theirs.
- Click a session to open it.
- Click `⋯` to open, rename, detach or kill a session.

**Detach** closes the session's tab in ttt and leaves the session running. **Kill** ends the session and everything running in it.

The panel's `⋮` menu has:

- **Refresh** updates the list after changes made outside the panel.
- **Detach All** closes every tmux tab in this ttt window.
- **Kill All** ends every session, including ones started outside ttt. It asks first, and skips the session ttt is running in and any that share its window.

`Ctrl+B` toggles the ttt sidebar by default. To send it to tmux, press `Ctrl+K`, then `Ctrl+B`.
