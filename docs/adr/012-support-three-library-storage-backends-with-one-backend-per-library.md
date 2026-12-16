# ADR-012: Support three library storage backends with one backend per library

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-12  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-12. Validate conversion, file coordination, indexing, and conflict behavior.

## Decision
Distinguish SwiftData, local folder, and iCloud folder backends. CloudKit synchronization is a mode for app-managed SwiftData libraries, not the same as iCloud Drive folder storage. File-backed Markdown files are the source of truth; metadata/indexes are secondary.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
User research or reliability tests show a mixed-backend library is necessary and safely supportable.
