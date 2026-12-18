# ADR-006: Anchor folding state to heading-content hashes, not line numbers

**Status:** Accepted · H5/native implementation CI-validated; runtime acceptance pending  
**Source decision:** v1.1.2 ADR-6 and §2.4  
**Date:** 2026-12-18

## Context

Line-number anchors drift when content is inserted or removed before a heading. Repeated headings also require deterministic disambiguation so a persisted fold does not attach to an arbitrary matching title.

## Decision

Use the v1.1.2 §2.4 heading identity algorithm:

```
stableID = SHA1(normalize(text) + "#" + occurrenceIndex)[0..12]
normalize: remove inline Markdown markers (**、`、[]()), collapse whitespace, trim, lowercase
occurrenceIndex: zero-based occurrence of the normalized heading text across the entire document
```

- The heading level is deliberately excluded, so changing H2 to H3 preserves the identity.
- Occurrence indexes are document-wide, not grouped by heading level.
- Persist only `stableID`, heading level, and folded intent; never persist a line number or document offset.
- On document load or content change, rebuild the current heading index and resolve each stable ID to its current range.
- Unknown IDs are silently discarded. No nearest-line or text-position fallback is permitted.

## Consequences

- H5 now computes stable heading IDs using a shared normalization and SHA-1 implementation, and uses those IDs for in-memory fold state.
- `doc.load.folds` is now applied by resolving persisted IDs against the current document headings.
- Unit tests cover normalization, SHA-1 output, duplicate-heading disambiguation across levels, and level-independent identity.
- H5 now emits the complete heading fold collection through `fold.change` with a 300ms trailing debounce. Native validates the exact payload and serializes persistence through `EditorSessionPersistence`.
- `DocumentRepository.updateDocumentFolds` and the SwiftData adapter persist `Document.folds` without changing `contentRevision`, `updatedAt`, or `lastSyncedRevision`.
- H5 type-check/build, MarkwiseCore tests, macOS build, and iOS Simulator build pass in PR CI. Real Mac close/reopen verification remains pending; this ADR does not claim end-to-end acceptance is complete.
- Changes to the algorithm must update the product specification, this ADR, and the shared tests together.

## Revisit when

Fuzz and migration tests show hashes are unstable or insufficient, or a backward-compatible migration is required.
