export type Style = "default" | "muted" | "bold" | "success" | "warning" | "danger" | "code" | "accent" | "filled" | "inverse" | "bracket" | "link";
export type Callback<A extends unknown[] = []> = (this: void, ...args: A) => void;
export interface Spacing {
  width?: number; height?: number;
  padding_top?: number; padding_bottom?: number; padding_left?: number; padding_right?: number;
  margin_top?: number; margin_bottom?: number; margin_left?: number; margin_right?: number;
}
export interface Border {
  border?: boolean; border_top?: boolean; border_bottom?: boolean; border_left?: boolean; border_right?: boolean;
}
export type MenuEntry = { separator: true } | { label: string; command: string; checked?: boolean; disabled?: boolean };
export interface Label extends Spacing, Border { text: string; style?: Style; badge?: string }
export interface Button extends Spacing { label: string; style?: Style; disabled?: boolean; on_click?: Callback }
export interface Input extends Spacing, Border {
  value?: string; placeholder?: string; prefix?: string; title?: string; autofocus?: boolean;
  multiline?: boolean; wrap?: boolean; min_rows?: number; max_rows?: number; password?: boolean;
  clear_on_submit?: boolean; on_change?: Callback<[string]>; on_submit?: Callback<[string]>;
}
export interface Checkbox extends Spacing { label: string; checked?: boolean; style?: Style; on_change?: Callback<[boolean]> }
export interface Container extends Spacing, Border { gap?: number; align?: "left" | "center" | "right"; title?: string }
export interface Node { id: string; label: string; badge?: string; icon?: string; muted?: boolean; expanded?: boolean; expandable?: boolean; children?: Node[] }
export interface List extends Spacing {
  items: Node[]; active?: string; badge_right?: boolean; on_select?: Callback<[Node]>;
  on_expand?: Callback<[Node]>; on_command?: Callback<[string, Node]>; node_menu?: MenuEntry[]; key_commands?: Record<string, string>;
}
export interface Table extends Spacing {
  columns: { label: string; width?: number; min_width?: number; align?: "left" | "center" | "right" }[];
  rows: string[][]; selected?: number; loading?: boolean; empty?: string; inset?: number;
  on_select?: Callback<[number]>; on_activate?: Callback<[number]>; on_command?: Callback<[string, number]>;
}
export interface WidgetProps {
  label: Label;
  title: Label;
  button: Button;
  input: Input;
  checkbox: Checkbox;
  divider: Record<string, never>;
  vstack: Container;
  hstack: Container;
  box: Container;
  scrollview: Container;
  markdown: Spacing & { text: string; wrap_width?: number; full_width_dividers?: boolean };
  list: List;
  tree: List;
  table: Table;
  dropdown: Spacing & { label: string; entries: MenuEntry[]; on_menu?: Callback<[string]> };
  progress: Spacing & { value: number; style?: Style; char?: string };
  tabs: Spacing & { items: { id: string; label: string }[]; active?: string; on_change?: Callback<[string]> };
}
export type WidgetName = keyof WidgetProps;
export type ContainerName = "vstack" | "hstack" | "box" | "scrollview";
export type NativeProps<K extends WidgetName> = WidgetProps[K] & (K extends ContainerName ? { render: Callback<[Panel]> } : {});
export type Panel = {
  [K in WidgetName]: (this: Panel, props: NativeProps<K>) => void;
} & {
  size(this: Panel): LuaMultiReturn<[number, number]>;
  redraw(this: Panel): void;
};
