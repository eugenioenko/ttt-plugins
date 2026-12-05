declare module "ttt" {
  type Callback<A extends unknown[] = []> = import("./widgets").Callback<A>;
  type Panel = import("./widgets").Panel;
  type MenuEntry = import("./widgets").MenuEntry;
  export interface Surface {
    render: Callback<[Panel]>;
    on_close?: Callback;
  }
  export interface Command { id: string; title: string; handler: Callback }
  export function register(config: {
    sidebar?: Surface & { title: string; icon?: string | { plain: string; nerd?: string }; actions?: MenuEntry[]; on_action?: Callback<[string]> };
    bottom?: Surface & { title: string };
    commands?: Command[];
    keybindings?: { key: string; command: string }[];
  }): void;
  export function open_dialog(config: Surface & { title: string; width?: number; height?: number }): boolean;
  export function close_dialog(): void;
  export function open_tab(config: Surface & { id?: string; title: string; focus?: boolean }): string;
  export function close_tab(id: string): void;
  export function focus_tab(id: string): boolean;
  export function focus_panel(area: "sidebar" | "bottom"): boolean;
  export function show_panel(area: "sidebar" | "bottom"): boolean;
  export function notify(message: string, level?: "info" | "warn" | "error"): void;
  export function log(level: "debug" | "info" | "warn" | "error", message: string): void;
  export function exec_command(id: string): void;
  export function open_readonly(title: string, lines: string[], file_path?: string): void;
  export function open_changes(config: { id?: string; title?: string; description?: string; diff: string }): LuaMultiReturn<[string | undefined, string | undefined]>;
  export function set_interval(ms: number, callback: Callback): number;
  export function set_timeout(ms: number, callback: Callback): number;
  export function clear_timeout(id: number): void;
  export function clear_interval(id: number): void;
}
declare module "ttt.editor" {
  export function file_path(): string;
  export function file_name(): string;
  export function language(): string;
  export function line_count(): number;
  export function selection_text(): string;
  export function cursor(): { line: number; col: number };
}
declare module "ttt.storage" {
  export function get(key: string): unknown;
  export function set(key: string, value: unknown): void;
}
declare module "ttt.json" {
  export function encode(value: unknown): string;
  export function decode(text: string): unknown;
}
declare module "ttt.text" {
  export function width(text: string): number;
  export function truncate(text: string, width: number, suffix?: string): string;
}
declare module "ttt.system" {
  type Callback<A extends unknown[] = []> = import("./widgets").Callback<A>;
  export interface ExecResult { stdout: string; stderr: string; exit_code: number }
  export function exec_async(command: string, args: string[], options: { stdin?: string }, callback: Callback<[ExecResult]>): void;
}
