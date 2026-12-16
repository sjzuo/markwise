# Historical Documentation Archive

This directory contains archive indexes and migration notes. The original versioned development documents are intentionally retained at the repository root during this migration; they have not been moved or rewritten.

## Version precedence

| Version | Role | Status |
|---|---|---|
| v1.1.2 | Latest reviewed source baseline for the documentation migration | Current source baseline; topic migration is in progress |
| v1.1.1 | Previous revision | Historical source |
| v1.1 | Earlier consolidated revision | Historical source |
| v1.0 | Initial development specification | Historical source |

## Original source files

The original versioned Markdown files remain at the repository root under their original filenames. Their contents must remain unchanged until an explicit archival move is reviewed. The v1.1.2 source file's Git blob SHA has been checked against `main` and is identical.

## Archive policy

- Preserve original contents byte-for-byte when moving files.
- Do not edit archived snapshots to “fix” them; record corrections in current documents.
- Keep original filenames and version labels, or provide an explicit source-to-archive mapping.
- Add a migration note when a current document supersedes an archived section.
- Do not mark an archive migration complete until every source file has been copied and its content hash verified.

The versioned files are not yet copied into versioned subdirectories here. This is intentional; root-level source retention avoids an unverified bulk move during the documentation restructure.
