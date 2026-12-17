import type { ChangeSet } from "@codemirror/state";
import type { ViewUpdate } from "@codemirror/view";
import { sendNativeEvent } from "./native.ts";
import { contentChangeIntegrity } from "./integrity.ts";
import { serializedPayloadSize } from "./protocol.ts";

type ChangePatch = { from: number; to: number; insert: string };

export function applyDocumentLoad(
  dispatch: (text: string) => void,
  payload: Record<string, unknown>,
): { documentId: string; version: number; text: string } {
  const documentId = payload.documentId;
  const text = payload.text;
  const version = payload.version;
  if (
    typeof documentId !== "string" || documentId.length === 0 ||
    typeof text !== "string" ||
    !Number.isSafeInteger(version) || (version as number) < 0 ||
    typeof payload.readOnly !== "boolean"
  ) throw new Error("BAD_REQUEST");

  dispatch(text);
  return { documentId, version: version as number, text };
}

export type ContentChangeSync = {
  onUpdate: (update: ViewUpdate) => void;
  commit: (text: string) => Promise<void>;
  setBaseText: (text: string) => void;
};

/** Coalesces CodeMirror transactions without dropping intermediate edits. */
export function createContentChangeHandler(
  getDocument: () => { documentId: string | null; baseVersion: number },
  setBaseVersion: (version: number) => void,
): ContentChangeSync {
  let timer: ReturnType<typeof setTimeout> | undefined;
  let accumulatedChanges: ChangeSet | undefined;
  let latestText = "";
  let lastCommittedText: string | undefined;
  let commitQueue = Promise.resolve();
  let pending = Promise.resolve();

  // Serialize commits and read the base revision only when each commit reaches
  // the head of the queue. This prevents concurrent blur/save events from
  // submitting the same stale baseVersion.
  const sendCommit = (documentId: string, text: string): Promise<void> => {
    const operation = commitQueue.catch(() => undefined).then(async () => {
      const current = getDocument();
      if (current.documentId !== documentId || text === lastCommittedText) return;

      const reply = await sendNativeEvent("content.commit", {
        docId: documentId,
        baseVersion: current.baseVersion,
        text,
      });

      // Do not let a response for a document that is no longer active mutate
      // the newly active document's revision state.
      if (getDocument().documentId !== documentId) return;
      if (typeof reply.contentRevision === "number") {
        setBaseVersion(reply.contentRevision);
      }
      lastCommittedText = text;
    });
    commitQueue = operation;
    return operation;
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

    pending = pending.catch(() => undefined).then(async () => {
      const { documentId, baseVersion } = getDocument();
      if (!documentId) return;
      try {
        const changePayload = {
          docId: documentId,
          baseVersion,
          patches,
          ...contentChangeIntegrity(text),
        };
        const payload = serializedPayloadSize(changePayload) > 200 * 1024
          ? { docId: documentId, baseVersion, needsFullText: true }
          : changePayload;
        const reply = await sendNativeEvent("content.change", payload);
        if (typeof reply.contentRevision === "number") setBaseVersion(reply.contentRevision);
      } catch {
        await sendCommit(documentId, text);
      }
    });
  };

  return {
    onUpdate: update => {
      if (!update.docChanged || !getDocument().documentId) return;
      accumulatedChanges = accumulatedChanges
        ? accumulatedChanges.compose(update.changes)
        : update.changes;
      latestText = update.state.doc.toString();
      if (timer) clearTimeout(timer);
      timer = setTimeout(flush, 300);
    },
    commit: async text => {
      if (timer) flush();
      await pending.catch(() => undefined);
      const { documentId } = getDocument();
      if (documentId) await sendCommit(documentId, text);
    },
    setBaseText: text => {
      if (timer) clearTimeout(timer);
      timer = undefined;
      accumulatedChanges = undefined;
      latestText = text;
      lastCommittedText = text;
    },
  };
}
