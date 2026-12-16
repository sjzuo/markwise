# ADR-006: Anchor folding state to heading-content hashes, not line numbers

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-6  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-06. Define collision handling and duplicate-heading disambiguation.

## Decision
Use stable heading-derived anchors so edits that shift line positions do not misplace collapsed sections.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
Fuzz and migration tests show hashes are unstable or insufficient.
