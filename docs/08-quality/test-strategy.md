# Test Strategy

**Status:** Proposed · Not implemented · Not executed  
**Source:** v1.1.2 §7 M0–M4, §6.2–6.4, §3.4.  
**Tooling:** Free-first; use XCTest/Swift Testing, XCUITest, Vitest/Playwright where appropriate, and local tools. No paid test SaaS is required.

## Purpose

Define how correctness is demonstrated before release. The repository currently contains design documentation rather than an application source tree or test target. Everything here is a plan, not evidence of completed testing.

Principles:
- Treat document text as user data: no silent overwrite, truncation, or loss.
- Separate deterministic automated tests from device-dependent manual validation.
- Record build SHA, environment, steps, expected/actual results, logs, and artifacts.
- “Implemented” and “Verified” require linked evidence.

## Test layers

| Layer | Scope | Free tooling | Exit evidence |
|---|---|---|---|
| Unit | Models, repositories, normalization, diff/merge, indexing | XCTest / Swift Testing; Vitest | Repeatable report |
| Contract | JSBridge envelopes, channels, schemas, timeouts | XCTest + Vitest, shared fixtures | All channels covered |
| Integration | Persistence, file coordination, editor host, import/export | XCTest, temporary directories | Integration report |
| UI | Navigation, editing, accessibility, keyboard and IME | XCUITest; Playwright browser harness | Run report and screenshots |
| System | CloudKit, process termination, disk pressure, external edits | Apple tools and controlled manual tests | Device matrix and recovery evidence |
| Regression | Fixed defects and Markdown fixtures | Local test runner | Regression suite passes |

## Required practices

1. Keep deterministic fixtures in version control; never include private user documents.
2. Include 1KB, 50KB, 400KB, 2MB, 5MB, 10,000-line, and 1,000-heading samples.
3. Add property/fuzz tests for Markdown transforms, diff3 merge, path normalization, and import/export.
4. Test CJK, emoji, combining marks, RTL, CRLF, BOM, UTF-16, and missing trailing newline.
5. For destructive operations, assert both resulting state and recoverability.
6. Test clean stores and migrated stores.

## Release gates

- No open P0/P1 defects.
- Critical data integrity, conflict, recovery, import/export, and migration tests pass.
- M0 blockers T0.1, T0.2, T0.3, T0.5 have recorded evidence before architecture freeze.
- Performance claims use Release builds on named physical devices.
- Accessibility review covers VoiceOver, keyboard navigation, focus order, and Dynamic Type.
- Every failed or skipped test has an owner and disposition.

## Test report template

Record date, tester, commit SHA, app version, build configuration, device/OS, test data, exact steps, expected and actual results, status, logs/screenshots, linked issue, and owner.

## Open decisions

Choose the minimum device matrix, decide whether to maintain a browser harness, define fixture sanitization, and confirm a dedicated CloudKit development container/test-account strategy.
