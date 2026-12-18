import test from "node:test";
import assert from "node:assert/strict";
import { NativeBridgeRouter } from "../src/bridge/router.ts";

const request = (overrides = {}) => ({
  v: 1,
  type: "request",
  id: "0123456789abcdef",
  channel: "doc.load",
  ts: Date.now(),
  payload: { documentId: "doc-1" },
  ...overrides,
});

test("routes native requests to the registered handler and returns its value", async () => {
  const router = new NativeBridgeRouter();
  router.on("doc.load", async payload => ({ loaded: payload.documentId }));
  assert.deepEqual(await router.handle(request()), { loaded: "doc-1" });
});

test("routes native events without request IDs", async () => {
  const router = new NativeBridgeRouter();
  let received = false;
  router.on("editor.focus", () => { received = true; });
  await router.handle({
    v: 1,
    type: "event",
    channel: "editor.focus",
    ts: Date.now(),
    payload: {},
  });
  assert.equal(received, true);
});

test("rejects unknown channels and malformed envelopes", async () => {
  const router = new NativeBridgeRouter();
  await assert.rejects(router.handle(request()), /UNKNOWN_CHANNEL/);
  await assert.rejects(
    router.handle(request({ id: "not-a-valid-id" })),
    /BAD_REQUEST/,
  );
  await assert.rejects(
    router.handle(request({ type: "event" })),
    /BAD_REQUEST/,
  );
});

test("unregisters only the handler that was registered", async () => {
  const router = new NativeBridgeRouter();
  const first = () => "first";
  const second = () => "second";
  const removeFirst = router.on("doc.load", first);
  router.on("doc.load", second);
  removeFirst();
  assert.equal(await router.handle(request()), "second");
});


test("rejects malformed protocol versions, channels, timestamps, and payloads", async () => {
  const router = new NativeBridgeRouter();
  const invalidMessages = [
    request({ v: 2 }),
    request({ channel: "Editor.command" }),
    request({ channel: "editor" }),
    request({ ts: Number.MAX_SAFE_INTEGER + 1 }),
    request({ ts: 1.5 }),
    request({ payload: null }),
    request({ payload: [] }),
    { v: 1, type: "event", id: "0123456789abcdef", channel: "editor.focus", ts: Date.now(), payload: {} },
  ];

  for (const message of invalidMessages) {
    await assert.rejects(router.handle(message), /BAD_REQUEST/);
  }
});

test("rejects invalid channel registration", () => {
  const router = new NativeBridgeRouter();
  assert.throws(() => router.on("Editor.command", () => {}), /BAD_REQUEST/);
  assert.throws(() => router.on("editor", () => {}), /BAD_REQUEST/);
});

test("waits for asynchronous handlers before resolving", async () => {
  const router = new NativeBridgeRouter();
  router.on("doc.load", async payload => ({ loaded: payload.documentId }));
  assert.deepEqual(await router.handle(request()), { loaded: "doc-1" });
});

test("unsubscribing an old handler preserves its replacement", async () => {
  const router = new NativeBridgeRouter();
  const removeFirst = router.on("doc.load", () => "first");
  router.on("doc.load", () => "second");
  removeFirst();
  assert.equal(await router.handle(request()), "second");
});
