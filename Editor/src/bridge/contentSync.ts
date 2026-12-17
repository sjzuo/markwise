import type { EditorView, ViewUpdate } from "@codemirror/view";
import { sendNativeEvent } from "./native";
import { contentChangeIntegrity } from "./integrity";

type ChangePatch = { from: number; to: number; insert: string };

export type EditorDocumentLoad = {
  documentId: string;
  text: string;
  encoding: "utf-8";
  version: number;
  folds: Array<{ stableID: string; level: number; folded: boolean }>;
  readOnly: boolean;
  restoreCursor?: { line: number; ch: number } | null;
};

export function applyDocumentLoad(view: EditorView, payload: Record<string, unknown>): string {
  const documentId = payload.documentId;
  const text = payload.text;
  const version = payload.version;
  const readOnly = payload.readOnly;
  if (
    typeof documentId !== "string" || documentId.length === 0 ||
    typeof text !== "string" ||
    !Number.isSafeInteger(version) || (version as number) < 0 ||
    typeof readOnly !== "boolean"
  ) throw new Error("BAD_REQUEST");

  view.dispatch({
    changes: { from: 0, to: view.state.doc.length, insert: text },
  });
  return documentId;
}

export function createContentChangeHandler(
  getDocument: () => { documentId: string | null; baseVersion: number },
  setBaseVersion: (version: number) => void,
) {
  let timer: ReturnType<typeof setTimeout> | undefined;
  let pending = Promise.resolve();

  const sendCommit = async (documentId: string, baseVersion: number, text: string) => {
    const reply = await sendNativeEvent("content.commit", { documentId, baseVersion, text });
    if (typeof reply.contentRevision === "number") setBaseVersion(reply.contentRevision);
  };

  const sendChanges = (update: ViewUpdate) => {
    const { documentId, baseVersion } = getDocument();
    if (!documentId || !update.docChanged) return;

    const patches: ChangePatch[] = [];
    update.changes.iterChanges((from, to, _fromB, _toB, inserted) => {
      patches.push({ from, to, insert: inserted.toString() });
    });
    const text = update.state.doc.toString();
    const integrity = contentChangeIntegrity(text);

    pending = pending.then(async () => {
      try {
        const reply = await sendNativeEvent("content.change", {
          documentId,
          baseVersion,
          patches,
          ...integrity,
        });
        if (typeof reply.contentRevision === "number") setBaseVersion(reply.contentRevision);
      } catch {
        await sendCommit(documentId, baseVersion, text);
      }
    });
  };

  return (update: ViewUpdate) => {
    if (!update.docChanged) return;
    if (timer) clearTimeout(timer);
    timer = setTimeout(() => {
      timer = undefined;
      sendChanges(update);
    }, 300);
  };
}
