# P2-2 — Protection

Target: v0.5.0 (do not bump version merely for this task). Prerequisite: P2-1. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-020: Verify persistent GUID-based item locks.
- FGK-021: Test selling, auctioning, trading and disenchanting protection.
- FGK-022: Improve duplicate gear and replacement detection.

## Scope and acceptance criteria
Audit GUID identity, explicit overrides, duplicate copies, replacement detection and lock lifecycle. Create non-destructive client test matrix for vendor, AH, trade and disenchant, with advisory/active modes, combat and unknown ownership. Never sell, destroy, disenchant or trade in tests. Do not promise protection where the client cannot enforce it.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P2-2-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P2-2.
