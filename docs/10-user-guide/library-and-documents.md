# Libraries and Documents

**Status:** Draft user guide · Product behavior not verified  
**Source:** v1.1.2 §1.1.1, §2.1–2.2, §2.7, §2.10, §3.4, §3.8.

## Understand the hierarchy

1. **Library** — top-level organization and storage boundary.
2. **Folder** — nested grouping inside a library; V1 design limits nesting to three levels.
3. **Document** — one Markdown writing item.
4. **Outline section** — a heading-derived navigation item inside a document.

“Folder” means an in-app tree node. “File” means a disk file. A library is not necessarily a separate CloudKit container.

## Create and organize

The baseline includes creating, renaming, moving, pinning, and soft-deleting libraries, folders, and documents. It also specifies drag-and-drop organization and a trash area. Exact menu labels and platform gestures must be checked against the implemented UI.

Before moving a document between libraries, confirm the destination storage backend and sync behavior.

## Import semantics

| Choice | Intended behavior | Considerations |
|---|---|---|
| Copy import | Copy Markdown content into library | Later edits are independent of source file |
| Linked file | Keep relationship to external file and write edits back | Requires continuing permission; external edits may conflict |

A folder-backed library is a separate model: disk files are the source of truth, while app metadata/indexes are secondary.

## Export

The baseline's V1 behavior is Markdown (.md) export. Content is intended to remain Markdown source, encoded as UTF-8 without BOM, with normalized line endings. Filename sanitization and duplicate-name handling are specified by the design. HTML, PDF, front matter, and batch export are later-scope items and should not be promised as V1 features.

## Trash and recovery

Deletion is designed as soft delete with a short undo window and a 30-day trash retention concept. Restoring an item whose original parent no longer exists should place it at the library root with a notice. Permanent deletion and empty-trash behavior require careful validation, especially for folder-backed libraries where disk files must not be unexpectedly removed.

## External file changes

If a linked or folder-backed Markdown file changes outside Markwise, the app should detect the change and present a safe resolution path. Never overwrite external changes silently. If access is revoked or an iCloud file is not downloaded, explain the state and offer retry or reauthorization.
