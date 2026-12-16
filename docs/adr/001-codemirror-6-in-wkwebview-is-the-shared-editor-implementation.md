# ADR-001: CodeMirror 6 in WKWebView is the shared editor implementation

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-1  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-01. Validate with M0 editor spike and physical-device performance tests.

## Decision
Use one H5 editor package across iOS, iPadOS, and macOS to keep rendering, folding, and highlighting consistent. Native NSTextView/UITextView implementations were rejected because they duplicate behavior and Live Preview decoration logic.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
M0 spike fails input latency, IME, accessibility, or platform integration targets.
