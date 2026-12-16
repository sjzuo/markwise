# Markwise Documentation

This is the entry point for product, design, architecture, engineering, quality, delivery, and user documentation.

## Current source of truth

During migration, **v1.1.2 is the current design baseline**. The original file remains source material. A topic becomes authoritative in its new location only after migration and review. Extracted Draft/Proposed documents are provisional.

## Documentation map

| Area | Scope | Status |
|---|---|---|
| [00 · Overview](00-overview/README.md) | Project context, scope, glossary | Draft migrated |
| [01 · Product](01-product/README.md) | Product requirements, MVP, roadmap | Draft migrated |
| [02 · Design](02-design/README.md) | Information architecture, interaction and visual design | Draft migrated |
| [03 · Architecture](03-architecture/README.md) | System boundaries and architecture overview | Draft migrated |
| [04 · Native](04-native/README.md) | SwiftUI, SwiftData, platform integration | Draft migrated |
| [05 · Editor](05-editor/README.md) | CodeMirror 6 and editor behavior | Draft migrated |
| [06 · Bridge](06-bridge/README.md) | Native/web bridge contracts | Draft migrated |
| [07 · Storage & Sync](07-storage-sync/README.md) | Persistence, files, CloudKit, conflict handling | Draft migrated |
| [08 · Quality](08-quality/README.md) | Testing, performance, reliability, privacy | Draft migrated · Not executed |
| [09 · Delivery](09-delivery/README.md) | Build, release, free-first CI/CD | Draft migrated · Not configured |
| [10 · User Guide](10-user-guide/README.md) | Onboarding, editor, library, troubleshooting | Draft migrated · Behavior unverified |
| [ADR](adr/README.md) | 13 normalized architecture decision records | Proposed · Awaiting approval |
| [Reports](reports/README.md) | Audits and validation evidence | Structure created |

## Document status labels

- **Draft** — being written; not yet reviewed.
- **Proposed** — a concrete proposal awaiting a decision.
- **Accepted** — reviewed and approved as the current project decision.
- **Implemented** — implementation evidence exists and is linked.
- **Verified** — validated by a recorded test, experiment, or review.
- **Deprecated** — no longer recommended; replacement is linked.
- **Archived** — retained for historical traceability only.

“Implemented” and “Verified” require evidence. A document may carry multiple applicable statuses, for example “Accepted · Not yet implemented”.

## Migration rules

1. Preserve original meaning and useful detail; do not silently discard requirements.
2. Split by topic, not merely by original chapter length.
3. Add source references to v1.1.2 sections during migration.
4. Resolve contradictions explicitly; record consequential decisions as ADRs.
5. Separate normative requirements, implementation notes, and validation evidence.
6. Keep this index updated as each topic is migrated and reviewed.
7. Prefer free tooling; disclose any optional cost or paid dependency before adoption.

## Historical source

See [the archive index](../archive/README.md) for v1.0–v1.1.2 source documents and their precedence.
