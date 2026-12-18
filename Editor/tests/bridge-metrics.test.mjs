import test from "node:test";
import assert from "node:assert/strict";
import { calculateEditorMetrics } from "../src/bridge/metrics.ts";

test("counts CJK characters and Latin words using the product rule", () => {
  assert.deepEqual(calculateEditorMetrics("你好 Markwise editor 2026"), {
    words: 5,
    chars: 23,
    lines: 1,
    readingMinutes: 1,
    cursorLine: 1,
  });
});

test("handles empty text, emoji, and multiple lines", () => {
  assert.deepEqual(calculateEditorMetrics(""), {
    words: 0, chars: 0, lines: 1, readingMinutes: 0, cursorLine: 1,
  });
  const metrics = calculateEditorMetrics("😀\n中文\nhello", 3);
  assert.equal(metrics.words, 3);
  assert.equal(metrics.lines, 3);
  assert.equal(metrics.cursorLine, 3);
});

test("clamps cursor line to a positive integer", () => {
  assert.equal(calculateEditorMetrics("text", 0).cursorLine, 1);
  assert.equal(calculateEditorMetrics("text", 2.8).cursorLine, 2);
});
