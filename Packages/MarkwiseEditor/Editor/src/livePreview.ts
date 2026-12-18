import { syntaxTree } from "@codemirror/language";
import { RangeSetBuilder, type Range } from "@codemirror/state";
import { Decoration, EditorView, ViewPlugin, type ViewUpdate, WidgetType } from "@codemirror/view";

/**
 * A width-preserving placeholder for Markdown delimiters outside the active
 * syntax node. The original text remains in the document and in copy output.
 */
class HiddenMarkerWidget extends WidgetType {
  constructor(readonly text: string) {
    super();
  }

  eq(other: HiddenMarkerWidget): boolean {
    return this.text === other.text;
  }

  toDOM(): HTMLElement {
    const span = document.createElement("span");
    span.className = "cm-syntax-marker-ghost";
    span.textContent = this.text;
    span.setAttribute("aria-hidden", "true");
    return span;
  }

  ignoreEvent(): boolean {
    return true;
  }
}

type MarkerRange = { from: number; to: number; text: string };

function marker(
  view: EditorView,
  from: number,
  to: number,
  active: boolean,
  hidden: MarkerRange[],
  visible: Range<Decoration>[],
): void {
  if (from >= to) return;
  if (active) {
    visible.push(Decoration.mark({ class: "cm-syntax-marker-revealed" }).range(from, to));
  } else {
    hidden.push({ from, to, text: view.state.sliceDoc(from, to) });
  }
}

/**
 * M0 Live Preview foundation:
 * - Markdown remains the single source of truth.
 * - Inactive delimiters are replaced by equal-width invisible widgets.
 * - Active syntax nodes reveal their delimiters without changing typography.
 * - Hidden delimiter ranges are atomic for cursor navigation.
 *
 * Rich block widgets (tables, code cards, task controls) are added by their
 * dedicated editor extensions; this extension deliberately does not invent
 * alternate editing surfaces.
 */
export const livePreview = ViewPlugin.fromClass(
  class {
    decorations = Decoration.none;
    hiddenMarkers = Decoration.none;

    private isComposing = false;
    private resumeTimer: number | undefined;

    private readonly handleCompositionStart = (): void => {
      this.isComposing = true;
      if (this.resumeTimer !== undefined) window.clearTimeout(this.resumeTimer);
    };

    private readonly handleCompositionEnd = (): void => {
      if (this.resumeTimer !== undefined) window.clearTimeout(this.resumeTimer);
      this.resumeTimer = window.setTimeout(() => {
        this.isComposing = false;
        this.resumeTimer = undefined;
        this.rebuild();
      }, 300);
    };

    private readonly handleBeforeInput = (event: Event): void => {
      const input = event as InputEvent;
      if (input.inputType === "insertCompositionText") this.handleCompositionStart();
    };

    constructor(readonly view: EditorView) {
      view.dom.addEventListener("compositionstart", this.handleCompositionStart);
      view.dom.addEventListener("compositionend", this.handleCompositionEnd);
      view.dom.addEventListener("beforeinput", this.handleBeforeInput);
      this.rebuild();
    }

    update(update: ViewUpdate): void {
      if (!this.isComposing && (update.docChanged || update.viewportChanged || update.selectionSet)) {
        this.rebuild();
      }
    }

    destroy(): void {
      this.view.dom.removeEventListener("compositionstart", this.handleCompositionStart);
      this.view.dom.removeEventListener("compositionend", this.handleCompositionEnd);
      this.view.dom.removeEventListener("beforeinput", this.handleBeforeInput);
      if (this.resumeTimer !== undefined) window.clearTimeout(this.resumeTimer);
    }

    private rebuild(): void {
      const state = this.view.state;
      const tree = syntaxTree(state);
      const hiddenRanges: MarkerRange[] = [];
      const visibleRanges: Range<Decoration>[] = [];
      const lineDecorations: Range<Decoration>[] = [];
      const { from, to } = this.view.viewport;
      const syntaxNodes: Array<{ from: number; to: number; name: string }> = [];
      const activeNodeStarts = new Set<number>();
      const activeLines = new Set<number>();

      tree.iterate({
        from,
        to,
        enter: (node) => {
          if (
            /^ATXHeading[1-6]$/.test(node.name) ||
            node.name === "StrongEmphasis" ||
            node.name === "Emphasis" ||
            node.name === "InlineCode" ||
            node.name === "Link" ||
            node.name === "Strikethrough"
          ) {
            syntaxNodes.push({ from: node.from, to: node.to, name: node.name });
          }
        },
      });

      for (const selection of state.selection.ranges) {
        if (selection.empty) {
          const containing = syntaxNodes.filter(
            (node) => selection.head >= node.from && selection.head <= node.to,
          );
          if (containing.length > 0) {
            containing.forEach((node) => activeNodeStarts.add(node.from));
          } else {
            activeLines.add(state.doc.lineAt(selection.head).number);
          }
        } else {
          const firstLine = state.doc.lineAt(selection.from).number;
          const lastLine = state.doc.lineAt(selection.to).number;
          for (let line = firstLine; line <= lastLine; line += 1) activeLines.add(line);
        }
      }

      tree.iterate({
        from,
        to,
        enter: (node) => {
          const nodeText = state.sliceDoc(node.from, node.to);
          const firstNodeLine = state.doc.lineAt(node.from).number;
          const lastNodeLine = state.doc.lineAt(node.to).number;
          let active = activeNodeStarts.has(node.from);
          for (let line = firstNodeLine; !active && line <= lastNodeLine; line += 1) {
            active = activeLines.has(line);
          }

          if (/^ATXHeading[1-6]$/.test(node.name)) {
            const level = Number(node.name.slice(-1));
            lineDecorations.push(
              Decoration.line({ attributes: { class: `cm-heading cm-h${level}` } }).range(node.from),
            );
            const prefix = /^(#{1,6})\s/.exec(nodeText);
            if (prefix) {
              marker(this.view, node.from, node.from + prefix[0].length, active, hiddenRanges, visibleRanges);
            }
            return;
          }

          if (node.name === "StrongEmphasis") {
            if (nodeText.startsWith("**") || nodeText.startsWith("__")) {
              marker(this.view, node.from, node.from + 2, active, hiddenRanges, visibleRanges);
              marker(this.view, node.to - 2, node.to, active, hiddenRanges, visibleRanges);
            }
            visibleRanges.push(
              Decoration.mark({ class: "cm-strong" }).range(node.from + 2, node.to - 2),
            );
            return;
          }

          if (node.name === "Emphasis") {
            if (nodeText.length >= 2) {
              marker(this.view, node.from, node.from + 1, active, hiddenRanges, visibleRanges);
              marker(this.view, node.to - 1, node.to, active, hiddenRanges, visibleRanges);
            }
            visibleRanges.push(
              Decoration.mark({ class: "cm-emphasis" }).range(node.from + 1, node.to - 1),
            );
            return;
          }

          if (node.name === "InlineCode") {
            const ticks = /^(`+)/.exec(nodeText)?.[0] ?? "";
            if (ticks.length > 0 && nodeText.endsWith(ticks)) {
              marker(this.view, node.from, node.from + ticks.length, active, hiddenRanges, visibleRanges);
              marker(this.view, node.to - ticks.length, node.to, active, hiddenRanges, visibleRanges);
            }
            visibleRanges.push(
              Decoration.mark({ class: "cm-inline-code" }).range(node.from + ticks.length, node.to - ticks.length),
            );
            return;
          }

          if (node.name === "Link") {
            const close = nodeText.lastIndexOf("](");
            if (nodeText.startsWith("[") && close > 0 && nodeText.endsWith(")")) {
              marker(this.view, node.from, node.from + 1, active, hiddenRanges, visibleRanges);
              marker(this.view, node.from + close, node.to, active, hiddenRanges, visibleRanges);
              visibleRanges.push(
                Decoration.mark({ class: "cm-markdown-link" }).range(node.from + 1, node.from + close),
              );
            }
            return;
          }

          if (node.name === "Strikethrough" && nodeText.startsWith("~~") && nodeText.endsWith("~~")) {
            marker(this.view, node.from, node.from + 2, active, hiddenRanges, visibleRanges);
            marker(this.view, node.to - 2, node.to, active, hiddenRanges, visibleRanges);
            visibleRanges.push(
              Decoration.mark({ class: "cm-strikethrough" }).range(node.from + 2, node.to - 2),
            );
          }
        },
      });

      const ghostDecorations = hiddenRanges.map(({ from: start, to: end, text }) =>
        Decoration.replace({ widget: new HiddenMarkerWidget(text) }).range(start, end),
      );

      this.decorations = Decoration.set(
        [...lineDecorations, ...visibleRanges, ...ghostDecorations],
        true,
      );

      const atomic = new RangeSetBuilder<Decoration>();
      hiddenRanges
        .sort((a, b) => a.from - b.from || a.to - b.to)
        .forEach(({ from: start, to: end, text }) => {
          atomic.add(
            start,
            end,
            Decoration.replace({ widget: new HiddenMarkerWidget(text) }),
          );
        });
      this.hiddenMarkers = atomic.finish();
    }
  },
  {
    decorations: (plugin) => plugin.decorations,
    provide: (plugin) =>
      EditorView.atomicRanges.of((view) => view.plugin(plugin)?.hiddenMarkers ?? Decoration.none),
  },
);
