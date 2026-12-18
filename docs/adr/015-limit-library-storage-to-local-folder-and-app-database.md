# ADR-015: Limit library storage to local folder and app database

- **Status:** Accepted
- **Date:** 2026-12-18
- **Decision owner:** Product owner
- **Source decision:** Confirmed product decision, 2026-12-17
- **Supersedes:** ADR-012
- **Superseded by:** None

## Context

The earlier architecture baseline described three library storage backends: SwiftData database, local folder, and iCloud Drive folder. The current product decision removes the independent iCloud Drive folder mode and defines a single app-level CloudKit switch for app-managed database libraries.

## Decision

Markwise supports exactly two library storage modes:

1. **Local folder:** the user chooses a folder; Markdown files remain ordinary files and are not synchronized by Markwise. Removing the library or uninstalling Markwise must not delete those files.
2. **App-managed database:** Markwise manages content in its database. A single app-level iCloud/CloudKit switch, default OFF, controls synchronization for all database libraries. Per-library sync status remains isolated by stable LibraryID.

An iCloud Drive folder is not a separate Markwise library storage mode. Placing a local-folder library inside a third-party or iCloud-synchronized directory does not make it a Markwise-managed sync library.

## Consequences

- New-library UI offers only Local Folder and Database.
- The app-level sync switch is not repeated in each library's creation flow.
- CloudKit synchronization lifecycle and data safety remain subject to separate technical validation.
- ADR-012 is historical and superseded.

## References

- `docs/01-product/create-library-spec.md`
- `docs/01-product/product-requirements.md`
- `docs/03-architecture/system-architecture.md`
