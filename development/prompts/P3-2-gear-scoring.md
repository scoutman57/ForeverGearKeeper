# P3-2 — Gear Scoring

Target: v0.6.0 (do not bump version merely for this task). Prerequisite: P3-1. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-026: Improve specialization-specific stat scoring.
- FGK-027: Identify resistance, utility and encounter-specific gear.

## Scope and acceptance criteria
Audit specialization scoring and non-stat utility/resistance/encounter items. Handle missing stats, item effects, set bonuses and uncertain comparisons without treating low scores as approval to sell. Test representative Druid roles.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P3-2-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P3-2.
