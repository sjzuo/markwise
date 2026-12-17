import { nativeBridgeRouter, onNativeMessage } from "./router.ts";

export type EditorBridgeTarget = {
  focus: () => void;
  setReadOnly: (readOnly: boolean) => void;
};

export function registerEditorBridgeHandlers(
  target: EditorBridgeTarget,
): () => void {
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
    removeFocus();
    removeReadOnly();
  };
}

export { nativeBridgeRouter };
