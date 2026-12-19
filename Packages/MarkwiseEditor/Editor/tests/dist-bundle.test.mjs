import assert from "node:assert/strict";
import { existsSync, readFileSync, statSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join, resolve } from "node:path";
import test from "node:test";

const here = dirname(fileURLToPath(import.meta.url));
const distRoot = resolve(here, "../../Sources/MarkwiseEditor/Resources/editor-dist");
const htmlPath = join(distRoot, "index.html");

function readHtml() {
  assert.ok(
    existsSync(htmlPath),
    `missing ${htmlPath}; run "npm run build" before "npm run test:dist"`
  );
  return readFileSync(htmlPath, "utf8");
}

test("dist/index.html loads the editor without ES module semantics", () => {
  const html = readHtml();
  assert.doesNotMatch(
    html,
    /<script[^>]*type=["']module["']/i,
    "WKWebView blocks module scripts on file:// origins; build must inline a classic script tag"
  );
  assert.doesNotMatch(
    html,
    /<script[^>]*crossorigin/i,
    "classic file:// scripts must not carry a crossorigin attribute"
  );
  assert.match(
    html,
    /<script[^>]*\bdefer\b/i,
    "classic script must be deferred so it runs after #editor-root exists"
  );
  assert.doesNotMatch(
    html,
    /<link[^>]*rel=["']modulepreload["']/i,
    "modulepreload is meaningless without modules and fails on file://"
  );
});

test("dist/index.html points at an existing relative bundle", () => {
  const html = readHtml();
  const match = html.match(/<script[^>]*src=["']([^"']+)["']/i);
  assert.ok(match, "index.html must reference a script bundle");

  const src = match[1];
  assert.ok(
    src.startsWith("./"),
    `bundle path must stay relative for file:// loading, got ${src}`
  );

  const bundlePath = join(distRoot, src);
  assert.ok(existsSync(bundlePath), `bundle ${src} does not exist`);
  assert.ok(
    statSync(bundlePath).size > 100 * 1024,
    "bundle looks truncated; expected the full CodeMirror editor"
  );
  assert.ok(
    readFileSync(bundlePath, "utf8").includes("cm-editor"),
    "bundle does not contain the editor runtime"
  );
});

test("editor styles are delivered with the page", () => {
  const html = readHtml();
  const hasStylesheet = /<link[^>]*rel=["']stylesheet["'][^>]*href=["']\.\//i.test(html);
  const scriptSrc = html.match(/<script[^>]*src=["']([^"']+)["']/i)?.[1];
  const bundleHasStyles =
    scriptSrc !== undefined &&
    readFileSync(join(distRoot, scriptSrc), "utf8").includes("document.createElement(\"style\")");

  assert.ok(
    hasStylesheet || bundleHasStyles,
    "no stylesheet link and no runtime style injection; the canvas would render unstyled"
  );
});
