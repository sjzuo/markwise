import { syntaxTree } from "@codemirror/language";
import { EditorState, type Range } from "@codemirror/state";
import { Decoration, EditorView, ViewPlugin, type ViewUpdate, WidgetType } from "@codemirror/view";

class TaskCheckboxWidget extends WidgetType {
  constructor(
    readonly checked: boolean,
    readonly from: number,
    readonly to: number,
  ) {
    super();
  }

  eq(other: TaskCheckboxWidget): boolean {
    return this.checked === other.checked && this.from === other.from && this.to === other.to;
  }

  toDOM(view: EditorView): HTMLElement {
    const input = document.createElement("input");
    input.type = "checkbox";
    input.className = "cm-task-checkbox";
    input.checked = this.checked;
    input.setAttribute("aria-label", this.checked ? "标记任务为未完成" : "标记任务为已完成");
    input.addEventListener("mousedown", (event) => event.preventDefault());
    input.addEventListener("change", () => {
      const replacement = this.checked ? "[ ]" : "[x]";
      view.dispatch({
        changes: { from: this.from, to: this.to, insert: replacement },
        userEvent: "input",
      });
    });
    return input;
  }

  ignoreEvent(): boolean {
    return true;
  }
}

function taskDecorations(state: EditorState) {
  const ranges: Range<Decoration>[] = [];
  const tree = syntaxTree(state);

  tree.iterate({
    enter(node) {
      if (node.name !== "Task") return;
      const line = state.doc.lineAt(node.from);
      const lineText = line.text;
      const match = /\[[ xX]\]/.exec(lineText);
      if (!match) return;
      const from = line.from + match.index;
      const to = from + match[0].length;
      if (match[0].toLowerCase() === "[x]") {
        ranges.push(Decoration.line({ attributes: { class: "cm-task-complete" } }).range(line.from));
      }
      ranges.push(
        Decoration.replace({
          widget: new TaskCheckboxWidget(match[0].toLowerCase() === "[x]", from, to),
        }).range(from, to),
      );
    },
  });

  return Decoration.set(ranges, true);
}

export const taskList = ViewPlugin.fromClass(
  class {
    decorations = Decoration.none;

    constructor(readonly view: EditorView) {
      this.decorations = taskDecorations(view.state);
    }

    update(update: ViewUpdate): void {
      if (update.docChanged || update.viewportChanged) {
        this.decorations = taskDecorations(update.state);
      }
    }
  },
  { decorations: (plugin) => plugin.decorations },
);
