export type Style =
  "default" | "muted" | "border" | "success" | "danger" |
  "warning" | "selected" | "item" | "line" | "input" |
  "bold" | "italic" | "code" | "bookmark" | "highlight" |
  "highlight_strong" | "reverse" | "hide" | "note" | "syntax_comment" |
  "syntax_string" | "syntax_keyword" | "syntax_number" | "syntax_operator" | "syntax_function" |
  "syntax_type" | "syntax_builtin" | "syntax_variable" | "syntax_tag" | "syntax_attribute" |
  "syntax_regexp" | "syntax_heading" | "syntax_bold" | "syntax_italic" | "syntax_quote" |
  "syntax_inserted" | "syntax_deleted" | "syntax_invalid" | "syntax_control" | "syntax_storage" |
  "syntax_constant" | "syntax_escape" | "syntax_parameter" | "syntax_property" | "syntax_self" |
  "syntax_namespace" | "syntax_decorator" | "syntax_link" | "syntax_code" | "syntax_interpolation" |
  "syntax_selector" | "syntax_readonly_variable";
export type Callback<A extends unknown[] = []> = (this: void, ...args: A) => void;
export interface Spacing {
  padding_top?: number; padding_bottom?: number; padding_left?: number; padding_right?: number;
  margin_top?: number; margin_bottom?: number; margin_left?: number; margin_right?: number;
}
export interface Border {
  border?: boolean; border_top?: boolean; border_bottom?: boolean; border_left?: boolean; border_right?: boolean;
}
export type MenuEntry = { separator: true } | { label: string; command: string; checked?: boolean };
export interface Label extends Spacing, Border { text: string; style?: Style; badge?: string; width?: number }
export interface Title extends Spacing { text: string; badge?: string; icon?: string; padded?: boolean; menu?: MenuEntry[]; on_menu?: Callback<[string]> }
export interface Button extends Spacing { label: string; style?: "filled" | "inverse" | "bracket" | "link" | "muted"; disabled?: boolean; on_click?: Callback }
export interface Input extends Spacing {
  border?: boolean;
  value?: string; placeholder?: string; prefix?: string; title?: string; autofocus?: boolean;
  multiline?: boolean; wrap?: boolean; min_rows?: number; max_rows?: number; password?: boolean;
  clear_on_submit?: boolean; on_change?: Callback<[string]>; on_submit?: Callback<[string]>;
}
export interface Checkbox extends Spacing { label: string; checked?: boolean; style?: Style; on_change?: Callback<[boolean]> }
export interface VStack extends Spacing { gap?: number }
export interface HStack extends Spacing { gap?: number; height?: number; align?: "left" | "center" | "right" }
export interface Box extends Spacing, Border { width?: number; height?: number; title?: string }
export interface ScrollView extends Spacing { follow?: boolean }
export type Container = VStack | HStack | Box | ScrollView;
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
  title: Title;
  button: Button;
  input: Input;
  checkbox: Checkbox;
  divider: Record<string, never>;
  vstack: VStack;
  hstack: HStack;
  box: Box;
  scrollview: ScrollView;
  markdown: Spacing & { text: string; wrap_width?: number; full_width_dividers?: boolean; follow?: boolean };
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
