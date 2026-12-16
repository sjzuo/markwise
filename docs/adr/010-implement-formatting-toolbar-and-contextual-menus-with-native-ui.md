# ADR-010: Implement formatting toolbar and contextual menus with native UI

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-10  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-10. Validate parity and interaction behavior across iOS, iPadOS, and macOS.

## Decision
Use SwiftUI-native controls/popovers for keyboard integration, accessibility, focus feedback, and menu behavior rather than an H5 toolbar/popover.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
Native/web integration cost or platform behavior makes the design impractical.
