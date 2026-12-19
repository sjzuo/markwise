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

The `ValidateEditorResourcesPlugin` validates `index.html` in two stages. During plugin planning it reads the file metadata and throws an actionable diagnostic if the entry point is missing or empty, before SwiftPM can fail with a generic missing-input error. Its build command then declares both the `editor-dist` directory and `index.html` as inputs so changes to the H5 output invalidate the command. The command's incremental stamp is a comment-only generated `.swift` file under `context.pluginWorkDirectory`; SwiftPM compiles it as source rather than copying it into the Package or App resource bundle. The stamp is not runtime code and must never appear as a resource.

A clean checkout containing only `.gitkeep` is expected to fail until H5 assets are built. Required regression sequence on both macOS and iOS Simulator: successful build; repeat unchanged build; delete `index.html` and rebuild incrementally (must fail with the actionable H5/npm diagnostic); restore and rebuild (must pass); truncate `index.html` to zero bytes and rebuild incrementally (must fail with the same diagnostic); restore and rebuild (must pass); modify non-empty H5 content and verify the validation command is invalidated. Also verify the generated Swift stamp is absent from Package and App resource bundles and compare packaged H5 entry-point/assets checksums with the source output. These full Markwise package and Xcode paths require device-hosted regression verification; source-level configuration alone is not proof that the behavior passes.

A failed `xcodebuild` may leave the last successful product under the same DerivedData `Build/Products` directory. A nonzero build exit status means those products are stale and must not be packaged or distributed. Release/build automation must gate artifact use on the current build's successful exit status; cleanup behavior should be separately tested if a workflow intends to reuse product directories after failures.

CI performs the same order: install the lockfile-pinned Node dependencies with `npm ci`, type-check/build H5, run JSBridge tests, run both Swift Package test suites, then build macOS and iOS apps and verify that both app products contain `editor-dist/index.html`.

## Isolated App build and artifact verification

Use `scripts/build-and-verify-app.sh` from the repository root after building the Editor H5 resources. It accepts `macos` or `ios-simulator` and builds the `Markwise` scheme with code signing disabled. The macOS product is read from `Build/Products/Debug/`, while the iOS Simulator product is read from `Build/Products/Debug-iphonesimulator/`; these platform-specific Xcode product directories must not be conflated.

Each invocation uses a fresh temporary DerivedData directory, so a failed build cannot accidentally reuse a previous successful product. The script publishes an App only after `xcodebuild` exits successfully, the App product exists, the packaged `editor-dist/index.html` is non-empty, and the complete packaged `editor-dist` directory matches the source output. It also records the source and packaged entry-point SHA-256 values and the build log.

Artifacts are written to unique run directories under `build/local-app-artifacts/` (ignored by Git). Build logs are retained under that directory's `logs/` subdirectory. Set `MARKWISE_ARTIFACTS_DIR` to choose another local output root. A failed run may leave its log and an empty run directory, but it never publishes an App artifact. Do not distribute an artifact unless the script reports verification passed for that exact run.

Examples:

```sh
bash scripts/build-and-verify-app.sh macos
bash scripts/build-and-verify-app.sh ios-simulator
```

This wrapper is a local build-and-artifact gate, not a substitute for device testing, UI review, signing, notarization, or release acceptance. Its behavior must be verified on a Mac with Xcode 27 before treating P2-03 as closed.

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
