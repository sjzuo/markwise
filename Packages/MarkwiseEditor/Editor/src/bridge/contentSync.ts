import type { ChangeSet } from "@codemirror/state";
import type { ViewUpdate } from "@codemirror/view";
import { sendNativeEvent } from "./native.ts";
import { contentChangeIntegrity } from "./integrity.ts";
import { serializedPayloadSize } from "./protocol.ts";

type ChangePatch = { from: number; to: number; insert: string };

export type DocumentFoldRange = {
  stableID: string;
  level: number;
  folded: boolean;
};

export type DocumentCursorPosition = {
  line: number;
  ch: number;
};

export function applyDocumentLoad(
  dispatch: (text: string) => void,
  payload: Record<string, unknown>,
): {
  documentId: string;
  version: number;
  text: string;
  folds: DocumentFoldRange[];
  restoreCursor?: DocumentCursorPosition;
} {
  const documentId = payload.documentId;
  const text = payload.text;
  const version = payload.version;
  const folds = payload.folds;
  const restoreCursor = payload.restoreCursor;

  const validFolds = Array.isArray(folds) && folds.every(item => {
    if (!item || typeof item !== "object" || Array.isArray(item)) return false;
    const fold = item as Record<string, unknown>;
    return typeof fold.stableID === "string" && fold.stableID.length > 0 &&
      Number.isInteger(fold.level) && (fold.level as number) >= 1 &&
      (fold.level as number) <= 6 && typeof fold.folded === "boolean";
  });
  const validCursor = restoreCursor === undefined || (
    restoreCursor !== null &&
    typeof restoreCursor === "object" &&
    !Array.isArray(restoreCursor) &&
    Number.isInteger((restoreCursor as Record<string, unknown>).line) &&
    ((restoreCursor as Record<string, unknown>).line as number) >= 1 &&
    Number.isInteger((restoreCursor as Record<string, unknown>).ch) &&
    ((restoreCursor as Record<string, unknown>).ch as number) >= 0
  );

  if (
    typeof documentId !== "string" || documentId.length === 0 ||
    typeof text !== "string" ||
    payload.encoding !== "utf-8" ||
    !Number.isSafeInteger(version) || (version as number) < 0 ||
    typeof payload.readOnly !== "boolean" ||
    !validFolds || !validCursor
  ) throw new Error("BAD_REQUEST");

  dispatch(text);
  return {
    documentId,
    version: version as number,
    text,
    folds: folds as DocumentFoldRange[],
    ...(restoreCursor === undefined
      ? {}
      : { restoreCursor: restoreCursor as DocumentCursorPosition }),
  };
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
  onSaveError: (error: unknown) => void = () => undefined,
): ContentChangeSync {
  let timer: ReturnType<typeof setTimeout> | undefined;
  let accumulatedChanges: ChangeSet | undefined;
  let accumulatedDocumentId: string | undefined;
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
    const documentId = accumulatedDocumentId;
    accumulatedChanges = undefined;
    accumulatedDocumentId = undefined;
    if (!changes || !documentId) return;

    const patches: ChangePatch[] = [];
    changes.iterChanges((from, to, _fromB, _toB, inserted) => {
      patches.push({ from, to, insert: inserted.toString() });
    });

    pending = pending.catch(() => undefined).then(async () => {
      // Keep each ChangeSet bound to the document that produced it. A queued
      // flush must never be reassigned to whichever document is active later.
      const current = getDocument();
      if (current.documentId !== documentId) return;
      const baseVersion = current.baseVersion;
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
        // A document switch may happen while the native acknowledgement is
        // in flight. Never apply its revision to the newly active document.
        if (getDocument().documentId !== documentId) return;
        if (typeof reply.contentRevision === "number") setBaseVersion(reply.contentRevision);
      } catch {
        try {
          await sendCommit(documentId, text);
        } catch (error) {
          onSaveError(error);
        }
      }
    });
  };

  return {
    onUpdate: update => {
      if (!update.docChanged || !getDocument().documentId) return;
      const currentDocumentId = getDocument().documentId;
      if (!currentDocumentId) return;
      if (accumulatedDocumentId && accumulatedDocumentId !== currentDocumentId) {
        // A document switch without an intervening doc.load reset is not a
        // valid basis for composing ChangeSets from different documents.
        accumulatedChanges = undefined;
      }
      accumulatedDocumentId = currentDocumentId;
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
      accumulatedDocumentId = undefined;
      latestText = text;
      lastCommittedText = text;
    },
  };
}

export function resolveDocumentCursorOffset(
  text: string,
  cursor: DocumentCursorPosition,
): number {
  const lines = text.split("\n");
  const lineIndex = Math.min(Math.max(cursor.line - 1, 0), lines.length - 1);
  let offset = 0;
  for (let index = 0; index < lineIndex; index += 1) {
    offset += lines[index].length + 1;
  }
  return offset + Math.min(cursor.ch, lines[lineIndex].length);
}
