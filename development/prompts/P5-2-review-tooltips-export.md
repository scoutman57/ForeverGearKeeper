# P5-2 — Review Tooltips Export

Target: v0.8.0 (do not bump version merely for this task). Prerequisite: P5-1. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-039: Improve review queue and bulk review workflows.
- FGK-040: Add configurable tooltip sections.
- FGK-041: Improve inventory and gear-set exports.

## Scope and acceptance criteria
Make review actions explicit and reversible where practical, no bulk destructive actions. Add optional tooltip controls without resurrecting removed lines by default. Verify export data, categories and privacy; avoid exporting secrets or account identifiers.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P5-2-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P5-2.
