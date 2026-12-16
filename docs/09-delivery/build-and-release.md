# Build and Release

**Status:** Proposed · No application target or release pipeline verified  
**Source:** v1.1.2 §4.1, §7 M1/M4, §6.4.

## Build outputs

The design proposes native iOS/iPadOS/macOS targets and a Vite + TypeScript CodeMirror 6 editor bundle copied into app resources. The editor output should target Safari 17, use relative paths for offline loading, avoid React/Vue/Svelte, contain no more than three files, and stay within 450KB gzip.

These are proposed constraints; no application source project or build output has been verified in this repository.

## Local build workflow (free tools)

1. Install compatible Xcode from Apple and Node.js LTS.
2. Install JS dependencies from the committed lockfile.
3. Run formatting, lint, type-check, and editor unit tests.
4. Build the editor bundle in production mode.
5. Check output file count, relative paths, and gzip size.
6. Build and test native targets in Xcode.
7. Run platform UI and integration test plans.
8. Archive only after required gates pass.

Exact commands must be updated to match actual project manifests and schemes; these steps are not executable until those files exist.

## Versioning proposal

Use semantic versioning for the public app version where appropriate and a monotonically increasing platform build number. Tag each release candidate with source commit SHA and retain artifact checksums.

Release notes should cover user-visible changes, migrations, known issues, and data/sync compatibility.

## Signing and distribution

- Local development builds can use Xcode and available signing configuration.
- App Store distribution, TestFlight, and Developer ID notarization require Apple account/program capabilities that may incur fees; they are not assumed free.
- Never commit certificates, private keys, provisioning profiles, or notarization credentials.
- Without distribution credentials, continue local builds and mark public distribution blocked.

## Release checklist

- [ ] Release build and P0/P1 tests pass.
- [ ] Migration tested from previous supported schema.
- [ ] Offline and CloudKit-unavailable behavior tested.
- [ ] Import/export and recovery tests pass.
- [ ] Privacy inventory and store disclosures reviewed against implementation.
- [ ] Accessibility and device review completed.
- [ ] Version/build number and release notes finalized.
- [ ] Signing/notarization status recorded; no credential committed.
- [ ] Rollback and user-data recovery plan reviewed.
- [ ] Artifacts and checksums retained.

## Rollback

A binary rollback may not reverse a persistent data migration. Each schema migration needs a tested forward-recovery plan and backup/recovery strategy. If sync or data integrity is at risk, pause rollout, preserve evidence without collecting document content, and prioritize a safe corrective release.
