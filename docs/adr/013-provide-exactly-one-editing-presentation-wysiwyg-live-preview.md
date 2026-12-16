# ADR-013: Provide exactly one editing presentation: WYSIWYG / Live Preview

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-13 (added in v1.1.2)  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-13, introduced in v1.1.2. Validate usability and Markdown fidelity; do not add alternate modes without a superseding ADR.

## Decision
Render non-focused Markdown regions and reveal syntax near the editing focus. Do not provide source mode, source/preview split view, or source/render tabs.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
Product research demonstrates the single-mode model fails core user needs.
