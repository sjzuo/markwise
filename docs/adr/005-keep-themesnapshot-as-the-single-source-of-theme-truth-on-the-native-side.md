# ADR-005: Keep ThemeSnapshot as the single source of theme truth on the native side

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-5  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-05. Verify token parity and multi-window behavior.

## Decision
Fan out the same snapshot to SwiftUI Environment and H5 CSS variables. The web editor reports application acknowledgement but does not write theme values back.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
A measured architectural limitation requires a revised ownership model.
