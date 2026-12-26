# P3-4 — Additional Classes

Target: v0.6.0 (do not bump version merely for this task). Prerequisite: P3-3. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-030: Expand support to additional classes.

## Scope and acceptance criteria
Design extensible class/spec profiles and verify data/API sources. Implement only classes with verified data and owner-approved scope; otherwise record a design and blockers. Preserve existing Druid behavior.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P3-4-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P3-4.
