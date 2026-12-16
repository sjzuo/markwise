# ADR-007: Send incremental ChangeSets during editing and full text only at lifecycle boundaries

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-7  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-07. Specify ordering, acknowledgement, replay, and recovery behavior.

## Decision
Use incremental editor changes for routine updates; send complete text for save/close/process-recovery boundaries to avoid repeated large serialization.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
Bridge profiling or recovery tests show incremental transport cannot guarantee consistency.
