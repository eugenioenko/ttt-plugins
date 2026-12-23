import * as ttt from "ttt";
import { h, Fragment, view } from "ttt-plugins-ts/jsx";
import type { Style } from "ttt-plugins-ts/widgets";
import type { CI, JobStatus } from "./model";
import { state } from "./model";
import { gh, decode, lines } from "./github";

const pending: JobStatus = { icon: "◷", style: "muted", label: "Pending", bucket: "pending" };
const statuses: Record<string, JobStatus> = {
  success: { icon: "✓", style: "success", label: "Passed", bucket: "passed" },
  in_progress: { ...pending, label: "Running" },
};
for (const [key, label] of [["failure", "Failed"], ["error", "Failed"], ["startup_failure", "Failed"], ["timed_out", "Timed out"], ["action_required", "Action required"], ["stale", "Stale"]]) {
  statuses[key] = { icon: "✕", style: "danger", label, bucket: "failed" };
}
for (const [key, label] of [["cancelled", "Cancelled"], ["skipped", "Skipped"], ["neutral", "Neutral"]]) {
  statuses[key] = { icon: "−", style: "muted", label, bucket: "skipped" };
}
export function createCI(repo: string, number: number, sha: string): CI {
  const id = `ci:${repo}#${number}:${sha}`;
  return state.ciTabs[id] ?? { id, repo, number, sha, jobs: [], errors: [], loading: false, loaded: false, request: 0,
    counts: { passed: 0, pending: 0, failed: 0, skipped: 0 } };
}
function live(ci: CI) { return state.current?.ci === ci || state.ciTabs[ci.id] === ci; }
export function refreshCI(ci: CI) {
  if (ci.loading || !live(ci)) return;
  ci.loading = true;
  const request = ++ci.request;
  const jobs: CI["jobs"] = [], errors: string[] = [];
  let remaining = 2;
  const base = `repos/${ci.repo}/commits/${ci.sha}`;
  for (const source of [
    { path: `${base}/check-runs?filter=latest&per_page=100`, query: ".check_runs[] | @json", checks: true },
    { path: `${base}/status?per_page=100`, query: ".statuses[] | @json", checks: false },
  ]) {
    gh(["api", "--paginate", source.path, "--jq", source.query], undefined, (text, err) => {
      if (request !== ci.request) return;
      if (!live(ci)) { ci.request++; ci.loading = false; return; }
      if (err) errors.push(err);
      else for (const line of lines(text)) {
        const parsed = decode<{ name?: string; context?: string; status?: string; conclusion?: string; state?: string }>(line), job = parsed.value;
        if (!job || typeof (job.name ?? job.context) !== "string") { errors.push(parsed.error ?? "GitHub returned an invalid CI job"); break; }
        const status = source.checks ? (job.status === "completed" ? job.conclusion : job.status) : job.state;
        jobs.push({ name: (job.name ?? job.context)!, status: statuses[status ?? ""] ?? pending });
      }
      if (--remaining === 0) {
        jobs.sort((a, b) => a.name.toLowerCase() < b.name.toLowerCase() ? -1 : a.name.toLowerCase() > b.name.toLowerCase() ? 1 : 0);
        ci.jobs = jobs; ci.errors = errors; ci.loading = false; ci.loaded = true;
        ci.counts = { passed: 0, pending: 0, failed: 0, skipped: 0 };
        for (const job of jobs) ci.counts[job.status.bucket]++;
      }
    });
  }
}
export function ciCounts(ci: CI): { text: string; style: Style }[] {
  if (!ci.loaded) return [{ text: "…", style: "muted" }];
  if (ci.errors.length > 0) return [{ text: "!", style: "danger" }];
  const counts: { text: string; style: Style }[] = [
    { text: String(ci.counts.passed), style: "success" }, { text: String(ci.counts.pending), style: "warning" },
    { text: String(ci.counts.failed), style: "danger" },
  ];
  if (ci.counts.skipped > 0) counts.push({ text: String(ci.counts.skipped), style: "muted" });
  return counts;
}
export function openCI() {
  const pr = state.current;
  if (!pr) { ttt.notify("Open a pull request first"); return; }
  const ci = pr.ci;
  if (state.ciTabs[ci.id]) { ttt.focus_tab(ci.id); return; }
  state.ciTabs[ci.id] = ci;
  ttt.open_tab({ id: ci.id, title: `CI · PR #${pr.number}`, on_close: () => { delete state.ciTabs[ci.id]; },
    render: view(() => <>
      <hstack height={1} gap={1} padding_left={1} padding_right={1}>
        <label text={`CI · ${ci.repo} #${pr.number}`} style="bold" />
        <button label="Refresh" disabled={ci.loading} on_click={() => refreshCI(ci)} />
      </hstack>
      <label text={`Commit ${ci.sha.slice(0, 8)} · Updates every 30s`} style="muted" padding_left={1} />
      <divider />
      {ci.loading && <label text="Loading CI…" style="muted" padding_left={1} />}
      {ci.errors.map(text => <label text={text} style="danger" padding_left={1} />)}
      {ci.loaded && !ci.loading && ci.jobs.length === 0 && ci.errors.length === 0 && <label text="No CI jobs reported for this commit." style="muted" padding_left={1} />}
      <scrollview>{ci.jobs.map(job => <hstack height={1} gap={1} padding_left={1} padding_right={1}>
        <label text={job.status.icon} style={job.status.style} width={2} />
        <label text={job.name} style={job.status.style} />
        <label text={job.status.label} style={job.status.style} width={16} />
      </hstack>)}</scrollview>
    </>),
  });
  refreshCI(ci);
}
export function pollCI() {
  if (state.current) refreshCI(state.current.ci);
  for (const ci of Object.values(state.ciTabs)) if (ci && ci !== state.current?.ci) refreshCI(ci);
}
