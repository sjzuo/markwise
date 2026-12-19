# Build and Release

**Status:** Active development · Xcode 27 / macOS 27 / iOS 27 build pipeline configured  
**Source:** v1.1.2 §4.1, §7 M1/M4, §6.4.

## Project layout

- Xcode project: `MarkwiseApp/Markwise/Markwise.xcodeproj`
- Shared domain package: `Packages/MarkwiseCore`
- Self-contained editor package: `Packages/MarkwiseEditor`
- H5 source: `Packages/MarkwiseEditor/Editor`
- Vite output / SwiftPM resources: `Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist`

The editor Package owns the H5 source, npm dependencies, build configuration, bridge tests, native WKWebView host, JSBridge, session layer and compiled web resources. The App consumes the public `MarkwiseEditorView` entry point.

## Local build workflow

Requirements: Xcode 27.0, macOS 27 SDK, iOS 27 SDK, and Node.js 22.

From the repository root:

```sh
cd Packages/MarkwiseEditor
npm ci --no-audit --no-fund
npm run build
npm run test:bridge
cd ../..
swift test --package-path Packages/MarkwiseCore
swift test --package-path Packages/MarkwiseEditor
xcodebuild -list -project MarkwiseApp/Markwise/Markwise.xcodeproj
xcodebuild -project MarkwiseApp/Markwise/Markwise.xcodeproj \
  -scheme Markwise -configuration Debug \
  -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project MarkwiseApp/Markwise/Markwise.xcodeproj \
  -scheme Markwise -configuration Debug \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Run the H5 build before building the Swift Package/App. Vite writes the production bundle into `Resources/editor-dist`; SwiftPM copies that directory into the Package resource bundle, and the runtime loads it through `Bundle.module`. The tracked `.gitkeep` only preserves the resource directory in a clean checkout; it is not a usable editor build. Run `npm ci && npm run build` before building the Swift Package/App.

The `ValidateEditorResourcesPlugin` build command validates that `index.html` exists and is non-empty. Its dependency graph must remain incremental-safe: it declares both the `editor-dist` directory and `index.html` as inputs, so entry-point addition/removal and content changes (including truncation to zero bytes) invalidate the validation command. It writes its success stamp only under `context.pluginWorkDirectory`, never under `Resources/editor-dist`; the stamp must not be copied into the Package or App resource bundle. Do not remove the declared inputs or output: a build command with empty input/output lists can be skipped during incremental builds and allow a broken App Bundle to be reported as a successful build.

A clean checkout containing only `.gitkeep` is expected to fail until H5 assets are built. Required regression sequence on both macOS and iOS Simulator: successful build; repeat unchanged build; delete `index.html` and rebuild incrementally (must fail); restore and rebuild (must pass); truncate `index.html` to zero bytes and rebuild incrementally (must fail); restore and rebuild (must pass). Also verify the success stamp is absent from Package and App bundles and compare the packaged H5 entry-point/assets checksums with the source output. These full Markwise package and Xcode paths require device-hosted regression verification; source-level configuration alone is not proof that the behavior passes.

CI performs the same order: install the lockfile-pinned Node dependencies with `npm ci`, type-check/build H5, run JSBridge tests, run both Swift Package test suites, then build macOS and iOS apps and verify that both app products contain `editor-dist/index.html`.

## Build constraints

The editor uses Vite + TypeScript + CodeMirror 6, relative asset paths for offline file loading, and no React/Vue/Svelte runtime. Output size and file-count budgets remain subject to the product's delivery requirements and must be measured against the actual production output.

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
