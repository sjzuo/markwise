import { Compartment, EditorState, type Extension } from "@codemirror/state";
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

// Never expose editable placeholder content as if it were a real document.
// The native host must complete doc.load before the editor becomes writable.
const initialDocument = "# 正在连接文档…";

const readOnlyCompartment = new Compartment();
let activeDocumentId: string | null = null;
let isDocumentLoaded = false;
let baseVersion = 0;
const contentSync = createContentChangeHandler(
  () => ({ documentId: activeDocumentId, baseVersion }),
  version => { baseVersion = version; },
  error => showSaveFailure(error),
);

const extensions: Extension[] = [
    history(),
    readOnlyCompartment.of(EditorState.readOnly.of(true)),
    markdown({ extensions: GFM }),
    livePreview,
    taskList,
    codeBlocks,
    headingGutterExtension,
    EditorView.updateListener.of(update => {
      // Never persist the transient connection placeholder, even if a future
      // history regression accidentally makes it reachable after document load.
      if (update.state.doc.toString() !== initialDocument) contentSync.onUpdate(update);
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
        fontFamily: "var(--font-ui)",
        fontSize: "16px",
        lineHeight: "28px"
      },
      ".cm-content": {
        maxWidth: "760px",
        margin: "0 auto",
        padding: "8px 28px 96px"
      },
      ".cm-gutters": { backgroundColor: "transparent", border: "none" },
      ".cm-focused": { outline: "none" }
    })
  ];

const createEditorState = (doc: string) => EditorState.create({ doc, extensions });
const state = createEditorState(initialDocument);

// Persistence failures must never be silently swallowed. Keep the unsaved
// document in the editor and show a persistent, actionable warning.
let saveFailureBanner: HTMLElement | undefined;
function showSaveFailure(error: unknown) {
  if (!saveFailureBanner) {
    saveFailureBanner = document.createElement("div");
    saveFailureBanner.setAttribute("role", "alert");
    Object.assign(saveFailureBanner.style, {
      position: "fixed",
      zIndex: "10000",
      left: "50%",
      bottom: "20px",
      transform: "translateX(-50%)",
      maxWidth: "min(680px, calc(100vw - 32px))",
      padding: "12px 16px",
      borderRadius: "10px",
      background: "#8B2C22",
      color: "#FFFFFF",
      boxShadow: "0 4px 18px rgba(0,0,0,.2)",
      font: "13px -apple-system, BlinkMacSystemFont, sans-serif",
    });
    document.body.appendChild(saveFailureBanner);
  }
  const message = error instanceof Error ? error.message : String(error);
  saveFailureBanner.textContent = `保存失败，当前编辑内容仍保留在画布中。请勿关闭文稿；可继续编辑并稍后重试。错误：${message}`;
}
function clearSaveFailure() {
  saveFailureBanner?.remove();
  saveFailureBanner = undefined;
}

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
    const loaded = applyDocumentLoad(() => {}, payload);
    // Recreate the complete EditorState for each document. CodeMirror's history()
    // extension reuses a module-level StateField, so reconfiguring a compartment
    // with history() does not clear its previous value. setState creates a fresh
    // history field and makes the loading placeholder unreachable by undo.
    view.setState(createEditorState(loaded.text));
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
    isDocumentLoaded = true;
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

const commitCurrentDocument = () => {
  const text = view.state.doc.toString();
  if (text === initialDocument) return Promise.resolve();
  return contentSync.commit(text).then(() => {
    clearSaveFailure();
  }).catch(error => {
    showSaveFailure(error);
  });
};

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
  const announceReady = () => {
    void sendNativeEvent("editor.ready", {
      protocolVersion: 1,
      engineVersion: "codemirror-6",
      capabilities: ["livePreview", "fold", "codeHighlight", "taskList"],
      docId: bootDocumentID,
    }).catch(() => undefined);
  };

  // Native doc.load can fail transiently. Retry the ready handshake until the
  // real document has been applied; never unlock the placeholder in the meantime.
  announceReady();
  const readyRetryTimer = window.setInterval(() => {
    if (isDocumentLoaded) {
      window.clearInterval(readyRetryTimer);
      return;
    }
    announceReady();
  }, 1000);

  // Stop polling after a deterministic native load failure. The native host
  // presents the actionable error and prevents repeated oversized payloads.
  window.addEventListener("markwise-editor-load-failed", () => {
    window.clearInterval(readyRetryTimer);
  }, { once: true });

  window.addEventListener("beforeunload", () => {
    window.clearInterval(readyRetryTimer);
  }, { once: true });
}

window.addEventListener("beforeunload", () => {
  if (metricsTimer) clearTimeout(metricsTimer);
  flushFoldPersistence();
  unregisterNativeHandlers();
  view.dom.removeEventListener("blur", commitCurrentDocument, true);
  view.destroy();
});
