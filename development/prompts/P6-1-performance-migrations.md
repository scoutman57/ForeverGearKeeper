# P6-1 — Performance Migrations

Target: v0.9.0 (do not bump version merely for this task). Prerequisite: P5-2. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-042: Audit performance and event handling.
- FGK-043: Validate SavedVariables migrations.

## Scope and acceptance criteria
Audit event registration, timers, expensive scanning and UI refresh. Verify migration from existing SavedVariables using sanitized fixtures, preserving overrides and assignments. Record client performance limitations and rollback.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P6-1-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P6-1.
