import { defineConfig } from "vite";
import { fileURLToPath } from "node:url";

const editorRoot = fileURLToPath(new URL("./Editor", import.meta.url));
const editorOutput = fileURLToPath(
  new URL("./Sources/MarkwiseEditor/Resources/editor-dist", import.meta.url)
);

export default defineConfig({
  root: editorRoot,
  base: "./",
  build: {
    outDir: editorOutput,
    emptyOutDir: true
  }
});
