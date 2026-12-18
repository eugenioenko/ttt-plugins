import * as ttt from "ttt";
import * as storage from "ttt.storage";
import { state, redraw } from "./model";
import type { PullItem, PullResponse } from "./model";
import { gh, decode, repository, fail } from "./github";
import { createCI, refreshCI } from "./ci";

const merged: Record<string, boolean> = {};
export function markMerged(repo: string, number: number, title: string) {
  merged[`${repo}#${number}`] = true;
  if (state.repo === repo) updateListItem(number, title, "MERGED", false);
}

const saved = storage.get("saved_repositories");
if (typeof saved === "object" && saved !== null && Array.isArray(saved)) {
  const seen: Record<string, boolean> = {};
  for (const value of saved) {
    const parsed = typeof value === "string" ? repository(value) : undefined;
    if (parsed && !seen[parsed.repo.toLowerCase()]) {
      seen[parsed.repo.toLowerCase()] = true; state.saved.push(`https://github.com/${parsed.repo}`);
    }
  }
}
export function saveRepository() {
  const repo = state.current?.repo ?? repository(state.url)?.repo;
  if (!repo) { ttt.notify("Load a repository first"); return; }
  const url = `https://github.com/${repo}`;
  if (state.saved.some(existing => existing.toLowerCase() === url.toLowerCase())) { ttt.notify("Repository already saved"); return; }
  const urls = [...state.saved, url].sort();
  const [ok, err] = pcall(storage.set, "saved_repositories", urls);
  if (!ok) { fail(String(err)); return; }
  state.saved = urls; ttt.notify(`Saved ${repo}`); redraw();
}
export function updateListItem(number: number, title: string, status: string, isDraft?: boolean) {
  const index = state.prs.findIndex(item => item.number === number);
  if (index < 0) return;
  if (!state.single && (status === "OPEN" ? "open" : "closed") !== state.prState) state.prs.splice(index, 1);
  else Object.assign(state.prs[index], { title, state: status, isDraft });
}
export function loadPulls(keepCurrent = false) {
  if (state.review?.busy) return;
  const parsed = repository(state.url);
  if (!parsed) { fail("Enter a repository or pull request URL"); return; }
  const { repo } = parsed, number = keepCurrent ? undefined : parsed.number;
  const generation = ++state.listGeneration;
  if (!keepCurrent) { state.openGeneration++; state.current = undefined; state.opening = number; }
  state.repo = repo; state.prs = []; state.single = number !== undefined; state.error = ""; state.loading = true;
  const fields = "number,title,author,isDraft,state,url";
  gh(number !== undefined ? ["pr", "view", String(number), "--repo", repo, "--json", fields] :
    ["pr", "list", "--repo", repo, "--state", state.prState, "--limit", "100", "--json", fields], undefined, (text, err) => {
    if (generation !== state.listGeneration) return;
    state.loading = false;
    const result = decode<PullItem[] | PullItem>(text);
    if (err || !result.value) { state.opening = undefined; fail(err ?? result.error!); return; }
    state.prs = number !== undefined ? [result.value as PullItem] : result.value as PullItem[];
    for (const item of state.prs) if (merged[`${repo}#${item.number}`]) item.state = "MERGED";
    if (!state.single && state.prState === "open") state.prs = state.prs.filter(item => item.state !== "MERGED");
    if (number !== undefined) openPull(number);
  });
}
export function switchPullState(next: string) {
  if (next === state.prState) return;
  state.prState = next;
  if (state.repo !== "") { state.url = `https://github.com/${state.repo}`; loadPulls(true); }
  redraw();
}
export function openPull(number: number) {
  if (state.review?.busy) return;
  const generation = ++state.openGeneration, repo = state.repo;
  const previous = state.current?.number === number ? state.current : undefined;
  state.current = undefined; state.error = ""; state.opening = number;
  function failed(message: string) { state.current = previous; state.opening = undefined; fail(message); }
  gh(["api", `repos/${repo}/pulls/${number}`], undefined, (text, err) => {
    if (generation !== state.openGeneration) return;
    if (err) { failed(err); return; }
    const result = decode<PullResponse>(text), pr = result.value;
    if (!pr) { failed(result.error!); return; }
    if (!pr.base?.sha || !pr.head?.sha) { failed("GitHub returned missing diff revisions"); return; }
    gh(["api", `repos/${repo}/compare/${pr.base.sha}...${pr.head.sha}`, "-H", "Accept: application/vnd.github.diff"], undefined, (diff, diffError) => {
      if (generation !== state.openGeneration) return;
      if (diffError) { failed(diffError); return; }
      const [contentStart] = string.find(diff, "%S");
      if (contentStart === undefined) { failed("This pull request has no changes to show"); return; }
      const [id, viewError] = ttt.open_changes({ id: pr.html_url, title: `PR #${number}: ${pr.title}`,
        description: `@${pr.user.login} · ${pr.html_url}\n\n${pr.body ?? ""}`, diff });
      if (!id) { failed(viewError ?? "Could not open changes"); return; }
      state.opening = undefined;
      const status = pr.merged ? "MERGED" : (pr.state ?? "unknown").toUpperCase();
      updateListItem(number, pr.title, status, pr.draft);
      const ci = createCI(repo, number, pr.head.sha);
      state.current = { repo, number, title: pr.title, sha: pr.head.sha, tab: id, status,
        comments: (pr.comments ?? 0) + (pr.review_comments ?? 0), ci };
      refreshCI(ci);
    });
  });
}
export function refreshPull() {
  if (state.current) openPull(state.current.number); else ttt.notify("Open a pull request first");
}
