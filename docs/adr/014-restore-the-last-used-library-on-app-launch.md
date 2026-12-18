# ADR-014: Restore the last-used library on app launch

- **Status:** Accepted
- **Date:** 2026-12-18
- **Decision owner:** Product owner
- **Source decision:** Product discussion, 2026-12-18
- **Supersedes:** None
- **Superseded by:** None

## Context

Markwise supports multiple libraries. Requiring users to choose a library on every launch interrupts ongoing writing, while always opening the first library ignores the user's established workspace. The active library must also remain safe when a local folder loses authorization or becomes temporarily unavailable.

## Decision drivers

- Preserve continuity across launches.
- Identify libraries by stable identity, not mutable display names.
- Keep device-specific workspace preferences independent across devices.
- Never hide local-folder access failures by silently opening another library.
- Keep active-library selection separate from document/session restoration.

## Considered options

### Always open the first library

- Benefits: deterministic and simple.
- Costs and risks: ignores the user's last workspace and can become surprising when library ordering changes.

### Always restore the last-used library

- Benefits: best continuity for returning users.
- Costs and risks: requires a deterministic fallback for first launch, removed libraries, and inaccessible local folders.

### Restore last-used, then fall back deterministically

- Benefits: preserves continuity while defining safe first-launch and stale-selection behavior.
- Costs and risks: requires explicit resolution states and device-local persistence.

## Decision

1. Persist the last successfully opened library's stable `LibraryID` in device-local application preferences.
2. On launch, resolve that ID through `LibraryRepository`. If it exists and is accessible, restore it.
3. If there is no saved ID, or the saved library has been removed, choose the first available library using a stable `createdAt` ordering.
4. If the saved local-folder library still exists but its bookmark is invalid or its directory is unavailable, preserve the saved ID and show an access-recovery state. Do not silently switch to another library and do not treat the library as deleted.
5. If no libraries exist, show the designed empty state and guide the user to create or add a library. Do not create a sample/default library automatically.
6. Do not sync the last-used library preference through iCloud/CloudKit. Each device keeps its own last-used library.
7. Treat document, cursor, and editor-session restoration as separate mechanisms.

## Consequences

### Positive

- Returning users resume in their previous library.
- First launch and stale selections have deterministic behavior.
- Multi-device use does not force the same active library on every device.
- Local-folder authorization failures cannot silently redirect the user.

### Negative / trade-offs

- Startup resolution must distinguish a missing library from an existing library whose folder access needs recovery.
- The fallback order must be deterministic and covered by tests.

### Follow-up work

- [x] Add a device-local `LibrarySelectionStore` keyed by `LibraryID`.
- [ ] Add a launch-time library resolver in the native library coordination layer.
- [x] Add core resolver unit tests for first launch, restoration, removal, authorization failure, and empty state. Per-device persistence isolation still needs dedicated verification.
- [ ] Implement empty/access-recovery UI only after the corresponding confirmed UI designs are available.

## Validation

The pure launch resolver and device-local selection store are implemented. CI run #452 (push) and #453 (pull request) passed, including the shared Swift Package tests and macOS app build. The launch-time native coordinator is not yet connected to the app startup path, and per-device persistence isolation has not yet been separately tested. UI behavior requires comparison against approved Stitch designs; no UI is authorized by this ADR alone.

## References

- `docs/01-product/product-requirements.md`
- `docs/01-product/create-library-spec.md`
- `docs/02-design/interaction-specification.md`
- `docs/03-architecture/system-architecture.md`
- `docs/04-native/native-application-architecture.md`
- `docs/08-quality/test-matrix.md`
