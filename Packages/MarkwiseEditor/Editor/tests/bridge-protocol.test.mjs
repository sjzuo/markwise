import test from "node:test";
import assert from "node:assert/strict";
import {
  BRIDGE_CHANNEL_PATTERN,
  BRIDGE_REQUEST_ID_PATTERN,
  MAX_BRIDGE_PAYLOAD_BYTES,
  createRequestID,
  serializedPayloadSize,
} from "../src/bridge/protocol.ts";
import { crc32Hex, fullTextLength, contentChangeIntegrity } from "../src/bridge/integrity.ts";

test("accepts protocol channel names and rejects malformed names", () => {
  for (const channel of ["codeblock.copy", "editor.ready", "selection.change", "theme.apply"]) {
    assert.equal(BRIDGE_CHANNEL_PATTERN.test(channel), true, channel);
  }
  for (const channel of ["", "editor", ".ready", "Editor.ready", "editor.ready extra"]) {
    assert.equal(BRIDGE_CHANNEL_PATTERN.test(channel), false, channel);
  }
});

test("generates 16-character lowercase hexadecimal request IDs", () => {
  const id = createRequestID();
  assert.equal(id.length, 16);
  assert.equal(BRIDGE_REQUEST_ID_PATTERN.test(id), true);
});

test("measures payload size as UTF-8 bytes, not JavaScript characters", () => {
  assert.equal(serializedPayloadSize({ text: "中" }), 14);
  assert.equal(serializedPayloadSize({ text: "abc" }), 14);
});

test("uses the protocol payload ceiling", () => {
  assert.equal(MAX_BRIDGE_PAYLOAD_BYTES, 2 * 1024 * 1024);
  const payload = { text: "x".repeat(MAX_BRIDGE_PAYLOAD_BYTES - 11) };
  assert.equal(serializedPayloadSize(payload), MAX_BRIDGE_PAYLOAD_BYTES);
  assert.ok(serializedPayloadSize({ text: "x".repeat(MAX_BRIDGE_PAYLOAD_BYTES - 10) }) > MAX_BRIDGE_PAYLOAD_BYTES);
});


test("computes CRC-32/ISO-HDLC with the standard check vector", () => {
  assert.equal(crc32Hex("123456789"), "cbf43926");
  assert.equal(crc32Hex(""), "00000000");
  assert.equal(crc32Hex("A😀中"), "2ee4da26");
});

test("uses UTF-16 code units for editor document length", () => {
  assert.equal(fullTextLength("A😀中"), 4);
});


test("builds both required content.change integrity fields", () => {
  assert.deepEqual(contentChangeIntegrity("A😀中"), {
    fullTextLength: 4,
    crc32: crc32Hex("A😀中"),
  });
});
