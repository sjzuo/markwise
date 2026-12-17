import type { ChangeSet } from "@codemirror/state";
import type { EditorView, ViewUpdate } from "@codemirror/view";
import { sendNativeEvent } from "./native";
import { contentChangeIntegrity } from "./integrity";

type ChangePatch = { from: number; to: number; insert: string };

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

/** Coalesces CodeMirror transactions without dropping intermediate edits. */
export function createContentChangeHandler(
  getDocument: () => { documentId: string | null; baseVersion: number },
  setBaseVersion: (version: number) => void,
) {
  let timer: ReturnType<typeof setTimeout> | undefined;
  let accumulatedChanges: ChangeSet | undefined;
  let latestText = "";
  let pending = Promise.resolve();

  const sendCommit = async (documentId: string, baseVersion: number, text: string) => {
    const reply = await sendNativeEvent("content.commit", { docId: documentId, baseVersion, text });
    if (typeof reply.contentRevision === "number") setBaseVersion(reply.contentRevision);
  };

  const flush = () => {
    timer = undefined;
    const changes = accumulatedChanges;
    const text = latestText;
    accumulatedChanges = undefined;
    if (!changes) return;

    const patches: ChangePatch[] = [];
    changes.iterChanges((from, to, _fromB, _toB, inserted) => {
      patches.push({ from, to, insert: inserted.toString() });
    });

    pending = pending.then(async () => {
      const { documentId, baseVersion } = getDocument();
      if (!documentId) return;
      try {
        const reply = await sendNativeEvent("content.change", {
          docId: documentId,
          baseVersion,
          patches,
          ...contentChangeIntegrity(text),
        });
        if (typeof reply.contentRevision === "number") setBaseVersion(reply.contentRevision);
      } catch {
        await sendCommit(documentId, baseVersion, text);
      }
    });
  };

  return (update: ViewUpdate) => {
    if (!update.docChanged) return;
    accumulatedChanges = accumulatedChanges
      ? accumulatedChanges.compose(update.changes)
      : update.changes;
    latestText = update.state.doc.toString();
    if (timer) clearTimeout(timer);
    timer = setTimeout(flush, 300);
  };
}
