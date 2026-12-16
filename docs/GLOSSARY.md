# Markwise Glossary

**Status:** Draft  
**Owner:** TBD  
**Last reviewed:** Not reviewed  
**Source:** Markwise v1.1.2 development document; terms to be reconciled during migration

| Term | Meaning |
|---|---|
| ADR | Architecture Decision Record; a durable record of a significant technical decision and its rationale. |
| CloudKit | Apple's cloud framework used by the design for cross-device data synchronization. Exact persistence integration requires validation. |
| CodeMirror 6 (CM6) | The web-based code editor framework selected in the current design baseline. |
| Conflict shadow document | A separate preserved copy of conflicting content, intended to prevent silent data loss. |
| Diff3 | Three-way text merge using a common base and two changed versions. |
| Document | A Markdown writing unit in the Markwise product model. |
| External file | A Markdown file managed outside the app's internal document store or linked from a file-backed library. |
| File-backed library | A library whose Markdown files on disk are the source of truth, according to ADR-12 in v1.1.2. |
| Inbox | The fallback destination described for documents whose parent folder is removed during a concurrent structural change. |
| JSBridge | The message protocol between the native application layer and the embedded web editor. |
| Library | A logical collection of documents, folders, and associated metadata. |
| MVP | Minimum Viable Product; the smallest planned product scope intended for initial delivery. |
| SwiftData | Apple's persistence framework used in the current native-layer design. |
| WKWebView | Apple's web view component used to host the embedded editor on Apple platforms. |

## Maintenance

Add terms when they appear in more than one document or have a product-specific meaning. Keep definitions concise and link to the normative design document where behavior is specified.
