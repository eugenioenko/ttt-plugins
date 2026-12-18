# PR Review TS

Run **PR Review TS: Show**. Enter a GitHub repository URL, `owner/repo`, or a pull request URL, then
choose **Load**. Activate a PR to open its description and multi-file diff in
ttt's native detail view. The header's **⋮** switches between open and closed PRs.
**Comments ()** opens a tab with discussion comments, review messages, and inline
review threads. Each is a collapsible row tagged `Comment`, `Open` or `Resolved`;
only open threads start expanded. Threads show up to 50 comments, with a GitHub
link to the complete conversation when more are available. **Reply** and **Resolve**
buttons appear when GitHub allows them. **Expand all** opens every row. Choose **Review** in the sidebar to write a comment
or approval in a bordered multiline field (Enter adds a line). Check **Merge after approval** to squash-merge after approval.
To merge directly, choose the **Merge ()** button immediately left of **Review**, or choose
**⋮ → Merge**. Check the repository and PR number in the confirmation dialog. Leave
**Squash merge** checked to squash the commits, or clear it to create a merge commit.
Choose **Merge** to confirm or **Cancel** to return to the PR.

**⋮ → Refresh** reloads the selected PR’s title, description, diff, and comment count in
the same detail tab and fetches CI for its latest head commit.
**⋮ → Save repository** saves the current repository URL. Choose it from
the seven-row **Saved repositories** list below the PR list next time; saved entries persist
across restarts and duplicates are ignored.

The URL input starts empty; choose a saved repository or enter a URL.

Requires `gh` installed and authenticated (`gh auth login`), and a ttt build with
`ttt.open_changes`, `ttt.open_dialog`, and `ttt.close_dialog`. All GitHub calls
run asynchronously through `gh`; the plugin does not read authentication tokens.
Reviews and merges target the displayed commit. If a new commit arrives, use
**⋮ → Refresh** to inspect it before reviewing or merging. A failed merge can be retried
without submitting another approval, even after closing and reopening Review or
cancelling the separate Merge dialog. Choose **New review** to leave retry mode
and write a fresh comment. While submitting and after approval, the message appears as a read-only Markdown
preview. Long lines wrap; use its scrollbar or mouse wheel to read longer messages.
The displayed diff is fetched using the captured base and head commit SHAs.

The **CI ()** checklist button opens the jobs tab. Separate counts beside it show passed
(green), pending/running (warning color), and
failed (red) counts; a fourth muted count also appears for skipped, neutral, or cancelled
jobs. It opens a CI tab with each job's icon, name, and status. Checks and external
commit statuses are fetched for the opened PR's commit, refreshed every 30 seconds
while that PR is selected or its CI tab remains open. **Refresh** updates immediately.
An **!** beside the CI icon means status could
not be loaded completely; open the tab for the error and any available jobs.
Counts use ordinary styled labels and need no styled-button API.

**Timeline** lists the PR’s commits, newest first, with author, commit time, short
hash, and message. Select a row to see the full hash and author/committer details.
**Refresh** fetches the latest list; reopening an existing Timeline tab refreshes it
too. GitHub returns at most 250 commits through this endpoint, and the tab marks
that limit when reached. Authors and committers come from commit metadata; GitHub’s
commit list does not identify the person who pushed each commit.

The action order is Comments (**** with its count), Timeline (****), CI (****
with separate colored counts), then right-aligned **Merge ()** and **Review ()**. The icons use
Nerd Fonts. Merge and Review use less padding in narrow sidebars. All five actions share one row;
widen the sidebar to see the full row, or use its **⋮** menu or command palette.

It lists up to 100 PRs per open/closed view.

This is a separate TypeScript/JSX edition. The original [`pr-review`](../pr-review/)
remains available and unchanged. Both can be installed together; this edition uses
`pr-review-ts.*` command IDs, its own panel, tabs, and separate persistent storage.
Saved repositories are not migrated automatically.

## Install

Clone this repository and copy the `pr-review-ts` directory to
`~/.config/ttt/plugins/pr-review-ts/` (or your workspace’s `plugins/` directory).
Restart ttt and approve the permissions in `plugin.ttt.json`. Then run
**PR Review TS: Show**. This edition is not yet listed in the community catalog.
The generated `init.lua` is included, so installing it does not require Node.js.

## Build and develop

The committed `init.lua` is generated and ready for normal plugin installation.
For development, install Node.js 24 and run:

```sh
npm ci
npm run build
npm run dev
```

After a successful rebuild, run **Plugins: Reload** in ttt and choose **PR Review TS**.
Watch mode does not reload the VM automatically. Failed builds leave the previous
bundle intact. Edit `src/*.ts` and `src/*.tsx`, not `init.lua`.

The source uses the experimental [TypeScript/JSX template](https://github.com/eugenioenko/ttt-plugin-ts-template).
`sdk/` is a vendored source snapshot; see `sdk/UPSTREAM.md` for provenance. The
adapter maps JSX to native ttt widgets and compiles to Lua 5.1. It has no React or
JavaScript runtime dependency. The host API and permissions are unchanged.

| Source | Responsibility |
| --- | --- |
| `main.tsx` | Sidebar and command registration |
| `pulls.ts`, `github.ts`, `model.ts` | Repository state, async requests, generations, and typed data |
| `review.tsx` | Review and merge dialogs, displayed-SHA checks, merge retry |
| `comments.tsx` | Discussion, review threads, replies, and resolution |
| `ci.tsx` | CI jobs, counts, tabs, and polling |
| `timeline.tsx` | Commit list and metadata |

Run all real-binary tests with:

```sh
TTT_BIN=/absolute/path/to/ttt/bin/ttt npm test
```

Or run individual checks:

```sh
python3 tests/contracts.py /path/to/ttt/bin/ttt
python3 tests/smoke.py /path/to/ttt/bin/ttt
python3 tests/review_preview.py /path/to/ttt/bin/ttt
python3 tests/ci.py /path/to/ttt/bin/ttt
python3 tests/timeline.py /path/to/ttt/bin/ttt
python3 tests/threads.py /path/to/ttt/bin/ttt
python3 tests/coexist.py /path/to/ttt/bin/ttt
```

These use an isolated configuration and a fake `gh` executable, so they do not
post actual reviews or merge pull requests. The plugin also needs
`panel.editor` permission for its comments tab.

## Screenshots

[Sidebar](docs/screenshots/sidebar.txt) · [Review dialog](docs/screenshots/dialog.txt) · [Merge retry](docs/screenshots/retry-dialog.txt) · [Merge dialog](docs/screenshots/merge-dialog.txt) · [CI](docs/screenshots/ci.txt) · [Timeline](docs/screenshots/timeline.txt) · [Reply](docs/screenshots/reply.txt) · [Resolved thread](docs/screenshots/resolve.txt)
