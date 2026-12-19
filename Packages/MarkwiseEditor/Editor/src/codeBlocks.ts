import { syntaxTree } from "@codemirror/language";
import { EditorState, StateField, type Range } from "@codemirror/state";
import { Decoration, EditorView, WidgetType } from "@codemirror/view";
import { requestNative } from "./bridge/native";

class CodeBlockHeaderWidget extends WidgetType {
  constructor(readonly language: string, readonly code: string) {
    super();
  }

  eq(other: CodeBlockHeaderWidget): boolean {
    return this.language === other.language && this.code === other.code;
  }

  toDOM(): HTMLElement {
    const header = document.createElement("div");
    header.className = "cm-code-block-header";
    const label = document.createElement("span");
    label.className = "cm-code-block-language";
    label.textContent = this.language || "text";
    const copy = document.createElement("button");
    copy.type = "button";
    copy.className = "cm-code-block-copy";
    copy.textContent = "复制";
    copy.setAttribute("aria-label", "复制代码");
    copy.addEventListener("mousedown", event => event.preventDefault());
    copy.addEventListener("click", async event => {
      event.preventDefault(); event.stopPropagation(); copy.disabled = true;
      try {
        await requestNative("codeblock.copy", { text: this.code, language: this.language });
        copy.textContent = "已复制"; copy.dataset.state = "success";
      } catch {
        copy.textContent = "复制失败"; copy.dataset.state = "error";
      } finally {
        window.setTimeout(() => { copy.textContent = "复制"; copy.dataset.state = ""; copy.disabled = false; }, 1400);
      }
    });
    header.append(label, copy);
    return header;
  }

  ignoreEvent(): boolean {
    return true;
  }
}

function extractCode(fencedText: string): string {
  const lines = fencedText.split("\n");
  if (lines.length) lines.shift();
  if (lines.length && /^ {0,3}(?:\x60{3,}|~{3,})\s*$/.test(lines[lines.length - 1])) lines.pop();
  return lines.join("\n");
}

function buildCodeBlockDecorations(state: EditorState): Range<Decoration>[] {
  const decorations: Range<Decoration>[] = [];
  const tree = syntaxTree(state);

  tree.iterate({
    enter(node) {
      if (node.name !== "FencedCode") return;

      const text = state.sliceDoc(node.from, node.to);
      const opening = /^( {0,3})(`{3,}|~{3,})([^\n]*)/.exec(text);
      if (!opening) return;

      const firstLine = state.doc.lineAt(node.from);
      const lastLine = state.doc.lineAt(node.to);
      const active = state.selection.ranges.some((range) =>
        range.empty
          ? range.head >= node.from && range.head <= node.to
          : range.from <= node.to && range.to >= node.from,
      );

      if (active) {
        for (let number = firstLine.number; number <= lastLine.number; number += 1) {
          const line = state.doc.line(number);
          decorations.push(
            Decoration.line({ attributes: { class: "cm-code-block-editing" } }).range(line.from),
          );
        }
        return;
      }

      const openingEnd = node.from + opening[0].length;
      const info = opening[3].trim().split(/\s+/, 1)[0] ?? "";

      decorations.push(
        Decoration.widget({
          widget: new CodeBlockHeaderWidget(info, extractCode(text)),
          side: -1,
          block: true,
        }).range(firstLine.from),
      );

      // Keep the fence line in the document; hide only its Markdown delimiter.
      const delimiterFrom = node.from + opening[1].length;
      decorations.push(
        Decoration.replace({
          widget: new InvisibleFenceWidget(state.sliceDoc(delimiterFrom, openingEnd)),
        }).range(delimiterFrom, openingEnd),
      );

      for (let number = firstLine.number; number <= lastLine.number; number += 1) {
        const line = state.doc.line(number);
        decorations.push(
          Decoration.line({ attributes: { class: "cm-code-block-line" } }).range(line.from),
        );
      }

      const closingMatch = /\n( {0,3})(`{3,}|~{3,})\s*$/.exec(text);
      if (closingMatch) {
        const closingStart = node.from + closingMatch.index + 1 + closingMatch[1].length;
        const closingEnd = closingStart + closingMatch[2].length;
        decorations.push(
          Decoration.replace({
            widget: new InvisibleFenceWidget(state.sliceDoc(closingStart, closingEnd)),
          }).range(closingStart, closingEnd),
        );
      }
    },
  });

  return decorations;
}

class InvisibleFenceWidget extends WidgetType {
  constructor(readonly text: string) {
    super();
  }

  eq(other: InvisibleFenceWidget): boolean {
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

// Block-level decorations must be provided by a StateField in CodeMirror 6.
// A ViewPlugin may provide inline decorations, but providing a block widget
// from it throws during document rendering and aborts the native doc.load call.
export const codeBlocks = StateField.define<ReturnType<typeof Decoration.set>>({
  create: state => Decoration.set(buildCodeBlockDecorations(state), true),
  update: (decorations, transaction) => {
    if (!transaction.docChanged && transaction.selection === undefined) return decorations;
    return Decoration.set(buildCodeBlockDecorations(transaction.state), true);
  },
  provide: field => EditorView.decorations.from(field),
});
