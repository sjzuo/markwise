# Getting Started

**Status:** Draft user guide · Product behavior not verified  
**Source:** v1.1.2 §1–2. This describes intended behavior, not a released application.

## What Markwise is designed to do

Markwise is planned as a Markdown writing app for iPhone, iPad, and Mac. Its editing canvas uses one presentation model: WYSIWYG / Live Preview. It is not designed to offer a source/preview split pane or source-mode switch.

## First-run flow (proposed)

1. Launch Markwise.
2. Create or choose a library.
3. Create a document or import a Markdown file.
4. Enter a title and write in the editing canvas.
5. Organize documents into folders.
6. Choose a storage backend deliberately; understand whether content is local, file-backed, or synced through iCloud/CloudKit.
7. Export a Markdown copy when an independent file is needed.

Exact screens, labels, permission prompts, and onboarding copy remain subject to implementation and usability review.

## Choose a storage model

- **SwiftData library:** app-managed database; CloudKit sync is a separate choice.
- **Local folder library:** user-selected local folder's Markdown files are the source of truth.
- **iCloud folder library:** Markdown files in an iCloud folder are the source of truth; availability may depend on download state.
- **CloudKit sync:** planned for app-managed SwiftData libraries, subject to account availability and sync behavior.

A library is designed to use one storage backend. iCloud folder storage is not the same as CloudKit synchronization.

## Import and export

Import distinguishes copying a file into a library from linking to an external file. A linked file may be written back to its original location and needs ongoing permission. Export is designed to preserve Markdown source rather than silently rewriting it.

## Before relying on sync

- Confirm the correct Apple account is signed in.
- Wait for sync status to settle before switching devices for important work.
- Keep an independent export/backup for critical documents until recovery is proven in the released app.
- If a conflict appears, preserve both versions until reviewed.

## Availability notice

This guide records intended behavior from the design baseline. It does not establish that a downloadable app exists or that any workflow has passed acceptance testing.
