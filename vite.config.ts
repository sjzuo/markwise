import { defineConfig } from "vite";

export default defineConfig({
  root: "Editor",
  base: "./",
  build: {
    outDir: "../MarkwiseMac/Resources/editor-dist",
    emptyOutDir: true
  }
});
