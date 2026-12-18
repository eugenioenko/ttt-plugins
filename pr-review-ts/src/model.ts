import type { Panel, Style } from "ttt-plugins-ts/widgets";

export interface PullItem { number: number; title: string; state?: string; isDraft?: boolean }
export interface PullResponse {
  title: string; body?: string; html_url: string; user: { login: string }; head: { sha: string }; base: { sha: string };
  state?: string; merged?: boolean; draft?: boolean; comments?: number; review_comments?: number;
}
export type Bucket = "passed" | "pending" | "failed" | "skipped";
export interface JobStatus { icon: string; style: Style; label: string; bucket: Bucket }
export interface CI {
  id: string; repo: string; sha: string; number: number; jobs: { name: string; status: JobStatus }[];
  errors: string[]; loading: boolean; loaded: boolean; request: number; counts: Record<Bucket, number>;
}
export interface Pull {
  repo: string; number: number; title: string; sha: string; tab: string; status: string; comments: number; ci: CI;
}
export interface Draft { pr: Pull; message: string; merge: boolean; squash: boolean; busy: boolean; submitted: boolean; visible: boolean; error: string }
export const state: {
  url: string; repo: string; prs: PullItem[]; saved: string[]; prState: string; single: boolean;
  loading: boolean; error: string; listGeneration: number; openGeneration: number;
  current?: Pull; opening?: number; sidebar?: Panel; review?: Draft; ciTabs: Record<string, CI | undefined>;
} = {
  url: "", repo: "", prs: [], saved: [], prState: "open", single: false, loading: false,
  error: "", listGeneration: 0, openGeneration: 0, ciTabs: {},
};
export function redraw() { state.sidebar?.redraw(); }
