# tmux

A simple UI for [tmux](https://github.com/tmux/tmux) in the ttt sidebar. tmux runs and manages the sessions; this plugin lists them and opens them in editor tabs or the bottom panel.

**tmux must be installed** and available in your `PATH`. The plugin does not include it.

## Usage

Run `tmux: Show Sessions` from the command palette, or open the **tmux** sidebar panel.

- Click `+` to start a session without the tmux status bar. Existing sessions keep theirs.
- Click a session to open it in the default location, or to go to it if it is already open.
- Click `✕` beside a session to kill it after confirmation.
- Click `⋮` (`⋯` in older ttt versions) to open, rename, detach or kill a session. **Open in Panel** and **Open in Editor** move the session if it is already open in the other location.

**Detach** closes the session's terminal in ttt and leaves the session running. **Kill** ends the session and everything running in it.

The list highlights the active session. Older ttt versions only follow sessions in editor tabs.

The panel's `⋮` menu has:

- **Refresh** updates the list after changes made outside the panel.
- **Open in Editor by Default** and **Open in Panel by Default** choose where sessions open, including new ones. The choice is saved, and editor tabs are the default. Sessions that are already open stay where they are.
- **Detach All** closes the tmux terminals you opened in this ttt window. After a plugin reload, close terminals that were already open yourself.
- **Kill All** ends every session, including ones started outside ttt. It asks first, and skips the session ttt is running in and any that share its window.

`Ctrl+B` toggles the ttt sidebar by default. To send it to tmux, press `Ctrl+K`, then `Ctrl+B`.
