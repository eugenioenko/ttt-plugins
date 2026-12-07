# Command Frequency

Keep a private, local count of executed TTT commands and review the most-used commands in a read-only editor tab.

## Commands

| Command | Description |
|---|---|
| `Command Frequency: Show` | Open the count-sorted report with each command's count and share. |
| `Command Frequency: Reset` | Delete the saved command counts. |

## Privacy

The plugin stores command IDs, counts, resolved bindings, and local timestamps in its private TTT plugin storage. The report does not show timestamps. It does not record typed text, command arguments, file paths, key text, or send data over the network. `editor.insertText` and the plugin's own show/reset commands are excluded.

Installing the plugin requests the `events.command` permission. Approve it to enable counting.

## Requirements

This plugin requires a TTT host with PR [`eugenioenko/ttt#2019`](https://github.com/eugenioenko/ttt/pull/2019), which adds `command.execute` and the `events.command` permission. Host `main` before that PR does not register the plugin correctly.

## Notes

The report shows the command's registered display binding. Palette, menu, script, plugin, and internal executions can leave it empty when the command has no keybinding.
