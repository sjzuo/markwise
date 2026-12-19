# ADR-011: Route all delete entry points through TrashService soft deletion

**Status:** Accepted · Persistence semantics implemented; Trash UI and retention workflow remain pending  
**Source decision:** v1.1.2 ADR-11  
**Date:** Not recorded in source baseline

## Context
Proposed; source decision ADR-11. Define retention, restore, and permanent-delete semantics.

## Decision
Unify library, folder, and document deletion as soft delete to support undo, trash retention, and cross-device consistency rather than immediate physical deletion.

## Consequences
- This record normalizes the source decision for review; it does not claim implementation.
- Related detailed specifications remain authoritative for operational contracts and testable behavior.
- Any change should update this record and the affected product/architecture documents together.

## Revisit when
CloudKit behavior and data-lifecycle requirements justify a revised deletion model.


## Implementation clarification: cascade ownership and independent restore

A folder deletion assigns one shared `trashedAt` timestamp to the active descendants newly moved into Trash. A descendant that was already trashed retains its earlier timestamp. Restoring a folder restores only descendants carrying the folder's cascade timestamp; independently trashed descendants remain in Trash.

A user may restore a child folder while its parent remains in Trash. That child folder and descendants belonging to the child's own cascade become visible immediately as a root-level folder. The local-folder backend physically moves the directory and remaps its index paths; the SwiftData backend clears the restored folder's `parentID`. Later restoration of the original parent must not reclaim the independently restored child.

The local index stores explicit trash timestamps and decodes older indexes without those fields using empty timestamp maps. File modification dates are not a substitute for trash timestamps.
