import { defineConfig, type Plugin } from "vite";
import { fileURLToPath } from "node:url";

const editorRoot = fileURLToPath(new URL("./Editor", import.meta.url));
const editorOutput = fileURLToPath(
  new URL("./Sources/MarkwiseEditor/Resources/editor-dist", import.meta.url)
);

/**
 * WKWebView loads the editor from `file://` via `loadFileURL`.
 * WebKit blocks `<script type="module">` on file origins (origin is `null`),
 * so the page would render CSS but never execute the editor bundle.
 * The production build therefore emits a classic IIFE bundle, and this plugin
 * removes the module-only attributes Vite injects into index.html.
 */
function classicScriptForFileURL(): Plugin {
  return {
    name: "markwise-classic-script-for-file-url",
    apply: "build",
    enforce: "post",
    transformIndexHtml(html) {
      return html
        .replace(/<script type="module" crossorigin/g, "<script defer")
        .replace(/\s+crossorigin(?=[\s>])/g, "");
    }
  };
}

export default defineConfig({
  root: editorRoot,
  base: "./",
  plugins: [classicScriptForFileURL()],
  build: {
    outDir: editorOutput,
    emptyOutDir: true,
    modulePreload: false,
    cssCodeSplit: true,
    target: "safari17",
    rollupOptions: {
      output: {
        format: "iife",
        inlineDynamicImports: true,
        entryFileNames: "assets/[name]-[hash].js",
        chunkFileNames: "assets/[name]-[hash].js",
        assetFileNames: "assets/[name]-[hash][extname]"
      }
    }
  }
});
