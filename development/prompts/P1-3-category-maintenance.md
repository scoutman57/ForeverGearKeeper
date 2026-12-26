# P1-3 — Category Maintenance

Target: v0.4.0 (do not bump version merely for this task). Prerequisite: P1-2. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-014: Improve category creation, renaming and deletion.
- FGK-015: Detect duplicate and obsolete equipment assignments.
- FGK-016: Improve gear recommendations without automatic assignments.

## Scope and acceptance criteria
Verify create, rename, delete and assignment integrity; preserve valid assignments, flag stale/duplicate identities without destructive cleanup by default. Recommendations remain advisory. Test migration, duplicates and invalid names.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P1-3-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P1-3.
