import * as ttt from "ttt";
import { h, Fragment, view } from "ttt-plugins-ts/jsx";
import { state } from "./model";
import { gh, decode, lines, replace } from "./github";

interface Identity { name?: string; date?: string }
interface RawCommit { sha: string; author?: { login?: string }; committer?: { login?: string };
  commit: { message: string; author?: Identity; committer?: Identity } }
interface Commit { sha: string; author: string; committer: string; authored: string; committed: string; message: string }
interface Timeline { commits: Commit[]; rows: string[][]; loading: boolean; error: string; selected: number; refresh: (this: void) => void }
const tabs: Record<string, Timeline | undefined> = {};
function person(account?: { login?: string }, identity?: Identity) { return account?.login ? `@${account.login}` : identity?.name ?? "Unknown"; }
function date(identity?: Identity) { return identity?.date ? replace(identity.date.replace("T", " "), "Z$", " UTC") : "Unknown"; }
export function openTimeline() {
  const pr = state.current;
  if (!pr) { ttt.notify("Open a pull request first"); return; }
  const id = `timeline:${pr.repo}#${pr.number}`, existing = tabs[id];
  if (existing) { ttt.focus_tab(id); existing.refresh(); return; }
  const timeline: Timeline = { commits: [], rows: [], loading: false, error: "", selected: 1, refresh };
  tabs[id] = timeline;
  function refresh() {
    if (timeline.loading) return;
    timeline.loading = true; timeline.error = "";
    gh(["api", "--paginate", `repos/${pr!.repo}/pulls/${pr!.number}/commits?per_page=100`, "--jq", ".[] | @json"], undefined, (text, err) => {
      if (tabs[id] !== timeline) return;
      timeline.loading = false;
      if (err) { timeline.error = err; return; }
      const commits: Commit[] = [];
      for (const line of lines(text)) {
        const parsed = decode<RawCommit>(line), item = parsed.value;
        if (!item || typeof item.sha !== "string" || typeof item.commit?.message !== "string") {
          timeline.error = parsed.error ?? "GitHub returned an invalid commit"; return;
        }
        commits.push({ sha: item.sha, author: person(item.author, item.commit.author), committer: person(item.committer, item.commit.committer),
          authored: date(item.commit.author), committed: date(item.commit.committer), message: lines(item.commit.message)[0] ?? "(no message)" });
      }
      const previous = timeline.commits[timeline.selected - 1];
      commits.reverse();
      timeline.selected = previous !== undefined ? Math.max(1, commits.findIndex(c => c.sha === previous.sha) + 1) : 1;
      timeline.commits = commits;
      timeline.rows = commits.map(c => [c.committed, c.author, c.message, c.sha.slice(0, 8)]);
    });
  }
  ttt.open_tab({ id, title: `Timeline · PR #${pr.number}`, on_close: () => { if (tabs[id] === timeline) delete tabs[id]; },
    render: view(() => {
      const selected = timeline.commits[timeline.selected - 1];
      return <>
        <hstack height={1} gap={1} padding_left={1} padding_right={1}>
          <label text={`Timeline · ${pr.repo} #${pr.number}`} style="bold" />
          <button label="Refresh" disabled={timeline.loading} on_click={refresh} />
        </hstack>
        <label text={`${timeline.commits.length} commits · Newest first`} style="muted" padding_left={1} />
        <divider />
        {timeline.error !== "" && <>
          <label text={timeline.error} style="danger" padding_left={1} />
          {timeline.commits.length > 0 && <label text="Showing previously loaded commits." style="muted" padding_left={1} />}
        </>}
        {timeline.commits.length >= 250 && <label text="GitHub limits this list to 250 commits." style="muted" padding_left={1} />}
        <table columns={[{ label: "Date", width: 23 }, { label: "Author", width: 16 }, { label: "Message", min_width: 32 }, { label: "Hash", width: 8 }]}
          rows={timeline.rows} selected={timeline.selected} loading={timeline.loading} inset={1}
          empty={timeline.error !== "" ? "Commits unavailable." : "No commits in this pull request."}
          on_select={index => { timeline.selected = index; }} />
        {selected && <>
          <divider /><label text={selected.sha} style="code" padding_left={1} />
          <label text={`Author: ${selected.author} · ${selected.authored}`} style="muted" padding_left={1} />
          <label text={`Committer: ${selected.committer} · ${selected.committed}`} style="muted" padding_left={1} />
        </>}
      </>;
    }),
  });
  refresh();
}
