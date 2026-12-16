# Storage and synchronization

**Status:** Draft documents migrated · Review and Spike pending  
**Scope:** Library backends, file coordination, persistence, CloudKit, conflict resolution, migrations, backup, and recovery.

## Documents
- [SwiftData and CloudKit design review](swiftdata-cloudkit-design.md) — public API boundaries, CloudKit schema limits, migration and sync observability.
- [Conflict resolution and recovery](conflict-resolution-and-recovery.md) — diff3 inputs, conflict copies, merge-base lifecycle, file conflicts and fault injection.
- [File library I/O and indexing](file-library-io-and-indexing.md) — security-scoped access, file coordination, iCloud metadata, index and safe writes.
- [Search index design](search-index-design.md) — 8KB truncation contradiction, full-text options and decision gates.

These documents are provisional design reviews, not implementation evidence. SwiftData/CloudKit behavior and file coordination must be verified on supported OS versions and real devices.
