# ADR-009: Place the document title textarea inside the editor canvas but outside CodeMirror

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-9  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-09. Validate IME, selection, accessibility, and layout on all platforms.

## Decision
Use a dedicated DOM textarea in the WKWebView canvas to support the intended visual placement while avoiding IME and editor-selection side effects of a CodeMirror widget.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
Cross-platform usability or accessibility tests show the DOM approach is unsuitable.
