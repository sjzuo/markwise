# Documentation Standards

**Status:** Accepted for the documentation migration  
**Scope:** All Markdown documentation in this repository

## 1. Source-of-truth rules

- The latest reviewed document linked from `docs/README.md` is authoritative for its topic.
- Until a topic has been migrated and reviewed, the original v1.1.2 development document remains its design source.
- Archived documents are immutable historical references, not current requirements.
- Code and automated tests are evidence of implementation. Design prose alone is not.
- If code behavior conflicts with an accepted specification, record the discrepancy; do not silently rewrite either side.

## 2. Required status and evidence

Every substantive document should include a short metadata block near the top:

| Field | Meaning |
|---|---|
| Status | Draft, Proposed, Accepted, Implemented, Verified, Deprecated, or Archived |
| Owner | Responsible role or team; use “TBD” if unassigned |
| Last reviewed | ISO date (YYYY-MM-DD), or “Not reviewed” |
| Source | Original document/section, ADR, code path, or external standard |

Use precise language:
- **Must / MUST**: mandatory requirement.
- **Should / SHOULD**: recommended default with justified exceptions.
- **May / MAY**: optional behavior.
- **TBD**: decision or detail not yet supplied.
- **Needs verification**: claim requiring code, platform, device, or test evidence.

Do not turn assumptions into facts. Distinguish “planned”, “designed”, “implemented”, and “verified”.

## 3. File and directory naming

- Use lowercase kebab-case English filenames, for example `cloudkit-sync.md`.
- Use descriptive names; avoid version numbers in active document filenames.
- Put historical snapshots under `archive/`.
- Use numbered directories only for the top-level information architecture.
- Use `README.md` as the index for each documentation area.

## 4. Document structure

Prefer this order where applicable:

1. Title and metadata
2. Purpose and scope
3. Definitions and assumptions
4. Normative requirements or decisions
5. Behavior, flows, and edge cases
6. Failure modes and recovery
7. Security, privacy, and accessibility implications
8. Validation and acceptance criteria
9. Open questions
10. References and source mapping

Do not force irrelevant sections into short documents.

## 5. Architecture Decision Records

Create an ADR for a decision that materially affects system boundaries, data ownership, persistence, synchronization, public interfaces, security, or long-term maintainability.

- Number ADRs sequentially: `ADR-001`, `ADR-002`, etc.
- Do not renumber accepted records.
- Use the template in [adr/000-template.md](adr/000-template.md).
- Accepted decisions are immutable in intent; later changes create a new ADR that supersedes the old one.
- Keep the ADR index current.

## 6. Cross-links and references

- Prefer relative links within the repository.
- Link to the canonical document, not a copied excerpt.
- Cite the original v1.1.2 section during migration.
- For platform/API behavior, link to official documentation and record the platform/version assumptions.
- Avoid links to ephemeral branches where a stable path exists.

## 7. Tables, diagrams, and code

- Use tables for compact comparisons, not long prose.
- Label diagrams with boundaries, ownership, and data direction.
- Code snippets must identify language and whether they are illustrative, pseudocode, or production-ready.
- Do not imply a snippet compiles unless it has been built and tested.

## 8. Review checklist

- [ ] Scope and owner are clear.
- [ ] Status accurately reflects evidence.
- [ ] Requirements are testable and unambiguous.
- [ ] Assumptions and unresolved questions are visible.
- [ ] Links and source mappings work.
- [ ] Related ADRs and documents are cross-linked.
- [ ] No planned feature is described as shipped without evidence.
