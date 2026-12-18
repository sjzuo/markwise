# Architecture Decision Records

This directory contains normalized decision records derived from the v1.1.2 architecture decision summary.

## Decision lifecycle

- **Proposed** — under discussion; not binding.
- **Accepted** — explicitly approved by the project owner.
- **Rejected** — considered and not selected.
- **Superseded** — replaced by a later ADR; retained for history.

## Source decision migration

All 13 source decisions (ADR-01 through ADR-13) have been extracted into individual records. The normalized filenames use zero-padded IDs; each record preserves its original source identifier and is currently **Proposed**, not Accepted, Implemented, or Verified.

| Normalized record | Source ID | Topic |
|---|---|---|
| [ADR-001](001-codemirror-6-in-wkwebview-is-the-shared-editor-implementation.md) | ADR-01 | Shared CodeMirror 6 editor |
| [ADR-002](002-store-document-bodies-inline-as-string-until-the-external-storage-threshold.md) | ADR-02 | Inline and external document storage |
| [ADR-003](003-persist-real-relationships-plus-shadow-uuid-columns.md) | ADR-03 | Relationships and shadow UUID columns |
| [ADR-004](004-use-an-envelope-based-jsbridge-with-request-response-and-event-messages.md) | ADR-04 | JSBridge protocol |
| [ADR-005](005-keep-themesnapshot-as-the-single-source-of-theme-truth-on-the-native-side.md) | ADR-05 | Theme ownership |
| [ADR-006](006-anchor-folding-state-to-heading-content-hashes-not-line-numbers.md) | ADR-06 | Stable folding anchors |
| [ADR-007](007-send-incremental-changesets-during-editing-and-full-text-only-at-lifecycle-boundaries.md) | ADR-07 | Incremental editor synchronization |
| [ADR-008](008-represent-swiftdata-libraries-as-filtered-views-within-one-store.md) | ADR-08 | SwiftData library isolation |
| [ADR-009](009-place-the-document-title-textarea-inside-the-editor-canvas-but-outside-codemirror.md) | ADR-09 | Document title input |
| [ADR-010](010-implement-formatting-toolbar-and-contextual-menus-with-native-ui.md) | ADR-10 | Native formatting controls |
| [ADR-011](011-route-all-delete-entry-points-through-trashservice-soft-deletion.md) | ADR-11 | Soft deletion |
| [ADR-012](012-support-three-library-storage-backends-with-one-backend-per-library.md) | ADR-12 | Storage backends |
| [ADR-013](013-provide-exactly-one-editing-presentation-wysiwyg-live-preview.md) | ADR-13 | Single WYSIWYG presentation |
| [ADR-014](014-restore-the-last-used-library-on-app-launch.md) | Product decision | Device-local active library restoration |
| [ADR-015](015-limit-library-storage-to-local-folder-and-app-database.md) | Product decision | Two supported storage modes; supersedes ADR-012 |
| [ADR-016](016-use-one-xcode-project-with-macos-and-ios-app-targets.md) | Architecture decision | One Xcode project, two App Targets, shared Core Package |
| [ADR-017](017-require-xcode-27-and-apple-platforms-27.md) | Platform/toolchain decision | Xcode 27.0, macOS 27.0 and iOS 27.0 baseline |

ADR-012 has been superseded by [ADR-015](015-limit-library-storage-to-local-folder-and-app-database.md): the product now supports local folder and app-managed database libraries only. The historical iCloud Drive folder backend is not a current product option.

## Rules

- Do not mark a record Accepted without explicit project approval.
- Keep detailed API contracts in the relevant architecture documents; ADRs capture rationale and decision boundaries.
- When a decision changes, create a superseding ADR and link both records.
- Use [000-template.md](000-template.md) for new decisions.
