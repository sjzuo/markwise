# CI/CD Proposal (Free-First)

**Status:** Proposed · Not configured  
**Cost rule:** Required checks must run locally at no cost. Hosted CI is optional and must stay within a confirmed free allowance.

## Goals

Automate deterministic checks without a paid SaaS subscription: formatting, lint, type checks, unit tests, bundle limits, and documentation links. Native Apple builds remain runnable locally in Xcode.

## Recommended approach

### Required local checks
- Swift formatting/linting using free tools or Xcode build settings.
- Swift tests via xcodebuild test once schemes exist.
- TypeScript formatting, lint, type-check, tests, production build using project scripts.
- Lockfile consistency and dependency license review.
- Markdown lint and relative-link validation.
- Editor bundle file-count and gzip-size budget.

### Optional GitHub Actions

GitHub Actions may run lightweight Linux jobs if the repository's current plan and allowance make them free. Do not assume hosted macOS runners are free; verify current billing terms before enabling them.

A self-hosted Mac runner avoids hosted macOS runner charges but uses local hardware, needs maintenance, and must be secured. Never run untrusted pull-request code with signing secrets on a self-hosted runner.

## Pipeline stages

| Stage | Trigger | Checks | Requirement |
|---|---|---|---|
| Docs | PR / push | Markdown lint, links, headings | Required |
| Web editor | PR / push | Install lockfile, lint, type-check, tests, build, size budget | Required once source exists |
| Native | Local or trusted Mac runner | Xcode build, unit/UI tests | Required before release |
| Integration | Scheduled/manual | File IO, CloudKit, recovery, migration, devices | Required before release |
| Release | Protected tag/manual approval | Archive, signing, notarization, checksums | Conditional on credentials |

## Security

- No secrets in pull-request jobs.
- Pin third-party actions to immutable commit SHAs.
- Grant minimum GITHUB_TOKEN permissions.
- Do not expose self-hosted runners to untrusted forks or external contributions.
- Keep signing/notarization secrets outside source control and in protected release contexts.
- Review dependency and action updates.

## Adoption

1. Add local scripts and document versions.
2. Add docs-only checks first.
3. Add editor CI when editor source and lockfile exist.
4. Add native CI after choosing a Mac runner strategy and verifying cost.
5. Add release automation only after signing and privacy decisions.

No paid CI, device farm, test management, observability, or artifact SaaS is required. Local checks remain the fallback if free quotas or terms change.
