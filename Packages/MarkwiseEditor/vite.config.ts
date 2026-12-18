import { defineConfig } from "vite";

export default defineConfig({
  root: "Editor",
  base: "./",
  build: {
    outDir: "../Resources/editor-dist",
    emptyOutDir: true
  }
});
