import * as ttt from "ttt";
import * as system from "ttt.system";
import * as json from "ttt.json";
import { state } from "../src/model";
import type { PullResponse } from "../src/model";
import { openPull, loadPulls, markMerged } from "../src/pulls";
import { createCI, refreshCI } from "../src/ci";
import { openReview, openMerge } from "../src/review";
import { openComments } from "../src/comments";
import type { Panel, Button, Input, Checkbox, Container, Callback } from "ttt-plugins-ts/widgets";

function check(ok: boolean, message: string) { if (!ok) error(message); }
function run() {
  const notify = ttt.notify;
  type Request = { args: string[]; stdin?: string; callback: (this: void, result: system.ExecResult) => void };
  const requests: Request[] = [], notices: string[] = [];
  let dialog: ttt.Surface | undefined, tab: ttt.Surface | undefined, displayed = "";
  Object.assign(system, { exec_async: (_: string, args: string[], options: { stdin?: string }, callback: Request["callback"]) => {
    requests.push({ args, stdin: options.stdin, callback });
  } });
  Object.assign(ttt, {
    notify: (message: string) => { notices.push(message); },
    open_changes: (config: { diff: string }) => { displayed = config.diff; return $multi("changes", undefined); },
    open_dialog: (surface: ttt.Surface) => { dialog = surface; return true; },
    close_dialog: () => { const old = dialog; dialog = undefined; old?.on_close?.(); },
    open_tab: (surface: ttt.Surface) => { tab = surface; return "comments"; },
  });
  function response(request: Request, value: unknown, err = "") {
    request.callback({ stdout: typeof value === "string" ? value : json.encode(value), stderr: err, exit_code: err === "" ? 0 : 1 });
  }
  function next() { check(requests.length > 0, "missing request"); return requests.shift()!; }
  let buttons: Button[] = [], inputs: Input[] = [], checks: Checkbox[] = [], markdown: string[] = [];
  const panel = {
    size() { return $multi(76, 14); },
    label() {}, divider() {},
    button(this: Panel, props: Button) { buttons.push(props); },
    input(this: Panel, props: Input) { inputs.push(props); },
    checkbox(this: Panel, props: Checkbox) { checks.push(props); },
    markdown(this: Panel, props: { text: string }) { markdown.push(props.text); },
  } as unknown as Panel;
  for (const kind of ["box", "hstack", "vstack", "scrollview"] as const) {
    panel[kind] = function(this: Panel, props: Container & { render: Callback<[Panel]> }) { props.render(panel); };
  }
  function render(surface: ttt.Surface) { buttons = []; inputs = []; checks = []; markdown = []; surface.render(panel); }
  function click(label: string) { const button = buttons.find(b => b.label === label); check(button !== undefined, `missing ${label}`); button!.on_click!(); }
  const detail: PullResponse = { title: "Fixture", html_url: "https://github.com/example/repo/pull/7", user: { login: "author" },
    head: { sha: "a".repeat(40) }, base: { sha: "c".repeat(40) }, state: "open" };
  state.repo = "example/repo"; state.url = "example/repo";
  openPull(7); response(next(), detail);
  const diff = next();
  check(diff.args[1] === `repos/example/repo/compare/${detail.base.sha}...${detail.head.sha}`, "diff not bound to immutable revisions");
  check(diff.args[3] === "Accept: application/vnd.github.diff", "diff media type");
  response(diff, "immutable diff");
  check(displayed === "immutable diff" && state.current?.sha === detail.head.sha, "displayed revision mismatch");
  const pr = state.current!;
  response(next(), ""); response(next(), "");

  const previous = state.current;
  openPull(7); response(next(), detail); response(next(), " \n\t");
  check(state.opening === undefined && state.current === previous && state.error.includes("no changes"), "empty diff left opening stuck");
  check(displayed === "immutable diff", "empty diff replaced displayed view");
  openPull(7); response(next(), detail); response(next(), "refreshed immutable diff");
  check(state.current?.tab === pr.tab && displayed === "refreshed immutable diff", "refresh replaced detail identity");
  response(next(), ""); response(next(), "");

  const ci = createCI(pr.repo, pr.number, "d".repeat(40));
  state.current = { ...pr, ci }; refreshCI(ci);
  const a1 = next(), a2 = next();
  state.current = undefined; response(a1, "");
  state.current = { ...pr, ci }; refreshCI(ci);
  const b1 = next(), b2 = next();
  state.current = undefined; response(a2, "");
  check(ci.loading, "stale callback cleared newer request");
  state.current = { ...pr, ci };
  response(b1, json.encode({ name: "Startup", status: "completed", conclusion: "startup_failure" })); response(b2, "");
  check(ci.loaded && !ci.loading && ci.counts.failed === 1, "current CI result or startup failure lost");

  state.current = pr; loadPulls(true); const list = next();
  markMerged(pr.repo, 88, "Merged while loading");
  response(list, [{ number: 88, title: "Merged while loading", state: "OPEN" }]);
  check(!state.loading && state.prs.length === 0, "pending list resurrected merged PR");

  state.current = pr; openReview(); render(dialog!);
  inputs[0].on_change!("failed message"); render(dialog!); click("Comment"); render(dialog!);
  check(inputs.length === 0, "pending review still has an input");
  response(next(), "", "fetch failed"); render(dialog!);
  check(inputs[0].value === "failed message", "failed review did not restore editable draft");
  ttt.close_dialog(); openReview(); render(dialog!);
  inputs[0].on_change!("submitted message"); checks[0].on_change!(true);
  render(dialog!); click("&Approve & merge");
  render(dialog!);
  check(inputs.length === 0 && state.review?.message === "submitted message", "busy review remains editable");
  check(markdown[0] === "submitted message", "submitted preview lost the message");
  ttt.close_dialog(); response(next(), detail);
  const approval = next();
  const payload = json.decode(approval.stdin!) as { body: string; event: string; commit_id: string };
  check(payload.body === "submitted message" && payload.event === "APPROVE" && payload.commit_id === pr.sha, "review payload changed during submission");
  response(approval, { id: 1 }); response(next(), "", "merge failed");
  check(state.review?.submitted === true && !state.review.busy, "approval retry lost after Escape");
  const retry = state.review;
  openMerge(); render(dialog!); click("Cancel");
  check(state.review === retry, "Merge cancel replaced approved draft");
  openReview(); render(dialog!); check(state.review === retry, "reopen replaced approved draft"); click("Retry merge");
  const mergeRetry = next();
  check(mergeRetry.args.includes("PUT"), "retry submitted another approval");
  response(mergeRetry, "", "still blocked"); render(dialog!); click("New review"); render(dialog!);
  check(state.review !== retry && !state.review?.submitted && inputs.length === 1 && buttons.some(button => button.label === "Comment"), "cannot leave retry for a new comment");
  state.review = undefined; dialog = undefined; state.current = pr;

  openComments(); response(next(), ""); response(next(), "");
  response(next(), json.encode({ id: "thread", path: "file.go", line: 1, viewerCanReply: true, viewerCanResolve: true,
    comments: { pageInfo: { hasNextPage: true }, nodes: [{ author: { login: "reviewer" }, body: "déjà", url: "https://github.com/example/repo/pull/7#discussion_r1" }] } }));
  render(tab!);
  check(markdown[0].includes("déjà") && !markdown[0].includes("déj</summary>"), "UTF-8 summary damaged");
  check(markdown[0].includes("first 50 comments") && markdown[0].includes("#discussion_r1"), "thread truncation not disclosed");
  const initial = markdown[0]; click("Expand all"); render(tab!);
  check(markdown[0] !== initial && markdown[0].includes(" open>"), "expand all did not reset disclosures");
  click("Collapse all"); render(tab!); check(!markdown[0].includes(" open>"), "collapse all retained unresolved thread");
  click("Reply"); render(tab!); inputs[0].on_change!("sent"); render(tab!); click("Send");
  inputs[0].on_change!("sent plus later edit"); response(next(), { data: {} }); render(tab!);
  check(inputs[0].value === "sent plus later edit", "reply submission deleted later edits");
  click("Send"); tab!.on_close!(); response(next(), "", "reply write failed");
  check(notices.includes("reply write failed"), "closed tab suppressed write failure");
  notify("PR Review TS lifecycle contracts passed");
}
ttt.register({ commands: [{ id: "tests.contracts", title: "Lifecycle contracts", handler: run }] });
