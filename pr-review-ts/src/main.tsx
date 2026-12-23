import * as ttt from "ttt";
import * as textWidth from "ttt.text";
import { h, Fragment, view } from "ttt-plugins-ts/jsx";
import type { Panel } from "ttt-plugins-ts/widgets";
import { state, redraw } from "./model";
import { repository } from "./github";
import { loadPulls, openPull, refreshPull, saveRepository, switchPullState } from "./pulls";
import { ciCounts, openCI, pollCI } from "./ci";
import { openTimeline } from "./timeline";
import { openComments } from "./comments";
import { openMerge, openReview } from "./review";

function action(command: string) {
  const actions: Record<string, () => void> = { comments: openComments, review: openReview, merge: openMerge,
    refresh: refreshPull, ci: openCI, timeline: openTimeline, "save-repository": saveRepository };
  actions[command]?.();
}
function CurrentPull({ panel }: { panel: Panel }) {
  const pr = state.current;
  if (state.opening !== undefined) return <><box height={3}><label text={`Loading PR #${state.opening}…`} style="muted" padding_left={1} /></box><divider /></>;
  if (!pr) return <><box height={3} /><divider /></>;
  const [width] = panel.size(), padding = width >= 36 ? 1 : 0;
  const counts = ciCounts(pr.ci), countWidth = counts.reduce((sum, count) => sum + textWidth.width(count.text), counts.length - 1);
  return <>
    <hstack height={1} gap={1} padding_bottom={1}>
      <label text={`#${pr.number} ${pr.title}`} style="muted" padding_left={1} />
      <dropdown label="⋮" entries={[
        { label: "Comments", command: "comments" }, { label: "Review", command: "review" },
        { label: "Merge", command: "merge" }, { label: "Refresh", command: "refresh" },
        { label: "CI", command: "ci" }, { label: "Timeline", command: "timeline" },
        { separator: true }, { label: "Save repository", command: "save-repository" },
      ]} on_menu={action} />
    </hstack>
    <hstack height={1} gap={1} padding_left={1} padding_right={1}>
      <button label={` ${pr.comments}`} padding_left={1} padding_right={1} on_click={openComments} />
      <button label="" padding_left={1} padding_right={1} on_click={openTimeline} />
      <button label="" padding_left={1} padding_right={1} on_click={openCI} />
      <box width={countWidth} height={1}><hstack height={1} gap={1}>{counts.map(count => <label text={count.text} style={count.style} width={textWidth.width(count.text)} />)}</hstack></box>
      <label text="" />
      <button label="" padding_left={padding} padding_right={padding} disabled={pr.status !== "OPEN"} on_click={openMerge} />
      <button label="" padding_left={padding} padding_right={padding} on_click={openReview} />
    </hstack>
    <divider />
  </>;
}
function PullList() {
  const heading = state.single ? "Pull request" : state.prState === "closed" ? "Closed pull requests" : "Open pull requests";
  const count = state.loading ? "…" : state.prs.length >= 100 ? "100+" : String(state.prs.length);
  const active = state.opening ?? state.current?.number;
  return <>
    {state.repo === "" ? <box height={2} /> : <>
      <hstack height={1} gap={1}>
        <label text={heading} style="muted" padding_left={1} />
        <box width={textWidth.width(count)}><label text={count} style="muted" /></box>
        <dropdown label="⋮" entries={[
          { label: "Open", command: "open", checked: state.prState === "open" },
          { label: "Closed", command: "closed", checked: state.prState === "closed" },
        ]} on_menu={switchPullState} />
      </hstack><divider />
    </>}
    <vstack padding_left={1} padding_right={1}>
      {state.error !== "" && <label text={state.error} style="danger" />}
      <list items={state.prs.map(pr => ({ id: String(pr.number), label: `#${pr.number} ${pr.title}`, muted: pr.isDraft,
        badge: pr.state === "MERGED" ? "merged" : pr.state === "CLOSED" ? "closed" : pr.isDraft ? "draft" : "" }))}
        badge_right active={active === undefined ? undefined : String(active)}
        on_command={(command, node) => { if (command === "activate") openPull(Number(node.id)); }} />
    </vstack>
  </>;
}
function SavedRepositories() {
  return <>
    {state.saved.length > 0 && <>
      <divider /><label text="Saved repositories" style="muted" padding_left={1} padding_right={1} />
      <box height={7} padding_left={1} padding_right={1}>
        <list items={state.saved.map(url => ({ id: url, label: repository(url)!.repo }))}
          active={state.saved.find(url => repository(url)!.repo.toLowerCase() === state.repo.toLowerCase())}
          on_command={(command, node) => {
            if (command !== "activate" || state.review?.busy) return;
            state.url = node.id; loadPulls(); redraw();
          }} />
      </box>
    </>}
  </>;
}

ttt.register({
  sidebar: { title: "PR Review TS", icon: { plain: "⑂", nerd: "" }, render: view(panel => {
    state.sidebar = panel;
    return <>
      <hstack height={1} gap={1} padding_left={1} padding_right={1}>
        <input value={state.url} placeholder="https://github.com/owner/repo..." autofocus
          on_change={text => { state.url = text; }} on_submit={() => loadPulls()} />
        <button label="Load" padding_left={2} padding_right={2} on_click={() => loadPulls()} />
      </hstack>
      <divider /><CurrentPull panel={panel} /><PullList /><SavedRepositories />
    </>;
  }) },
  commands: [
    { id: "pr-review-ts.show", title: "PR Review TS: Show", handler: () => { ttt.focus_panel("sidebar"); } },
    { id: "pr-review-ts.load", title: "PR Review TS: Load", handler: () => loadPulls() },
    { id: "pr-review-ts.merge", title: "PR Review TS: Merge", handler: openMerge },
    { id: "pr-review-ts.refresh", title: "PR Review TS: Refresh", handler: refreshPull },
    { id: "pr-review-ts.review", title: "PR Review TS: Review", handler: openReview },
    { id: "pr-review-ts.ci", title: "PR Review TS: CI", handler: openCI },
    { id: "pr-review-ts.timeline", title: "PR Review TS: Timeline", handler: openTimeline },
    { id: "pr-review-ts.comments", title: "PR Review TS: Comments", handler: openComments },
  ],
});
ttt.set_interval(30000, pollCI);
