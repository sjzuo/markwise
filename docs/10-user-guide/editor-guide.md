# Editor Guide

**Status:** Draft user guide · Product behavior not verified  
**Source:** v1.1.2 §2.2.7, §2.3, §2.6, §4.2, §5.

## One editing presentation

Markwise is designed around WYSIWYG / Live Preview only. Markdown syntax is rendered in non-focused areas and revealed near the editing focus. There is no source-mode toggle, source/preview split view, or second preview tab.

## Markdown content

The V1 design covers:
- Headings H1–H6, outline navigation, and collapsible sections.
- Bold, italic, inline code, links, block quotes, lists, and task lists.
- Fenced code blocks with language labels, syntax highlighting, and copy action.
- Tables with structural row/column operations.
- Document title and metadata.
- Find within the current document and global title/body search.

The exact syntax subset and edge-case rendering must be checked against implementation.

## Outline and folding

The outline is intended to be generated from Markdown headings. Selecting an item navigates to its section. Heading folding should persist across reopen and must not rely on fixed line numbers.

## Keyboard and formatting controls

The design includes native formatting controls and platform keyboard shortcuts. Publish a definitive shortcut list only after implemented key bindings are tested on Mac and iPad hardware keyboards. This guide intentionally does not invent shortcut combinations.

## Search

The baseline specifies document-level find and global title/body search. An open design issue remains: the original searchText example truncates content using String.prefix(8192), which counts Swift Characters rather than UTF-8 bytes. An excerpt field cannot by itself satisfy full-text search. Confirm search coverage before promising every paragraph is searchable.

## Editing safety

- Use undo/redo for recent local edits.
- Wait for save confirmation before closing or switching context.
- If recovery or conflict is reported, review the recovered copy before continuing.
- A remote patch should not erase the local undo history.
