import { syntaxTree } from "@codemirror/language";
import { RangeSetBuilder, StateEffect, StateField } from "@codemirror/state";
import { Decoration, EditorView, GutterMarker, WidgetType, gutter } from "@codemirror/view";
import { buildHeadingStableIDs } from "./folding/stableHeadingID";

type FoldRange = {
  stableID: string;
  headingFrom: number;
  from: number;
  to: number;
  level: number;
};

type FoldIntent = { stableID: string; level: number };

const toggleFoldEffect = StateEffect.define<FoldIntent>();
const restoreFoldEffect = StateEffect.define<readonly string[]>();

/** Restore only persisted folded IDs that still exist in the current document. */
export function restoreFoldState(
  folds: readonly { stableID: string; level: number; folded: boolean }[],
) {
  return restoreFoldEffect.of(folds.filter(fold => fold.folded).map(fold => fold.stableID));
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
      const heading = /^#{1,6}\s+(.*)$/.exec(line.text);
      nodes.push({ level: Number(match[1]), from: node.from, text: heading?.[1] ?? "" });
    },
  });

  const identities = buildHeadingStableIDs(nodes);
  return nodes.map((node, index) => {
    const headingLine = state.doc.lineAt(node.from);
    const nextHeading = nodes.slice(index + 1).find(candidate => candidate.level <= node.level);
    const from = Math.min(
      headingLine.to + (headingLine.to < state.doc.length ? 1 : 0),
      state.doc.length,
    );
    const to = nextHeading ? state.doc.lineAt(nextHeading.from).from : state.doc.length;
    return {
      stableID: identities[index].stableID,
      level: node.level,
      headingFrom: node.from,
      from,
      to,
    };
  }).filter(range => range.from < range.to);
}

const foldedRanges = StateField.define<readonly FoldRange[]>({
  create: () => [],
  update(value, transaction) {
    let foldedIDs = value.map(range => range.stableID);

    for (const effect of transaction.effects) {
      if (effect.is(toggleFoldEffect)) {
        const existing = foldedIDs.indexOf(effect.value.stableID);
        foldedIDs = existing >= 0
          ? foldedIDs.filter(id => id !== effect.value.stableID)
          : [...foldedIDs, effect.value.stableID];
      } else if (effect.is(restoreFoldEffect)) {
        foldedIDs = [...effect.value];
      }
    }

    const headings = collectHeadings(transaction.state);
    const validIDs = new Set(headings.map(heading => heading.stableID));
    foldedIDs = foldedIDs.filter(id => validIDs.has(id));

    return headings.filter(heading => foldedIDs.includes(heading.stableID));
  },
  provide: field => EditorView.decorations.from(field, ranges =>
    Decoration.set(ranges.map(range =>
      Decoration.replace({
        block: true,
        widget: new FoldPlaceholder(),
      }).range(range.from, range.to),
    ), true),
  ),
});

function headingGutter(view: EditorView) {
  const folded = view.state.field(foldedRanges);
  const builder = new RangeSetBuilder<GutterMarker>();
  for (const heading of collectHeadings(view.state)) {
    const collapsed = folded.some(range => range.stableID === heading.stableID);
    builder.add(
      heading.headingFrom,
      heading.headingFrom,
      new HeadingGutterMarker(heading.stableID, heading.level, heading, collapsed),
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
      { stableID: "", headingFrom: 0, from: 0, to: 0, level: 1 },
      false,
    ),
  }),
];
