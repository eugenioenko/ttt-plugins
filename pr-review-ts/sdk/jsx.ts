import type { ContainerName, NativeProps, Panel, WidgetName, WidgetProps } from "./widgets";

export type Child = Element | string | number | boolean | null | undefined | Child[];
export type Component<P = {}> = (this: void, props: P & { children?: Child }) => Child;
export interface Element {
  type: WidgetName | Component<never>;
  props: object;
  children: Child[];
}
type Props = { [K in WidgetName]: WidgetProps[K] & (K extends ContainerName ? { children?: Child } : {}) };
declare global {
  namespace JSX {
    type ElementType = WidgetName | Component<never>;
    type Element = import("./jsx").Element;
    interface ElementChildrenAttribute { children: {} }
    interface IntrinsicElements extends Props {}
  }
}

export function h(type: Element["type"], props: object | null, ...children: Child[]): Element {
  // Lua's # operator is undefined for sparse tables; JSX may pass nil children.
  const compact: Child[] = [];
  const count = select("#", ...children);
  if (count === 0) {
    const child = (props as { children?: Child } | null)?.children;
    if (child !== undefined && child !== null) compact.push(child);
  }
  for (let i = 1; i <= count; i++) {
    const [child] = select(i, ...children);
    if (child !== undefined && child !== null && child !== false && child !== true) compact.push(child);
  }
  return { type, props: props ?? {}, children: compact };
}

export function Fragment(props: { children?: Child }): Child {
  return props.children;
}

function widget<K extends WidgetName>(panel: Panel, name: K, props: NativeProps<K>): void {
  (panel[name] as (this: Panel, props: NativeProps<K>) => void).call(panel, props);
}

export function render(panel: Panel, child: Child): void {
  if (child === undefined || child === null || typeof child === "boolean") return;
  if (typeof child === "string" || typeof child === "number") {
    panel.label({ text: String(child) });
  } else {
    const element = child as Element;
    if (element.type === undefined) {
      // ipairs and Array.isArray lose Lua arrays whose first or middle entries are nil.
      const entries: { index: number; child: Child }[] = [];
      for (const [index, item] of pairs(child)) {
        if (typeof index === "number") entries.push({ index, child: item as Child });
      }
      entries.sort((a, b) => a.index - b.index);
      for (const entry of entries) render(panel, entry.child);
      return;
    }
    if (typeof element.type === "function") {
      render(panel, element.type({ ...element.props, children: element.children } as never));
      return;
    }
    const name = element.type;
    if (name === "vstack" || name === "hstack" || name === "box" || name === "scrollview") {
      widget(panel, name, { ...element.props, render: (p: Panel) => {
        for (const item of element.children) render(p, item);
      } });
    } else {
      if (element.children.length > 0) error(`${name} does not accept children; use its text or label property`);
      widget(panel, name, element.props as NativeProps<typeof name>);
    }
  }
}

export function view(component: (this: void, panel: Panel) => Child): (this: void, panel: Panel) => void {
  return (panel) => render(panel, component(panel));
}
