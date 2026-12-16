# Security and Privacy

**Status:** Proposed · Requires product and legal review  
**Source:** v1.1.2 §1.2, §3.4, §6.4, §7 M4.6. The baseline mentions safe URL schemes, restricted HTML rendering, file bookmarks, and an App Store privacy manifest, but not a complete privacy policy or data inventory.

## Objectives

- Protect document content and user-authorized file access.
- Explain local and cloud storage behavior.
- Reject unsafe URL schemes and unsupported embedded HTML.
- Preserve user data when permissions, network, or storage fail.
- Minimize diagnostics and never include document bodies in routine logs.

## Proposed data inventory (must be confirmed)

| Data | Purpose | Proposed handling | Decision |
|---|---|---|---|
| Markdown body/title | User content | Selected library backend | Confirm encryption/backup |
| Library/folder metadata | Organization | Local persistence; CloudKit if selected | Confirm sync scope |
| Search index | Search | Derived locally | Confirm lifecycle/deletion |
| Security-scoped bookmarks | File access | Store only as needed; handle stale/revoked access | Confirm platform lifecycle |
| Diagnostics | Reliability | Minimal and consent-based by default | Decide collection/retention |
| Sync metadata | CloudKit operation | Platform services | Document account dependency |

This is a proposal, not a claim that Markwise currently collects or transmits these data.

## Required controls

### File and URL access
- Allow external links only for http, https, and mailto. Reject javascript, file, and data schemes.
- Do not render arbitrary Markdown HTML in V1. If later enabled, define an allowlist and sanitization tests first.
- Do not expose unrestricted file URLs to WebView. Use a narrow custom scheme and validate every asset path.
- Handle stale bookmarks, revoked permissions, moved folders, and cross-device bookmark invalidity.

### Persistence and synchronization
- Document exact platform data-protection and CloudKit configuration after implementation review.
- Do not log document bodies, filenames, absolute paths, bookmark bytes, or account identifiers by default.
- Protect conflict copies and autosave snapshots like primary documents.
- Define deletion across primary data, indexes, trash metadata, and recovery copies.

### Dependencies and build integrity
- Pin dependency versions and commit lockfiles.
- Review licenses and security advisories before adding dependencies.
- Generate an SBOM with free tooling if practical.
- Never store signing credentials, API keys, or provisioning secrets in the repository.

## Disclosures required before release

Decide whether analytics/crash reports/telemetry are collected; what leaves the device beyond selected CloudKit sync and explicit exports; CloudKit scope and account behavior; retention/deletion; third-party SDK processing; and App Store privacy labels/manifests based on actual code.

Do not claim “no data collection” until implementation, dependencies, and platform declarations have been audited.

## Free-tool policy

Prefer Apple privacy-manifest tooling, Xcode inspection, local static analysis, and free/open-source dependency auditing. No paid analytics, crash-reporting, vulnerability-scanning, or compliance SaaS is required. Optional services require explicit cost and privacy review.

## Release gate

A named reviewer must approve the data inventory, permission copy, disclosures, deletion behavior, dependency list, and platform privacy declarations. This is not a legal privacy policy.
