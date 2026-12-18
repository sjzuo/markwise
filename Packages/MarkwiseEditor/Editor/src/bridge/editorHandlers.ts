import { nativeBridgeRouter, onNativeMessage } from "./router.ts";

export type EditorBridgeTarget = {
  focus: () => void;
  setReadOnly: (readOnly: boolean) => void;
  loadDocument: (payload: Record<string, unknown>) => string;
  setDocumentVersion: (documentId: string, version: number) => void;
};

export function registerEditorBridgeHandlers(
  target: EditorBridgeTarget,
): () => void {
  const removeLoad = onNativeMessage("doc.load", (payload) => {
    const version = payload.version;
    if (typeof version !== "number" || !Number.isSafeInteger(version) || version < 0) {
      throw new Error("BAD_REQUEST");
    }
    const documentId = target.loadDocument(payload);
    target.setDocumentVersion(documentId, version);
    return { ok: true };
  });

  const removeFocus = onNativeMessage("editor.focus", (payload) => {
    if (Object.keys(payload).length !== 0) {
      throw new Error("BAD_REQUEST");
    }
    target.focus();
  });

  const removeReadOnly = onNativeMessage("editor.setReadOnly", (payload) => {
    if (
      Object.keys(payload).length !== 1 ||
      typeof payload.readOnly !== "boolean"
    ) {
      throw new Error("BAD_REQUEST");
    }
    target.setReadOnly(payload.readOnly);
  });

  return () => {
    removeLoad();
    removeFocus();
    removeReadOnly();
  };
}

export { nativeBridgeRouter };
