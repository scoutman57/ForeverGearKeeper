# P3-1 — Bis Data

Target: v0.6.0 (do not bump version merely for this task). Prerequisite: P2-3. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-024: Expand verified WoW Forever BiS datasets.
- FGK-025: Support pre-raid and raid-phase gear recommendations.

## Scope and acceptance criteria
Use verified WoW Forever item IDs, class/spec and phase availability; record source provenance and uncertainty. Do not assume retail or other classic server data applies. Keep current Druid data and distinguish pre-raid vs phase/raid lists.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P3-1-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P3-1.
