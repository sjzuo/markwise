# ADR-008: Represent SwiftData libraries as filtered views within one store

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-8  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-08. Validate isolation, query performance, and CloudKit behavior.

## Decision
Use libraryID predicates rather than a separate ModelContainer per library. File-backed libraries remain a separate storage model with disk files as source of truth.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
Isolation, performance, or sync constraints require independent stores.
