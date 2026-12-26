# P1-2 — Equipment Manager

Target: v0.4.0 (do not bump version merely for this task). Prerequisite: P1-1. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-012: Improve Add to Gear Set functionality.
- FGK-013: Verify native equipment manager integration.

## Scope and acceptance criteria
Inspect actual WoW Forever equipment manager API availability before use. Support explicit Add to Gear Set actions only; distinguish internal categories from native loadouts. Never auto-equip or overwrite existing native sets; handle missing APIs and unresolved item identities.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P1-2-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P1-2.
