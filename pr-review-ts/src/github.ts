import * as sys from "ttt.system";
import * as json from "ttt.json";
import * as ttt from "ttt";
import { state, redraw } from "./model";

export function gh(args: string[], body: string | undefined, callback: (text: string, error?: string) => void) {
  sys.exec_async("gh", args, { stdin: body ?? "" }, result => {
    callback(result.stdout, result.exit_code !== 0 ? result.stderr !== "" ? result.stderr : result.stdout : undefined);
    redraw();
  });
}
export function decode<T>(text: string): { value?: T; error?: string } {
  const [ok, result] = pcall(json.decode, text);
  return ok && result !== undefined ? { value: result as T } : { error: "GitHub returned invalid JSON" };
}
export function lines(text: string): string[] {
  const result: string[] = [];
  for (const [line] of string.gmatch(text, "[^\r\n]+")) result.push(line);
  return result;
}
export function replace(text: string, pattern: string, replacement: string): string {
  const [result] = string.gsub(text, pattern, replacement);
  return result;
}
export function trim(text: string): string {
  return replace(text, "^%s*(.-)%s*$", "%1");
}
export function trimEnd(text: string): string {
  return replace(text, "%s+$", "");
}
export function repository(raw: string): { repo: string; number?: number } | undefined {
  let text = trim(raw);
  for (const prefix of ["https://github.com/", "http://github.com/", "github.com/"]) {
    if (text.startsWith(prefix)) { text = text.slice(prefix.length); break; }
  }
  text = replace(replace(text, "/+$", ""), "%.git$", "");
  let [owner, name, number] = string.match(text, "^([%w_.-]+)/([%w_.-]+)/pull/(%d+)$");
  if (!owner) [owner, name] = string.match(text, "^([%w_.-]+)/([%w_.-]+)$");
  if (owner && name && owner !== "." && name !== "." && name !== "..") return { repo: `${owner}/${name}`, number: tonumber(number) };
}
export function fail(message: string) {
  state.error = trimEnd(message); ttt.log("error", state.error); redraw();
}
