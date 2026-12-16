# Engineering and Documentation Reports

Use this directory for evidence-based reports that should not be embedded in normative specifications.

Suggested report types:

- Repository and documentation audits
- Platform/API feasibility spikes
- Performance benchmarks
- Synchronization and conflict tests
- Migration and recovery tests
- Security and privacy reviews
- Release readiness reports

## Naming

Use `YYYY-MM-DD-topic.md` for dated reports, for example `2026-12-16-cloudkit-spike.md`.

## Evidence requirements

A report should state:
- Objective and scope
- App/build revision and source commit
- Device, OS, and environment
- Method, sample size, and test data
- Expected result and observed result
- Logs or reproducible evidence
- Limitations, conclusion, and follow-up actions

Never fabricate benchmark results. If no experiment has run, record a plan or open question rather than a report claiming success.
