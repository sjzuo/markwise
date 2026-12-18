# Test Matrix

**Status:** Proposed · Not executed  
**Source:** v1.1.2 §7 M0–M4, DoD items 1–15, Appendix B.

## Coverage matrix

| Area | Scenarios | Expected invariant | Priority |
|---|---|---|---|
| Editor startup | Cold launch, offline bundle, ready handshake | Measured startup; no blank dead-end | P0 |
| Active library restoration | First launch, last-used library, removed library, invalid local bookmark, empty library list, multiple devices | Restore by device-local LibraryID; deterministic first-library fallback; never silently switch on access failure; no auto-created library | P0 |
| Editing / IME | Chinese composition, candidate selection, deletion, title edit | No lost or duplicated characters | P0 |
| Markdown | Headings, emphasis, links, tasks, tables, code fences | Render and export remain consistent; WYSIWYG only | P0 |
| Undo / redo | Formatting, table operations, external patches | Remote patches do not pollute local undo | P0 |
| Persistence | Save, background, force quit, relaunch | Latest committed text recoverable | P0 |
| WebView recovery | Terminate process during dirty edit | Restore freshest text; no stale overwrite | P0 |
| Conflicts | Concurrent overlapping/non-overlapping edits | Both sides recoverable; no silent overwrite | P0 |
| CloudKit | Offline, account unavailable, duplicate relationships | Local editing remains available | P0 |
| File libraries | External edit, rename, stale bookmark, iCloud placeholder | No false deletion; coordinated writes | P0 |
| Import/export | 100 Markdown samples, encodings, line endings | Round-trip and explicit error reporting | P0 |
| Search | Long docs, CJK, index update, trash/restore | Coverage matches approved product decision | P1 |
| Library/trash | Cross-folder move, missing parent restore, permanent delete | No orphan records or unexpected disk deletion | P0 |
| Themes | Repeated changes, import/export, malformed theme | No stale tokens or crash | P1 |
| Accessibility | VoiceOver, focus, keyboard, Dynamic Type | Core workflows operable | P1 |
| Multi-window | Same document in multiple windows | No stale session overwrite | P0 |

## Platform matrix

| Platform | Design baseline | Validation |
|---|---|---|
| iPhone | iOS 17+ | Navigation, keyboard/IME, memory pressure, file picker |
| iPad | iPadOS 17+ | Split View, keyboard toolbar, multitasking |
| Mac | macOS 14+ | Window lifecycle, shortcuts, file coordination, notarized build |

The baseline lists example devices (iPhone SE 3 / 15 / 16 Pro Max, iPad Air, iMac 2019, MacBook Air M1). These are proposed examples, not a guarantee that all hardware is available.

## Data-loss fault injection

- [ ] Force-quit after typing but before debounce save.
- [ ] Terminate WebView content process while dirty.
- [ ] Simulate disk full or write permission denial.
- [ ] Revoke folder access and test stale bookmark recovery.
- [ ] Disconnect network during CloudKit transfer.
- [ ] Edit the same document concurrently on two devices.
- [ ] Modify a linked file externally while open.
- [ ] Interrupt storage-backend conversion before commit.
- [ ] Restore a deleted folder whose parent no longer exists.
- [ ] Open an iCloud placeholder before contents download.

Capture pre-state, trigger, recovery action, post-state, and content hashes. Target: zero silent content loss. A visible conflict or recoverable copy is preferable to destructive automatic resolution.

## Ownership

Assign an owner to each P0/P1 area once implementation staffing is known. This proposed matrix does not imply ownership or execution.
