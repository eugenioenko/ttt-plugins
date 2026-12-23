# Docker Manager

Manage Docker or Podman containers, images and volumes from the sidebar.

## Commands

| Command | Keybinding | Description |
|---|---|---|
| `Docker: Refresh` | `Ctrl+K R` | Refresh all containers, images and volumes |
| `Docker: Prune Containers` | | Remove all stopped containers |
| `Docker: Prune Images` | | Remove all unused images |
| `Docker: Prune Volumes` | | Remove all unused volumes |
| `Docker: Switch Runtime (Docker / Podman)` | | Switch between Docker and Podman |

## Sidebar Shortcuts

| Key | Action |
|---|---|
| `R` | Refresh all |
| `Enter` | Expand / collapse |
| Right-click | Context menu (start, stop, restart, remove) |

## Container runtime

Docker is the default. Choose Docker or Podman in the **Runtime** dropdown at the bottom of the sidebar, or switch from the sidebar menu or command palette. Docker Manager remembers your choice in private plugin storage. Uninstalling the plugin clears it.

**Upgrading from 0.2.0?** Approve the new storage permission and select Podman again if you used it before. Docker Manager no longer reads or writes `settings.json`. You can remove the old `docker.runtime` key or an empty `"docker": {}` entry.

## Requirements

The selected runtime must be installed, and its CLI (`docker` or `podman`) must be available in your PATH.
