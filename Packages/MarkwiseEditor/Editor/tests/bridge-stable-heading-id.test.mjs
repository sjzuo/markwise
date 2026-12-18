import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import {
  buildHeadingStableIDs,
  normalizeHeadingText,
  stableHeadingID,
} from "../src/folding/stableHeadingID.ts";

test("normalizes inline Markdown, whitespace, and case", () => {
  assert.equal(normalizeHeadingText("  **Why**  `MARKDOWN` [Works]()  "), "why markdown works");
});

test("matches the specified SHA-1 prefix and excludes heading level", () => {
  const expected = createHash("sha1").update("why markdown#0", "utf8").digest("hex").slice(0, 12);
  assert.equal(stableHeadingID("**Why** Markdown", 0), expected);
  assert.equal(stableHeadingID("**Why** Markdown", 0), stableHeadingID("**Why** Markdown", 0));
});

test("disambiguates duplicate headings across levels using document-wide occurrence indexes", () => {
  const headings = buildHeadingStableIDs([
    { text: "Same heading", level: 2 },
    { text: "Other", level: 1 },
    { text: "SAME   HEADING", level: 3 },
    { text: "Same heading", level: 4 },
  ]);

  assert.equal(headings[0].stableID, stableHeadingID("Same heading", 0));
  assert.equal(headings[2].stableID, stableHeadingID("SAME   HEADING", 1));
  assert.equal(headings[3].stableID, stableHeadingID("Same heading", 2));
  assert.notEqual(headings[0].stableID, headings[2].stableID);
  assert.notEqual(headings[2].stableID, headings[3].stableID);
});
