# Troubleshooting

**Status:** Draft · Scenarios derived from design requirements; UI wording is not final  
**Source:** v1.1.2 §3.4, §6.2, §6.4, Appendix A/B.

## Document appears unsaved

1. Keep the document open if possible.
2. Check for storage, permission, or disk-space errors.
3. Retry saving after restoring storage or permission.
4. Avoid force-quitting while an unsaved state is visible.
5. Preserve any offered recovery copy before choosing a replacement.

The intended behavior is to retain in-memory text and never clear the editor after a save failure.

## Cloud sync is unavailable

- Confirm network connectivity and Apple account status.
- Continue local editing if available; CloudKit unavailability should not block editing.
- Avoid editing the same document on multiple devices until sync recovers.
- If a conflict appears, preserve both versions until reviewed.

## External file cannot be opened or saved

The folder may have moved, permission may have been revoked, or its security-scoped bookmark may be stale. Re-select or reauthorize the file/folder if prompted. Do not delete the library or source file as a workaround.

## iCloud file appears missing or empty

An iCloud metadata entry does not guarantee the file contents have downloaded. Check network and download availability, then retry. A temporarily unavailable file must not be treated as deleted.

## Editor shows a blank screen or reloads

The design anticipates WebView process termination and editor reconstruction. Wait for recovery feedback. If a recovery copy appears, compare it with the latest saved version before proceeding.

## Search misses expected text

Search coverage is still an engineering decision. The design's excerpt truncation and full-text-search requirement are inconsistent. Record document size, query, and location of missing text; do not assume the index covers the entire body until resolved.

## Report a defect

Include app version/build and commit if available; device and OS; storage backend and sync state; reproduction steps; expected/actual behavior; whether data loss is possible; and redacted screenshots/logs.

Do not attach private document contents, account identifiers, absolute paths, or credentials unless an approved secure support channel exists.
