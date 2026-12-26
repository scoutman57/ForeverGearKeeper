# P0-1 — Tooltip Advisory

Target: v0.3.1 (do not bump version merely for this task). Prerequisite: None. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-001: Remove the Cached: tooltip line.
- FGK-002: Remove the FGK policy: tooltip line.
- FGK-003: Rename Preview mode to Advisory, preserving existing settings.

## Scope and acceptance criteria
Remove exactly the two unwanted tooltip lines from `source/Protection.lua` and retain actual lock status, review, recommendations, categories, and inventory lines. Audit `source/Core.lua`, `source/Locks.lua` and related UI for user-facing Preview terminology. Display Advisory while accepting legacy preview values and preserving behavior. Do not rename internal keys unless necessary. If changed, test migration. Verify both legacy and fresh settings, all tooltip branches, and no other text changes.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P0-1-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P0-1.
