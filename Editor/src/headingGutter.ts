import { RangeSetBuilder, StateEffect, StateField } from "@codemirror/state";
import { syntaxTree } from "@codemirror/language";
import { Decoration, EditorView, GutterMarker, WidgetType, gutter } from "@codemirror/view";
import { buildHeadingStableIDs } from "./folding/stableHeadingID";

export type PersistedFoldRange = {
  stableID: string;
  level: number;
  folded: boolean;
};

type FoldRange = PersistedFoldRange & {
  headingFrom: number;
  from: number;
  to: number;
};

type FoldIntent = { stableID: string; level: number };

const toggleFoldEffect = StateEffect.define<FoldIntent>();
const restoreFoldEffect = StateEffect.define<readonly PersistedFoldRange[]>();

/** Restore only persisted folded IDs that still exist in the current document. */
export function restoreFoldState(folds: readonly PersistedFoldRange[]) {
  return restoreFoldEffect.of(folds);
}

/** Read the complete heading fold state for the native persistence contract. */
export function getPersistedFoldState(state: EditorView["state"]): PersistedFoldRange[] {
  return state.field(foldedRanges).map(({ stableID, level, folded }) => ({
    stableID,
    level,
    folded,
  }));
}

class FoldPlaceholder extends WidgetType {
  toDOM(): HTMLElement {
    const placeholder = document.createElement("div");
    placeholder.className = "cm-fold-placeholder";
    placeholder.textContent = "…";
    placeholder.setAttribute("aria-label", "已折叠章节");
    return placeholder;
  }

  eq(other: WidgetType): boolean {
    return other instanceof FoldPlaceholder;
  }

  ignoreEvent(): boolean {
    return true;
  }
}

class HeadingGutterMarker extends GutterMarker {
  constructor(
    readonly stableID: string,
    readonly level: number,
    readonly foldRange: FoldRange,
    readonly collapsed: boolean,
  ) {
    super();
  }

  eq(other: GutterMarker): boolean {
    return other instanceof HeadingGutterMarker &&
      other.stableID === this.stableID &&
      other.level === this.level &&
      other.collapsed === this.collapsed;
  }

  toDOM(view: EditorView): HTMLElement {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "cm-heading-gutter-button";
    button.setAttribute("aria-label", `${this.collapsed ? "展开" : "折叠"} H${this.level} 章节`);
    button.title = button.getAttribute("aria-label") ?? "";
    const chevron = document.createElement("span");
    chevron.className = `cm-heading-chevron${this.collapsed ? " is-collapsed" : ""}`;
    chevron.textContent = "⌄";
    const badge = document.createElement("span");
    badge.className = "cm-heading-level";
    badge.textContent = `H${this.level}`;
    button.append(chevron, badge);
    button.addEventListener("mousedown", event => event.preventDefault());
    button.addEventListener("click", event => {
      event.preventDefault();
      event.stopPropagation();
      view.dispatch({ effects: toggleFoldEffect.of({ stableID: this.stableID, level: this.level }) });
    });
    return button;
  }

  ignoreEvent(): boolean {
    return true;
  }
}

function collectHeadings(state: EditorView["state"]): FoldRange[] {
  const nodes: Array<{ level: number; from: number; text: string }> = [];
  syntaxTree(state).iterate({
    enter(node) {
      const match = /^ATXHeading([1-6])$/.exec(node.name);
      if (!match) return;
      const line = state.doc.lineAt(node.from);
      const heading = /^#{1,6}\\s+(.*)$/.exec(line.text);
      nodes.push({ level: Number(match[1]), from: node.from, text: heading?.[1] ?? "" });
    },
  });

  const identities = buildHeadingStableIDs(nodes);
  const nextBoundary = new Array<number | undefined>(nodes.length);
  const stack: number[] = [];
  for (let index = nodes.length - 1; index >= 0; index -= 1) {
    while (stack.length && nodes[stack[stack.length - 1]].level > nodes[index].level) {
      stack.pop();
    }
    nextBoundary[index] = stack.length ? stack[stack.length - 1] : undefined;
    stack.push(index);
  }

  return nodes.map((node, index) => {
    const headingLine = state.doc.lineAt(node.from);
    const nextHeadingIndex = nextBoundary[index];
    const from = Math.min(
      headingLine.to + (headingLine.to < state.doc.length ? 1 : 0),
      state.doc.length,
    );
    const to = nextHeadingIndex === undefined
      ? state.doc.length
      : state.doc.lineAt(nodes[nextHeadingIndex].from).from;
    return {
      stableID: identities[index].stableID,
      level: node.level,
      headingFrom: node.from,
      from,
      to,
      folded: false,
    };
  }).filter(range => range.from < range.to);
}

const foldedRanges = StateField.define<readonly FoldRange[]>({
  create: () => [],
  update(value, transaction) {
    let foldedIDs = value.filter(range => range.folded).map(range => range.stableID);

    for (const effect of transaction.effects) {
      if (effect.is(toggleFoldEffect)) {
        const existing = foldedIDs.indexOf(effect.value.stableID);
        foldedIDs = existing >= 0
          ? foldedIDs.filter(id => id !== effect.value.stableID)
          : [...foldedIDs, effect.value.stableID];
      } else if (effect.is(restoreFoldEffect)) {
        foldedIDs = effect.value.filter(fold => fold.folded).map(fold => fold.stableID);
      }
    }

    const headings = collectHeadings(transaction.state);
    const validIDs = new Set(headings.map(heading => heading.stableID));
    foldedIDs = foldedIDs.filter(id => validIDs.has(id));

    return headings.map(heading => ({
      ...heading,
      folded: foldedIDs.includes(heading.stableID),
    }));
  },
  provide: field => EditorView.decorations.from(field, ranges =>
    Decoration.set(ranges.filter(range => range.folded).map(range =>
      Decoration.replace({
        block: true,
        widget: new FoldPlaceholder(),
      }).range(range.from, range.to),
    ), true),
  ),
});

function headingGutter(view: EditorView) {
  const headings = view.state.field(foldedRanges);
  const builder = new RangeSetBuilder<GutterMarker>();
  for (const heading of headings) {
    builder.add(
      heading.headingFrom,
      heading.headingFrom,
      new HeadingGutterMarker(heading.stableID, heading.level, heading, heading.folded),
    );
  }
  return builder.finish();
}

export const headingGutterExtension = [
  foldedRanges,
  gutter({
    class: "cm-heading-gutter",
    markers: headingGutter,
    initialSpacer: () => new HeadingGutterMarker(
      "",
      1,
      { stableID: "", headingFrom: 0, from: 0, to: 0, level: 1, folded: false },
      false,
    ),
  }),
];
