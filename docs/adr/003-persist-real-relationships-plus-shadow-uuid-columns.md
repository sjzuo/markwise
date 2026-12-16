# ADR-003: Persist real relationships plus shadow UUID columns

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-3  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-03. Validate uniqueness, repair, and migration behavior.

## Decision
Maintain relationships for model semantics and shadow UUID fields for indexed lookup and cross-device repair where CloudKit relationship/index constraints apply.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
CloudKit schema behavior or repair tests demonstrate a simpler reliable representation.
