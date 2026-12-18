import * as ttt from "ttt";
import * as textWidth from "ttt.text";
import { h, Fragment, view } from "ttt-plugins-ts/jsx";
import { state } from "./model";
import { gh, decode, lines, replace, trim, trimEnd } from "./github";

interface Comment { url?: string; author?: { login: string }; user?: { login: string }; createdAt?: string; created_at?: string; submitted_at?: string; body?: string }
interface Thread { id: string; path?: string; line?: number; originalLine?: number; isResolved?: boolean; viewerCanReply?: boolean; viewerCanResolve?: boolean; comments?: { nodes: Comment[]; pageInfo?: { hasNextPage: boolean } }; busy?: boolean }
interface Entry { time: string; tag: string; summary: string; body: string; thread?: Thread; replying?: boolean; reply?: string }
interface Comments { entries: Entry[]; pending: number; errors: string[]; expandAll?: boolean; disclosureVersion: number }
const tabs: Record<string, Comments | undefined> = {};
const threadsQuery = `query($owner: String!, $name: String!, $number: Int!, $endCursor: String) {
  repository(owner: $owner, name: $name) { pullRequest(number: $number) {
    reviewThreads(first: 50, after: $endCursor) {
      pageInfo { hasNextPage endCursor }
      nodes { id isResolved path line originalLine viewerCanResolve viewerCanReply
        comments(first: 50) { pageInfo { hasNextPage } nodes { url author { login } body createdAt } }
      }
    }
  } }
}`;
const resolveMutation = "mutation($id: ID!) { resolveReviewThread(input: {threadId: $id}) { thread { isResolved } } }";
const replyMutation = "mutation($id: ID!, $body: String!) { addPullRequestReviewThreadReply(input: {pullRequestReviewThreadId: $id, body: $body}) { comment { id } } }";
function summary(body: string) {
  for (const line of lines(replace(replace(body, "<!%-%-.-%-%->", ""), "<[^>]*>", " "))) {
    const cleaned = trimEnd(replace(replace(replace(line, "^[%s#>*%-]+", ""), "[<>`*]", ""), "%s+", " "));
    if (cleaned !== "") return cleaned;
  }
  return "";
}
function block(author: string, time: string | undefined, body: string) {
  // Quoted closing disclosures otherwise terminate the surrounding native markdown disclosure.
  const [safe] = string.gsub("\n" + body, "\n(%s*>[^\n]*)", (line: string) =>
    "\n" + replace(replace(line, "</?details[^>]*>", ""), "</?summary[^>]*>", ""));
  return `**@${author}** · ${time ?? ""}\n\n${safe.slice(1)}`;
}
function threadEntry(thread: Thread): Entry {
  const nodes = thread.comments?.nodes ?? [], first = nodes[0];
  return { thread, time: first?.createdAt ?? "", tag: thread.isResolved ? "Resolved" : "Open",
    summary: `${thread.path ?? "?"}:${thread.line ?? thread.originalLine ?? "?"} · @${first?.author?.login ?? "ghost"}: ${summary(first?.body ?? "")}`,
    body: nodes.map(c => block(c.author?.login ?? "ghost", c.createdAt, c.body ?? "")).join("\n\n---\n\n") +
      (thread.comments?.pageInfo?.hasNextPage ? `\n\nShowing the first 50 comments. [View the complete thread on GitHub](${first?.url ?? ""})` : "") };
}
function markdown(entry: Entry, open: boolean, version: number) {
  const tag = entry.tag + " ".repeat(Math.max(0, 8 - textWidth.width(entry.tag)));
  const title = textWidth.truncate(`${tag}  ${entry.summary}`, 72, "…");
  return `<details data-bulk-version="${version}"${open ? " open" : ""}>\n<summary>${title}</summary>\n\n${entry.body}\n</details>`;
}
export function openComments() {
  const pr = state.current;
  if (!pr) { ttt.notify("Open a pull request first"); return; }
  const id = `comments:${pr.repo}#${pr.number}`;
  if (tabs[id]) { ttt.focus_tab(id); return; }
  const comments: Comments = { entries: [], pending: 3, errors: [], disclosureVersion: 0 };
  tabs[id] = comments;
  function sort() { comments.entries.sort((a, b) => a.time < b.time ? -1 : a.time > b.time ? 1 : 0); }
  function action(entry: Entry, args: string[], done: () => void) {
    const thread = entry.thread!;
    if (thread.busy) return;
    thread.busy = true;
    gh(args, undefined, (_, err) => {
      if (err) ttt.notify(err, "error");
      if (tabs[id] !== comments) return;
      thread.busy = false;
      if (err) { comments.errors.push(err); return; }
      done();
    });
  }
  function resolve(entry: Entry) {
    action(entry, ["api", "graphql", "-f", `query=${resolveMutation}`, "-f", `id=${entry.thread!.id}`], () => {
      entry.thread!.isResolved = true; entry.tag = "Resolved";
    });
  }
  function reply(entry: Entry) {
    const body = entry.reply ?? "";
    if (trim(body) === "") { ttt.notify("Write a reply first"); return; }
    action(entry, ["api", "graphql", "-f", `query=${replyMutation}`, "-f", `id=${entry.thread!.id}`, "-f", `body=${body}`], () => {
      const thread = entry.thread!;
      thread.comments ??= { nodes: [] };
      thread.comments.nodes.push({ author: { login: "you" }, body, createdAt: "just now" });
      entry.body = threadEntry(thread).body;
      if (entry.reply === body) { entry.replying = false; entry.reply = undefined; }
    });
  }
  function ThreadRow({ entry }: { entry: Entry }) {
    const thread = entry.thread;
    return <>
      <markdown text={markdown(entry, comments.expandAll ?? (!!thread && !thread.isResolved), comments.disclosureVersion)} padding_left={1} padding_right={1} />
      {thread && !thread.isResolved && <>
        {entry.replying && <box border padding_left={1} padding_right={1} margin_left={1} margin_right={1}>
          <input placeholder="Write a reply…" multiline min_rows={3} max_rows={6} autofocus value={entry.reply ?? ""} on_change={text => { entry.reply = text; }} />
        </box>}
        <hstack height={1} gap={1} padding_right={1}>
          <label text={thread.busy ? "Working…" : ""} style="muted" padding_left={thread.busy ? 1 : 0} />
          {!thread.busy && (entry.replying ? <>
            <button label="Cancel" padding_left={2} padding_right={2} on_click={() => { entry.replying = false; entry.reply = undefined; }} />
            <button label="Send" padding_left={2} padding_right={2} on_click={() => reply(entry)} />
          </> : <>
            {thread.viewerCanReply && <button label="Reply" padding_left={2} padding_right={2} on_click={() => { entry.replying = true; }} />}
            {thread.viewerCanResolve && <button label="Resolve" padding_left={2} padding_right={2} on_click={() => resolve(entry)} />}
          </>)}
        </hstack>
      </>}
      <divider />
    </>;
  }
  ttt.open_tab({ id, title: `Comments · PR #${pr.number}`, on_close: () => { if (tabs[id] === comments) delete tabs[id]; },
    render: view(() => <>
      <hstack height={1} gap={1} padding_right={1}>
        <label text={`Comments · PR #${pr.number}`} style="bold" padding_left={1} />
        <button label={comments.expandAll ? "Collapse all" : "Expand all"} padding_left={2} padding_right={2} on_click={() => { comments.expandAll = !comments.expandAll; comments.disclosureVersion++; }} />
      </hstack>
      <divider />
      {comments.pending > 0 && <label text="Loading comments…" style="muted" padding_left={1} />}
      {comments.errors.length > 0 && <label text={comments.errors.join("\n")} style="danger" padding_left={1} />}
      {comments.entries.length === 0 && comments.pending === 0 && <label text="No comments yet." style="muted" padding_left={1} />}
      <scrollview>{comments.entries.map(entry => <ThreadRow entry={entry} />)}</scrollview>
    </>),
  });
  for (const source of [
    { path: `repos/${pr.repo}/issues/${pr.number}/comments`, time: "created_at" as const },
    { path: `repos/${pr.repo}/pulls/${pr.number}/reviews`, time: "submitted_at" as const },
  ]) {
    gh(["api", "--paginate", source.path, "--jq", ".[] | @json"], undefined, (text, err) => {
      if (tabs[id] !== comments) return;
      comments.pending--;
      if (err) { comments.errors.push(err); return; }
      for (const line of lines(text)) {
        const parsed = decode<Comment>(line), c = parsed.value;
        if (!c) { comments.errors.push(parsed.error!); break; }
        if (typeof c.body === "string" && trim(c.body) !== "") {
          const author = c.user?.login ?? "ghost";
          comments.entries.push({ time: c[source.time] ?? "", tag: "Comment", summary: `@${author}: ${summary(c.body)}`, body: block(author, c[source.time], c.body) });
        }
      }
      sort();
    });
  }
  const [owner, name] = pr.repo.split("/");
  gh(["api", "graphql", "--paginate", "-f", `query=${threadsQuery}`, "-f", `owner=${owner}`, "-f", `name=${name}`, "-F", `number=${pr.number}`,
    "--jq", ".data.repository.pullRequest.reviewThreads.nodes[] | @json"], undefined, (text, err) => {
    if (tabs[id] !== comments) return;
    comments.pending--;
    if (err) { comments.errors.push(`Threads: ${err}`); return; }
    for (const line of lines(text)) {
      const parsed = decode<Thread>(line);
      if (!parsed.value) { comments.errors.push(parsed.error!); break; }
      comments.entries.push(threadEntry(parsed.value));
    }
    sort();
  });
}
