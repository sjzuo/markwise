# ADR-004: Use an envelope-based JSBridge with request/response and event messages

**Status:** Proposed · Not yet accepted or implemented  
**Source decision:** v1.1.2 ADR-4  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-04. Protocol details are specified separately in docs/06-bridge/jsbridge-protocol.md.

## Decision
Define explicit message envelopes, request IDs, response/error semantics, and event delivery. Native RPC uses WKScriptMessageHandlerWithReply where supported.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
Platform availability, security, or latency tests require a different transport.
