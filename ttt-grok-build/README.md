# Grok Build

Chat with the [Grok Build](https://docs.grok.com/build/overview) coding agent (the `grok` CLI) from an editor tab in a right-hand split, so the project tree in the left sidebar stays visible. You sign in with your own grok.com account.

Contributed by [@pavelaron](https://github.com/pavelaron).

## Requirements

- ttt 1.13.0. The layout check reads editor groups through `ttt.debug()`.
- The `grok` CLI, installed and on the `PATH` that ttt sees:

  ```sh
  curl -fsSL https://x.ai/cli/unified/install.sh | bash
  grok --version
  ```

  The installer puts `grok` in `~/.local/bin`. If you start ttt from a file manager or the dock and the panel says the CLI was not found, start ttt from a terminal, or add `~/.local/bin` to `PATH`.

- A grok.com account, signed in with `grok login` (in a terminal, or with **Grok: Sign in** inside ttt). The CLI keeps the session in `~/.grok/auth.json`. Usage is billed to that account's Grok plan.

`XAI_API_KEY`, when it is set in the environment that starts ttt, is an optional fallback. The plugin forwards that variable to the `grok` process. It stays off the command line, out of logs, and out of plugin storage. A signed-in account takes precedence over the key. The plugin never reads `~/.grok/auth.json`.

The `grok-build-0.1` model on the xAI API is a separate product. Calling that API needs an API key and returns the model only, without this coding agent.

## Install

Copy this folder into ttt's plugins directory. The folder name has to match the manifest name `ttt-grok-build`. Restart ttt and choose **Allow** on the permission dialog.

```sh
plugins_dir="${TTT_CONFIG_DIR:-$HOME/.config/ttt}/plugins"
mkdir -p "$plugins_dir"
cp -a ttt-grok-build "$plugins_dir/"
```

After the plugin is listed in the community registry, you can also install it from **Plugins: Show Panel**.

## Commands

| Command | Key | What it does |
|---|---|---|
| Grok: Open Chat | `Ctrl+K G` | Open the chat on the right, or focus the Grok tab you used most recently |
| Grok: New Grok tab | `Ctrl+K N` | Open another Grok tab with its own session |
| Grok: Close Chat | | Close the Grok tab you last focused |
| Grok: Sign in | | Open `grok login` in a ttt terminal tab |
| Grok: Check Sign-in | | Run the sign-in check again |
| Grok: Ask About Selection | | Ask for a question. The selection at that moment is sent as context |
| Grok: Explain Current File | | Ask for a short explanation of the file that is active when you run it |
| Grok: Cancel | | Cancel the running request in the Grok tab you last focused |

`Ctrl+G` is ttt's Go to Line, and Ctrl+Shift chords do not arrive in every terminal, so a new Grok tab uses `Ctrl+K N`. Plugins cannot add menu-bar items. **✦ Grok** on the right of the status bar opens a new Grok tab, the same action as **Grok: New Grok tab**.

**Sign in**, **Check sign-in**, **New session**, and **Cancel** sit on one row under the input.

## Behaviour

Each Grok tab is its own CLI session. The first prompt in a tab starts a session. The tab keeps the `sessionId` from the JSON reply, and later prompts in that tab resume it with `-r`. Each tab keeps its own conversation. The plugin runs:

```text
grok --no-auto-update -p "<prompt>" --output-format json [-r <sessionId>]
```

The account's default model is used. Each prompt is prefixed with the file path, and with the selected text when there is a selection. From the chat input, that context is captured when you submit, so a file you open while sign-in is still being checked is not the one that gets sent. **Explain Current File** and **Ask About Selection** capture the file and selection before the chat tab is focused, then refer to that file as `@<path>` when explaining it. The reply's `text` field is rendered as Markdown. A request times out after 10 minutes. While one request is running, or while sign-in is still being checked, Enter leaves a new draft in the input, and that draft stays when the earlier prompt starts.

The panel shows the sign-in state. The plugin checks by running `grok models` when it loads, before every prompt, and every 3 seconds while a sign-in tab is open. That command also fetches the model list, so each check makes a network request. It reads the CLI's report (`You are logged in with …`, `You are using XAI_API_KEY.`, a per-model or deployment key, or `You are not authenticated.`). It does not read `~/.grok/auth.json`.

When you are signed out, the panel offers **Sign in with grok.com**, and sending a prompt asks whether to sign in now. After sign-in, a prompt that was waiting is sent. **Grok: Check Sign-in** and **Check again** send it too if you signed in outside ttt. When `grok` cannot be started, the panel shows the install command.

### Right-hand split

Sidebar panels open on the left, beside the project tree. A plugin drawer on the right is a modal overlay, and clicking the file tree closes it. The chat is an editor tab in a new split on the right (`editor.split`), so the tree stays visible and you can edit while the chat is open.

The first tab is titled **Grok**. Further tabs are **Grok 2**, **Grok 3**, and so on. A new tab takes the lowest number no open Grok tab is using, so after every Grok tab is closed the next one is **Grok** again. **Grok: Close Chat** closes the Grok tab you last focused. When the last Grok tab in a split closes, ttt closes that split.

A new split starts with an empty `untitled` tab. The plugin opens the chat in the current group, splits, and moves the chat tab into the new split once that split has a rectangle, which replaces the placeholder. The right split then shows only Grok tabs. If a dialog is open, or the editor is already at its split limit, the split is not created and the chat stays in the current group. If the editor is already split, opening the chat adds one more split to the right of the active group.

### Keeping files out of the Grok group

While a Grok tab is open, `tab.change` schedules one layout check about 50 ms later. ttt sends that event when the active tab's path changes. Closing a tab that is not active leaves the active tab unchanged, so it sends nothing. The check calls `ttt.debug()` and reads the editor groups from that JSON. `screen.read` is used only for this layout read. The plugin never takes screenshots and never calls `ttt.screenshot`.

- One group holds Grok tabs and at least one other tab (for example you closed the last file, then opened a new one beside the chat). The plugin splits the editor, moves the Grok tabs to the new right-hand group, and focuses the tab that was active. If that tab was a Grok tab, focus stays there.
- Two or more groups, the active group is the last one, it holds Grok tabs, and its active tab is not a Grok tab. New files open in the active group, so a file, `untitled` buffer, Settings tab, or terminal tab can land next to the chat. The plugin moves that tab to the first group. A file already open in the first group is switched to there. Only the tab you just activated is moved. It can flash in the Grok group for a frame.
- The layout is left as it is when no Grok tab is open, a group holds only Grok tabs, the active group has no Grok tab, the Grok group is not the last group (for example you split the chat again), the first group also holds Grok tabs, or the active group cannot be identified.

If a dialog, quick open, or another overlay is open, the check tries again after 200 ms, up to five times, because a split or move does nothing under an overlay.

### Closing Grok when the last other tab closes

Closing the active non-Grok tab when it is the last one (a code file, plain text, `untitled`, Settings, or a terminal tab) makes ttt remove that group. The Grok tabs are then the only group. If non-Grok tabs had been open while a Grok tab was open, the plugin closes its own Grok tabs, and the editor returns to its normal empty state. The empty editor's `untitled` tab counts, so closing it while it is active closes Grok too. Closing a background tab does not change the active tab, so the chat stays open until a later change of the active tab.

Opening Grok first, before any non-Grok tab has been seen, leaves the Grok tabs open. Resizing the window, toggling the sidebar, and idling send no `tab.change`, so they leave the chat open. After this auto-close, the next Grok tab is **Grok** again.

The message list fills the top of the chat. The input and the buttons stay at the bottom. The four buttons share the width evenly when the chat is at least 64 columns wide. In a narrower chat they keep their label width.

## Permissions

| Permission | Why |
|---|---|
| `panel.editor` | Show the chat as an editor tab |
| `commands` | Register the commands, the command-line prompt, and the **✦ Grok** status item |
| `keybindings` | `Ctrl+K G` and `Ctrl+K N` |
| `events.editor` | Receive `tab.change`, which starts the layout check. ttt sends it when the active tab's path changes |
| `editor.read` | Send the active file path and the selection as context. ttt also requires this permission for `ttt.debug()` |
| `terminal.read` | See whether the sign-in tab is still open, so polling can stop. ttt also requires this permission for `ttt.debug()` |
| `screen.read` | Required for `ttt.debug()`. Used only to read the editor layout (groups and tabs) from that structured JSON. The plugin never takes screenshots and never reads screen text |
| `system.exec` | Run `grok` only (`grok models` and `grok -p …`) |
| `system.env` | Forward `XAI_API_KEY` when it is set |
| `terminal.control` | Open `grok login` in a terminal tab and focus it |

`terminal.control` and `terminal.read` can run programs and can read or control any terminal tab in ttt, including ones you opened yourself. `screen.read` can cover screen text and screenshots in general. This plugin uses `screen.read` only so `ttt.debug()` can return the editor layout.

## Limitations

- Splits start at half the editor width. ttt 1.13.0 has no plugin command to set that width. Drag the divider to resize.
- Under an overlay, or at the split limit, the chat opens in the current group.
- Opening the chat while the editor is already split adds another split to the right of the active group.
- A file opened into the Grok group can flash there for one frame before it is moved.
- The layout check runs on `tab.change`, which ttt sends when the active tab's path changes. Closing a tab that is not active leaves the same tab active, so nothing moves until a later change.
- **Grok: Sign in** opens its terminal in the active group. When that group is the Grok group, the sign-in tab is moved to the first group like any other terminal tab.
- Headless `grok` can read and edit workspace files and run commands, and it cannot ask you for permission. This plugin leaves `--always-approve` and `--yolo` unset. What the CLI does when a tool needs approval without those flags is unverified. Treat the agent as able to change files, and use git so edits can be reviewed or reverted.
- A prompt is cancelled after 10 minutes. The sign-in check waits up to 30 seconds. When that check cannot tell whether you are signed in, the prompt is still sent and `grok` reports the result.
