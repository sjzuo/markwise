import { syntaxTree } from "@codemirror/language";
import { RangeSetBuilder, StateEffect, StateField } from "@codemirror/state";
import { Decoration, EditorView, GutterMarker, gutter, type ViewUpdate } from "@codemirror/view";

type FoldRange = {
  headingFrom: number;
  from: number;
  to: number;
  level: number;
};

const toggleFoldEffect = StateEffect.define<FoldRange>();

class FoldPlaceholder extends (class {}) {}

class HeadingGutterMarker extends GutterMarker {
  constructor(
    readonly level: number,
    readonly headingFrom: number,
    readonly foldRange: FoldRange,
    readonly collapsed: boolean,
  ) {
    super();
  }

  eq(other: GutterMarker): boolean {
    return other instanceof HeadingGutterMarker &&
      other.level === this.level &&
      other.headingFrom === this.headingFrom &&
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
      view.dispatch({ effects: toggleFoldEffect.of(this.foldRange) });
    });
    return button;
  }

  ignoreEvent(): boolean {
    return true;
  }
}

const foldedRanges = StateField.define<readonly FoldRange[]>({
  create: () => [],
  update(value, transaction) {
    let ranges = value.map(range => ({
      ...range,
      headingFrom: transaction.changes.mapPos(range.headingFrom, 1),
      from: transaction.changes.mapPos(range.from, 1),
      to: transaction.changes.mapPos(range.to, -1),
    })).filter(range => range.from < range.to);

    for (const effect of transaction.effects) {
      if (!effect.is(toggleFoldEffect)) continue;
      const existing = ranges.findIndex(range => range.headingFrom === effect.value.headingFrom);
      if (existing >= 0) {
        ranges = ranges.filter((_, index) => index !== existing);
      } else {
        ranges = [...ranges, effect.value];
      }
    }

    if (transaction.docChanged) {
      const headings = collectHeadings(transaction.state);
      ranges = ranges.filter(range =>
        headings.some(heading => heading.headingFrom === range.headingFrom),
      );
    }
    return ranges;
  },
  provide: field => EditorView.decorations.from(field, ranges =>
    Decoration.set(ranges.map(range =>
      Decoration.replace({
        block: true,
        widget: {
          toDOM() {
            const placeholder = document.createElement("div");
            placeholder.className = "cm-fold-placeholder";
            placeholder.textContent = "…";
            placeholder.setAttribute("aria-label", "已折叠章节");
            return placeholder;
          },
          eq() { return true; },
          ignoreEvent() { return true; },
        },
      }).range(range.from, range.to),
    ), true),
  ),
});

function collectHeadings(state: EditorView["state"]): Array<{
  level: number;
  headingFrom: number;
  foldRange: FoldRange;
}> {
  const nodes: Array<{ level: number; from: number }> = [];
  syntaxTree(state).iterate({
    enter(node) {
      const match = /^ATXHeading([1-6])$/.exec(node.name);
      if (match) nodes.push({ level: Number(match[1]), from: node.from });
    },
  });

  return nodes.map((node, index) => {
    const headingLine = state.doc.lineAt(node.from);
    const nextHeading = nodes.slice(index + 1).find(candidate => candidate.level <= node.level);
    const from = Math.min(headingLine.to + (headingLine.to < state.doc.length ? 1 : 0), state.doc.length);
    const to = nextHeading
      ? state.doc.lineAt(nextHeading.from).from
      : state.doc.length;
    return {
      level: node.level,
      headingFrom: node.from,
      foldRange: { headingFrom: node.from, from, to, level: node.level },
    };
  }).filter(item => item.foldRange.from < item.foldRange.to);
}

function headingGutter(view: EditorView) {
  const folded = view.state.field(foldedRanges);
  const builder = new RangeSetBuilder<GutterMarker>();
  for (const heading of collectHeadings(view.state)) {
    const collapsed = folded.some(range => range.headingFrom === heading.headingFrom);
    builder.add(
      heading.headingFrom,
      heading.headingFrom,
      new HeadingGutterMarker(heading.level, heading.headingFrom, heading.foldRange, collapsed),
    );
  }
  return builder.finish();
}

export const headingGutterExtension = [
  foldedRanges,
  gutter({
    class: "cm-heading-gutter",
    markers: headingGutter,
    initialSpacer: () => new HeadingGutterMarker(1, 0, { headingFrom: 0, from: 0, to: 0, level: 1 }, false),
  }),
  EditorView.updateListener.of((update: ViewUpdate) => {
    if (update.docChanged || update.transactions.some(transaction =>
      transaction.effects.some(effect => effect.is(toggleFoldEffect)),
    )) {
      // Gutter markers are recomputed by CodeMirror after the state update.
    }
  }),
];
