# ADR-002: Store document bodies inline as String until the external-storage threshold

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-2  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-02. Exact threshold and CloudKit behavior require schema/API validation.

## Decision
Keep ordinary document reads simple while moving oversized bodies to SwiftData external storage. The source rationale cites CloudKit record-size limits.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
Measurements show inline storage is unsuitable or external storage causes unacceptable sync/read costs.
