import test from "node:test";
import assert from "node:assert/strict";
import { applyDocumentLoad, createContentChangeHandler, resolveDocumentCursorOffset } from "../src/bridge/contentSync.ts";

function installBridge(postMessage) {
  const previous = Object.getOwnPropertyDescriptor(globalThis, "window");
  Object.defineProperty(globalThis, "window", {
    configurable: true,
    value: { webkit: { messageHandlers: { bridge: { postMessage } } } },
  });
  return () => {
    if (previous) Object.defineProperty(globalThis, "window", previous);
    else delete globalThis.window;
  };
}

test("serializes concurrent commits using the latest acknowledged revision", async () => {
  let baseVersion = 4;
  const received = [];
  const restore = installBridge(async envelope => {
    received.push(envelope.payload);
    await new Promise(resolve => setTimeout(resolve, 10));
    return { ok: true, contentRevision: envelope.payload.baseVersion + 1 };
  });

  try {
    const sync = createContentChangeHandler(
      () => ({ documentId: "doc-1", baseVersion }),
      revision => { baseVersion = revision; },
    );
    sync.setBaseText("initial");

    await Promise.all([
      sync.commit("first edit"),
      sync.commit("second edit"),
    ]);

    assert.deepEqual(received.map(payload => payload.baseVersion), [4, 5]);
    assert.deepEqual(received.map(payload => payload.text), ["first edit", "second edit"]);
    assert.equal(baseVersion, 6);
  } finally {
    restore();
  }
});

test("a failed commit is retryable and does not advance the base revision", async () => {
  let baseVersion = 9;
  let attempts = 0;
  const received = [];
  const restore = installBridge(async envelope => {
    received.push(envelope.payload);
    attempts += 1;
    if (attempts === 1) throw new Error("CONFLICT");
    return { ok: true, contentRevision: 10 };
  });

  try {
    const sync = createContentChangeHandler(
      () => ({ documentId: "doc-2", baseVersion }),
      revision => { baseVersion = revision; },
    );
    sync.setBaseText("initial");

    await assert.rejects(sync.commit("edited"), /CONFLICT/);
    assert.equal(baseVersion, 9);

    await sync.commit("edited");
    assert.equal(received.length, 2);
    assert.deepEqual(received.map(payload => payload.baseVersion), [9, 9]);
    assert.equal(baseVersion, 10);
  } finally {
    restore();
  }
});

test("does not apply an old document commit response to a newly active document", async () => {
  let activeDocumentId = "doc-old";
  let baseVersion = 2;
  let release;
  const restore = installBridge(envelope => new Promise(resolve => {
    release = () => resolve({ ok: true, contentRevision: 3 });
  }));

  try {
    const sync = createContentChangeHandler(
      () => ({ documentId: activeDocumentId, baseVersion }),
      revision => { baseVersion = revision; },
    );
    sync.setBaseText("old text");

    const commit = sync.commit("old document edit");
    await new Promise(resolve => setImmediate(resolve));
    activeDocumentId = "doc-new";
    baseVersion = 20;
    release();
    await commit;

    assert.equal(baseVersion, 20);
  } finally {
    restore();
  }
});


test("does not reassign a queued change set to a newly active document", async () => {
  let activeDocumentId = "doc-old";
  let baseVersion = 1;
  let releaseFirst;
  const received = [];
  const restore = installBridge(async envelope => {
    received.push(envelope.payload);
    if (received.length === 1) {
      await new Promise(resolve => { releaseFirst = resolve; });
    }
    return { ok: true, contentRevision: envelope.payload.baseVersion + 1 };
  });

  const update = (text, from) => ({
    docChanged: true,
    changes: {
      compose(next) { return next; },
      iterChanges(callback) { callback(from, from + 1, from, from + 1, { toString: () => text }); },
    },
    state: { doc: { toString: () => text } },
  });

  try {
    const sync = createContentChangeHandler(
      () => ({ documentId: activeDocumentId, baseVersion }),
      revision => { baseVersion = revision; },
    );
    sync.setBaseText("initial");
    sync.onUpdate(update("old edit", 0));
    await new Promise(resolve => setTimeout(resolve, 350));
    assert.equal(received.length, 1);

    sync.onUpdate(update("queued old edit", 1));
    await new Promise(resolve => setTimeout(resolve, 350));

    activeDocumentId = "doc-new";
    baseVersion = 20;
    sync.setBaseText("new document");
    releaseFirst();
    await new Promise(resolve => setTimeout(resolve, 20));

    assert.equal(received.length, 1);
    assert.equal(baseVersion, 20);
  } finally {
    restore();
  }
});


test("doc.load validates and returns folds and cursor restoration metadata", () => {
  let dispatched;
  const payload = {
    documentId: "00000000-0000-0000-0000-000000000001",
    text: "# Restored",
    encoding: "utf-8",
    version: 7,
    folds: [{ stableID: "heading-1", level: 1, folded: true }],
    readOnly: false,
    restoreCursor: { line: 3, ch: 5 },
  };
  const result = applyDocumentLoad(text => { dispatched = text; }, payload);
  assert.equal(dispatched, payload.text);
  assert.deepEqual(result, {
    documentId: payload.documentId,
    version: 7,
    text: payload.text,
    folds: payload.folds,
    restoreCursor: payload.restoreCursor,
  });
});

test("doc.load rejects malformed encoding, fold ranges, and cursor positions before dispatch", () => {
  const valid = {
    documentId: "doc-1",
    text: "body",
    encoding: "utf-8",
    version: 1,
    folds: [],
    readOnly: false,
  };
  const invalidPayloads = [
    { ...valid, encoding: "utf16" },
    { ...valid, folds: [{ stableID: "", level: 1, folded: true }] },
    { ...valid, folds: [{ stableID: "h1", level: 7, folded: true }] },
    { ...valid, folds: [{ stableID: "h1", level: 1, folded: "yes" }] },
    { ...valid, restoreCursor: { line: 0, ch: 0 } },
    { ...valid, restoreCursor: { line: 1, ch: -1 } },
    { ...valid, restoreCursor: { line: 1.5, ch: 0 } },
  ];
  for (const payload of invalidPayloads) {
    let dispatched = false;
    assert.throws(
      () => applyDocumentLoad(() => { dispatched = true; }, payload),
      /BAD_REQUEST/,
    );
    assert.equal(dispatched, false);
  }
});


test("restores one-based cursor lines and clamps positions to document bounds", () => {
  const text = "first\\nsecond\\nthird";
  assert.equal(resolveDocumentCursorOffset(text, { line: 2, ch: 3 }), 9);
  assert.equal(resolveDocumentCursorOffset(text, { line: 99, ch: 99 }), text.length);
  assert.equal(resolveDocumentCursorOffset(text, { line: 1, ch: 99 }), 5);
});
