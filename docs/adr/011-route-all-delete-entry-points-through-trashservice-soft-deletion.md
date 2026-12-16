# ADR-011: Route all delete entry points through TrashService soft deletion

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-11  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-11. Define retention, restore, and permanent-delete semantics.

## Decision
Unify library, folder, and document deletion as soft delete to support undo, trash retention, and cross-device consistency rather than immediate physical deletion.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
CloudKit behavior and data-lifecycle requirements justify a revised deletion model.
