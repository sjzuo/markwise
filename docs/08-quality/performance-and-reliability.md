# Performance and Reliability

**Status:** Proposed targets · Not measured  
**Source:** v1.1.2 §6.1–6.2, §7 M0/M4, DoD.

## Performance budgets

These are inherited design targets, not measured results or release guarantees.

| Metric | Baseline target | Measurement |
|---|---:|---|
| Open 10,000-line / 400KB doc | < 800ms to editable | Release build, physical device |
| Input latency | < 16ms P95 | Input to next rendered frame |
| Scroll | ≥ 55fps | Sustained scroll |
| Memory | < 250MB for 10k-line doc × 2 windows | Peak and steady state |
| Save | < 500ms | Edit commit to durable persistence |
| Editor startup Spike | ≤ 400ms | loadFileURL to editor.ready |
| Outline, 1,000 headings | < 30ms | Parse and dispatch |
| Global search, 1,000 docs | ≤ 150ms | Fixed dataset and index state |
| Initial index, 10,000 files | < 3s | Separate enumeration from content reads |

## Benchmark protocol

1. Use Release configuration; record OS, hardware, power mode, storage state, and build SHA.
2. Run each scenario at least 10 times after warm-up; report median, P95, min/max, and failures.
3. Separate cold and warm starts.
4. Use fixed checked-in fixtures and record hashes.
5. Measure user-perceived completion, not only internal function duration.
6. Compare against a recorded baseline; source proposes ≤10% regression for five document-size tiers.
7. Never compare simulator measurements with physical-device targets.

## Reliability requirements

- On WebView termination, restore from the freshest trusted source; never replace newer in-memory text with stale persisted content.
- Source proposes atomic recovery snapshots every 30 seconds, retaining up to three. Confirm retention and storage impact before implementation.
- On disk-full or permission failure, retain in-memory text, show an unsaved state, and offer retry.
- CloudKit unavailability must not block local editing; sync state must be visible.
- iCloud metadata arrival and file-content availability are separate states.
- Conflicts preserve both versions or a recoverable copy.
- Caches cannot be the only recovery source because the OS may purge them.

## Evidence package

Store each run under docs/reports with test ID, build SHA, hardware/OS, dataset hash, steps, raw measurements, summary statistics, logs/traces, pass/fail, and limitations.

## Open decisions

Reconcile the 500ms save target with the 1s file-library DoD target; define whether memory includes WebKit subprocesses; clarify whether 10,000-file indexing includes full text extraction; choose durable recovery-snapshot storage and retention policy.
