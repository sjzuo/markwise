import test from "node:test";
import assert from "node:assert/strict";
import {
  nativeBridgeRouter,
  registerEditorBridgeHandlers,
} from "../src/bridge/editorHandlers.ts";

const event = (channel, payload = {}) => ({
  v: 1,
  type: "event",
  channel,
  ts: Date.now(),
  payload,
});

test("editor.focus focuses the active CodeMirror view", async () => {
  let focused = 0;
  const unregister = registerEditorBridgeHandlers({
    focus: () => { focused += 1; },
    setReadOnly: () => {},
  });
  try {
    await nativeBridgeRouter.handle(event("editor.focus"));
    assert.equal(focused, 1);
  } finally {
    unregister();
  }
});

test("editor.setReadOnly applies both read-only states", async () => {
  const states = [];
  const unregister = registerEditorBridgeHandlers({
    focus: () => {},
    setReadOnly: value => states.push(value),
  });
  try {
    await nativeBridgeRouter.handle(event("editor.setReadOnly", { readOnly: true }));
    await nativeBridgeRouter.handle(event("editor.setReadOnly", { readOnly: false }));
    assert.deepEqual(states, [true, false]);
  } finally {
    unregister();
  }
});

test("editor handlers reject payloads outside the v1 contract", async () => {
  const unregister = registerEditorBridgeHandlers({
    focus: () => {},
    setReadOnly: () => {},
  });
  try {
    await assert.rejects(
      nativeBridgeRouter.handle(event("editor.focus", { unexpected: true })),
      /BAD_REQUEST/,
    );
    await assert.rejects(
      nativeBridgeRouter.handle(event("editor.setReadOnly", { readOnly: "yes" })),
      /BAD_REQUEST/,
    );
    await assert.rejects(
      nativeBridgeRouter.handle(event("editor.setReadOnly", { readOnly: true, extra: 1 })),
      /BAD_REQUEST/,
    );
  } finally {
    unregister();
  }
});


test("doc.load installs the native document and its base revision", async () => {
  let loaded;
  let revision;
  const unregister = registerEditorBridgeHandlers({
    focus: () => {},
    setReadOnly: () => {},
    loadDocument: payload => {
      loaded = payload;
      return payload.documentId;
    },
    setDocumentVersion: (documentId, version) => {
      revision = { documentId, version };
    },
  });
  try {
    const payload = {
      documentId: "00000000-0000-0000-0000-000000000001",
      text: "# Native document",
      version: 12,
      readOnly: false,
      folds: [],
    };
    const result = await nativeBridgeRouter.handle(event("doc.load", payload));
    assert.deepEqual(loaded, payload);
    assert.deepEqual(revision, { documentId: payload.documentId, version: 12 });
    assert.deepEqual(result, { ok: true });
  } finally {
    unregister();
  }
});
