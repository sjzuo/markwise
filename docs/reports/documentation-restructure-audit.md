# Documentation Restructure Audit

**Status:** Review in progress · Not a merge approval  
**Branch:** `docs/restructure`  
**Base:** `main`  
**Scope:** Documentation-only restructure and migration.

## Repository comparison

The GitHub compare operation reported the working branch ahead of `main` and not behind it. The initial phase-six comparison showed 61 commits ahead, 0 behind, with 43 changed paths and no deletions. Additional audit corrections and ADR extraction commits were added afterward; re-run the compare before any merge.

The original v1.1.2 source file was fetched from both `main` and `docs/restructure`. Its Git blob SHA was identical on both refs (`c3e9baecc6ce63386120829b76bf9b961c69d9fc`), confirming that this source document was not edited by the restructure.

## Completed audit corrections

- Clarified that original versioned source files remain at the repository root; the archive directory currently holds indexes/migration notes, not relocated source snapshots.
- Extracted source ADR-01 through ADR-13 into 13 normalized individual ADR records.
- Preserved source IDs in each normalized record and marked every record Proposed, not Accepted or Implemented.
- Updated the ADR index and documentation hub to reflect the migration.

## Cross-check findings

- The source baseline remains v1.1.2; migrated topic documents are Draft/Proposed and must not be mistaken for implementation evidence.
- The single WYSIWYG editing presentation is preserved in ADR-013 and the editor/product documentation.
- SwiftData/CloudKit API boundaries, search excerpt versus full-text coverage, file coordination, and conflict recovery remain explicitly qualified as design decisions or verification work.
- Performance budgets remain targets, not measured results.
- Privacy inventory and disclosures remain subject to product/legal review.
- Build, CI/CD, signing, notarization, and distribution are proposals; no application target or release pipeline has been verified.
- Test plans and user guides are specifications/drafts; no test execution or shipped user workflow is claimed.

## Remaining verification before merge

1. Run a complete relative-link check across all Markdown files on the branch.
2. Verify the exact filenames and byte-for-byte hashes of every historical source version (v1.0, v1.1, v1.1.1, v1.1.2) on both refs. Only v1.1.2 has been hash-compared in this audit.
3. Review all 13 normalized ADR records against the complete source table and obtain project-owner decisions where needed.
4. Resolve or explicitly accept outstanding technical questions, especially SwiftData event observability and full-text search coverage.
5. Re-run branch comparison and inspect the final changed-file list.
6. Obtain explicit authorization before creating a PR or merging to `main`.

## Merge recommendation

**Do not merge yet.** The source v1.1.2 integrity check passed, but the full historical-version hash check and repository-wide link validation remain outstanding. ADR records are extracted but are still Proposed pending owner review.
