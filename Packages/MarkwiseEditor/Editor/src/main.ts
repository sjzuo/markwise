import { Compartment, EditorState } from "@codemirror/state";
import { EditorView, keymap } from "@codemirror/view";
import { defaultKeymap, history, historyKeymap } from "@codemirror/commands";
import { markdown } from "@codemirror/lang-markdown";
import { GFM } from "@lezer/markdown";
import "./style.css";
import { livePreview } from "./livePreview";
import { taskList } from "./taskList";
import { codeBlocks } from "./codeBlocks";
import { getPersistedFoldState, headingGutterExtension, restoreFoldState } from "./headingGutter";
import { installNativeBridge } from "./bridge/router";
import { registerEditorBridgeHandlers } from "./bridge/editorHandlers";
import { applyDocumentLoad, createContentChangeHandler, resolveDocumentCursorOffset } from "./bridge/contentSync";
import { sendNativeEvent } from "./bridge/native";
import { calculateEditorMetrics } from "./bridge/metrics";

declare global {
  interface Window {
    __MARKWISE_BOOT__?: { docId: string };
  }
}

installNativeBridge();

const initialDocument = [
  "# 欢迎使用 Markwise",
  "",
  "这是一个单画布 Markdown 编辑器技术验证版本。",
  "",
  "直接在排版画布中编辑文档。当前阶段先验证原生宿主、WebView 与 CodeMirror 之间的基础运行链路。",
  "",
  "## 开始写作",
  "",
  "- 输入 Markdown 内容",
  "- 使用标准编辑快捷键",
  "- 验证中文输入法与光标行为"
].join("\n");

const readOnlyCompartment = new Compartment();
let activeDocumentId: string | null = null;
let baseVersion = 0;
const contentSync = createContentChangeHandler(
  () => ({ documentId: activeDocumentId, baseVersion }),
  version => { baseVersion = version; },
);

const state = EditorState.create({
  doc: initialDocument,
  extensions: [
    history(),
    readOnlyCompartment.of(EditorState.readOnly.of(false)),
    markdown({ extensions: GFM }),
    livePreview,
    taskList,
    codeBlocks,
    headingGutterExtension,
    EditorView.updateListener.of(update => {
      contentSync.onUpdate(update);
      if ((update.docChanged || update.selectionSet) && activeDocumentId) scheduleMetrics();
      if (activeDocumentId && (update.docChanged ||
        JSON.stringify(getPersistedFoldState(update.startState)) !==
        JSON.stringify(getPersistedFoldState(update.state)))) {
        scheduleFoldPersistence();
      }
    }),
    keymap.of([...defaultKeymap, ...historyKeymap]),
    EditorView.lineWrapping,
    EditorView.theme({
      "&": { height: "100%", backgroundColor: "transparent" },
      ".cm-scroller": {
        overflow: "auto",
        fontFamily: '-apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif',
        fontSize: "16px",
        lineHeight: "1.75"
      },
      ".cm-content": {
        maxWidth: "760px",
        margin: "0 auto",
        padding: "48px 28px 96px"
      },
      ".cm-gutters": { backgroundColor: "transparent", border: "none" },
      ".cm-focused": { outline: "none" }
    })
  ]
});

let metricsTimer: ReturnType<typeof setTimeout> | undefined;
let foldsTimer: ReturnType<typeof setTimeout> | undefined;
let lastFoldPayload = "";
function flushFoldPersistence() {
  if (foldsTimer) clearTimeout(foldsTimer);
  foldsTimer = undefined;
  const docId = activeDocumentId;
  if (!docId) return;
  const folds = getPersistedFoldState(view.state);
  const payloadKey = JSON.stringify({ docId, folds });
  if (payloadKey === lastFoldPayload) return;
  lastFoldPayload = payloadKey;
  void sendNativeEvent("fold.change", { docId, folds }).catch(() => {
    if (lastFoldPayload === payloadKey) lastFoldPayload = "";
  });
}

function scheduleFoldPersistence() {
  if (foldsTimer) clearTimeout(foldsTimer);
  foldsTimer = setTimeout(flushFoldPersistence, 300);
}

function scheduleMetrics() {
  if (metricsTimer) clearTimeout(metricsTimer);
  metricsTimer = setTimeout(() => {
    metricsTimer = undefined;
    if (!activeDocumentId) return;
    const cursorLine = view.state.doc.lineAt(view.state.selection.main.head).number;
    void sendNativeEvent(
      "metrics.change",
      calculateEditorMetrics(view.state.doc.toString(), cursorLine),
    ).catch(() => undefined);
  }, 800);
}

const view = new EditorView({
  state,
  parent: document.querySelector<HTMLElement>("#editor-root")!
});

const unregisterNativeHandlers = registerEditorBridgeHandlers({
  focus: () => view.focus(),
  setReadOnly: (readOnly) => {
    view.dispatch({
      effects: readOnlyCompartment.reconfigure(EditorState.readOnly.of(readOnly)),
    });
  },
  loadDocument: payload => {
    const loaded = applyDocumentLoad(
      text => view.dispatch({ changes: { from: 0, to: view.state.doc.length, insert: text } }),
      payload,
    );
    view.dispatch({
      effects: [
        readOnlyCompartment.reconfigure(EditorState.readOnly.of(payload.readOnly as boolean)),
        restoreFoldState(loaded.folds),
      ],
      ...(loaded.restoreCursor
        ? { selection: { anchor: resolveDocumentCursorOffset(loaded.text, loaded.restoreCursor) } }
        : {}),
    });
    activeDocumentId = loaded.documentId;
    lastFoldPayload = "";
    baseVersion = loaded.version;
    contentSync.setBaseText(loaded.text);
    scheduleMetrics();
    return loaded.documentId;
  },
  setDocumentVersion: (documentId, version) => {
    if (activeDocumentId !== documentId) throw new Error("BAD_REQUEST");
    baseVersion = version;
  },
});

const commitCurrentDocument = () => contentSync.commit(view.state.doc.toString()).catch(() => undefined);

window.addEventListener("blur", commitCurrentDocument);
view.dom.addEventListener("blur", commitCurrentDocument, true);
window.addEventListener("pagehide", () => {
  commitCurrentDocument();
  flushFoldPersistence();
});
document.addEventListener("visibilitychange", () => {
  if (document.visibilityState === "hidden") {
    commitCurrentDocument();
    flushFoldPersistence();
  }
});
window.addEventListener("keydown", event => {
  if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "s") {
    event.preventDefault();
    commitCurrentDocument();
  }
});

const bootDocumentID = window.__MARKWISE_BOOT__?.docId;
if (bootDocumentID) {
  void sendNativeEvent("editor.ready", {
    protocolVersion: 1,
    engineVersion: "codemirror-6",
    capabilities: ["livePreview", "fold", "codeHighlight", "taskList"],
    docId: bootDocumentID,
  }).catch(() => undefined);
}

window.addEventListener("beforeunload", () => {
  if (metricsTimer) clearTimeout(metricsTimer);
  flushFoldPersistence();
  unregisterNativeHandlers();
  view.dom.removeEventListener("blur", commitCurrentDocument, true);
  view.destroy();
});
