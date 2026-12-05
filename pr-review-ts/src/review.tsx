import * as ttt from "ttt";
import * as json from "ttt.json";
import { h, Fragment, view } from "../sdk/jsx";
import { state, redraw } from "./model";
import type { Draft, PullResponse } from "./model";
import { gh, decode, trim } from "./github";
import { markMerged } from "./pulls";

function reviewError(draft: Draft, message: string) {
  draft.busy = false; draft.error = message;
  ttt.log("error", message); ttt.notify(message, "error"); redraw();
}
function finish(draft: Draft, message: string) {
  draft.busy = false;
  if (state.review === draft) { if (draft.visible) ttt.close_dialog(); state.review = undefined; }
  ttt.notify(message); redraw();
}
function mergePull(draft: Draft, method: "squash" | "merge") {
  draft.busy = true; draft.error = "";
  const pr = draft.pr, failure = draft.submitted ? "Approved; merge failed: " : "Merge failed: ";
  gh(["api", "--method", "PUT", `repos/${pr.repo}/pulls/${pr.number}/merge`, "--input", "-"],
    json.encode({ sha: pr.sha, merge_method: method }), (text, err) => {
    if (err) { reviewError(draft, failure + err); return; }
    const parsed = decode<{ merged?: boolean; message?: string }>(text);
    if (parsed.value?.merged !== true) { reviewError(draft, failure + (parsed.value?.message ?? parsed.error ?? "GitHub refused the merge")); return; }
    markMerged(pr.repo, pr.number, pr.title); state.current = undefined;
    finish(draft, `${draft.submitted ? "Approved and merged" : "Merged"} PR #${pr.number}`);
  });
}
function submitReview(draft: Draft, event: "COMMENT" | "APPROVE") {
  if (draft.busy || draft.submitted) return;
  if (event === "COMMENT" && trim(draft.message) === "") { reviewError(draft, "Write a message before commenting"); return; }
  draft.busy = true; draft.error = "";
  const pr = draft.pr, merge = draft.merge && event === "APPROVE", message = draft.message;
  gh(["api", `repos/${pr.repo}/pulls/${pr.number}`], undefined, (text, err) => {
    if (err) { reviewError(draft, err); return; }
    const parsed = decode<PullResponse>(text), current = parsed.value;
    if (!current) { reviewError(draft, parsed.error!); return; }
    if (current.state !== "open" || current.head.sha !== pr.sha) { reviewError(draft, "PR changed or closed. Reopen it before reviewing."); return; }
    gh(["api", "--method", "POST", `repos/${pr.repo}/pulls/${pr.number}/reviews`, "--input", "-"],
      json.encode({ event, body: message, commit_id: pr.sha }), (_, submitError) => {
      if (submitError) { reviewError(draft, submitError); return; }
      draft.submitted = true;
      if (merge) mergePull(draft, "squash");
      else finish(draft, `${event === "APPROVE" ? "Approved" : "Commented on"} PR #${pr.number}`);
    });
  });
}
function draftForCurrent(reuse = false): Draft | undefined {
  if (state.review?.busy) return;
  if (!state.current) { ttt.notify("Open a pull request first"); return; }
  const previous = state.review;
  if (reuse && previous?.submitted && previous.pr.repo === state.current.repo && previous.pr.number === state.current.number && previous.pr.sha === state.current.sha) return previous;
  return { pr: state.current, message: "", merge: false, squash: true, busy: false, submitted: false, visible: false, error: "" };
}
function closed(draft: Draft) {
  draft.visible = false;
  if (state.review === draft && !draft.busy && !draft.submitted) state.review = undefined;
}
export function openMerge() {
  const draft = draftForCurrent(true); if (!draft) return;
  const pr = draft.pr;
  if (pr.status !== "OPEN") { ttt.notify("This pull request is already closed"); return; }
  const shown = ttt.open_dialog({ title: `Merge PR #${pr.number}`, width: 64, height: 7, on_close: () => closed(draft),
    render: view(() => <>
      <label text={`Merge ${pr.repo}#${pr.number}?`} style="bold" /><label text={pr.title} />
      <checkbox label="Squash merge" checked={draft.squash} on_change={value => { if (!draft.busy) draft.squash = value; }} />
      <label text={draft.busy ? "Merging…" : draft.error} style={draft.busy ? "muted" : "danger"} />
      <hstack height={2} gap={1} padding_top={1} align="right">
        <button label="Cancel" padding_left={2} padding_right={2} disabled={draft.busy} on_click={() => { if (!draft.busy) ttt.close_dialog(); }} />
        <button label="Merge" padding_left={2} padding_right={2} disabled={draft.busy} on_click={() => { if (!draft.busy) mergePull(draft, draft.squash ? "squash" : "merge"); }} />
      </hstack>
    </>),
  });
  if (shown) { draft.visible = true; state.review = draft; } else ttt.notify("Close the current dialog first");
}
function startNewReview(draft: Draft) {
  if (draft.busy || state.review !== draft) return;
  ttt.close_dialog(); state.review = undefined;
  openReview();
}
export function openReview() {
  const draft = draftForCurrent(true); if (!draft) return;
  const shown = ttt.open_dialog({ title: `Review PR #${draft.pr.number}`, width: 76, height: 14, on_close: () => closed(draft),
    render: view(panel => {
      const [, height] = panel.size(), rows = Math.max(1, Math.min(6, height - 8));
      return <>
        <label text={draft.pr.title} style="bold" /><label text={draft.busy ? "Message · Read only during submission" : draft.submitted ? "Submitted message" : "Message · Enter adds a line"} style="muted" />
        <box border height={rows + 2} padding_left={1} padding_right={1}>
          {draft.busy || draft.submitted ? <vstack>{draft.message.split("\n").map(line => <label text={line} />)}</vstack> :
            <input placeholder="Write your review…" prefix=" " multiline min_rows={rows} max_rows={rows} autofocus value={draft.message} on_change={text => { draft.message = text; }} />}
        </box>
        <box />
        <checkbox label="Merge after approval (squash)" checked={draft.merge} on_change={value => { if (!draft.busy) draft.merge = value; }} />
        <label text={draft.busy ? "Submitting…" : draft.error} style={draft.error !== "" ? "danger" : "muted"} />
        <hstack height={2} gap={1} padding_top={1}>
          <label text="" />
          <button label="Cancel" padding_left={2} padding_right={2} disabled={draft.busy} on_click={() => { if (!draft.busy) ttt.close_dialog(); }} />
          {draft.submitted ? <>
            <button label="New review" padding_left={2} padding_right={2} disabled={draft.busy} on_click={() => startNewReview(draft)} />
            <button label="Retry merge" padding_left={2} padding_right={2} disabled={draft.busy} on_click={() => { if (!draft.busy) mergePull(draft, "squash"); }} />
          </> : <>
            <button label="Comment" padding_left={2} padding_right={2} disabled={draft.busy} on_click={() => submitReview(draft, "COMMENT")} />
            <button label={draft.merge ? "&Approve & merge" : "&Approve"} padding_left={2} padding_right={2} disabled={draft.busy} on_click={() => submitReview(draft, "APPROVE")} />
          </>}
        </hstack>
      </>;
    }),
  });
  if (shown) { draft.visible = true; state.review = draft; } else ttt.notify("Close the current dialog first");
}
