# P3-3 — Quest And Retention

Target: v0.6.0 (do not bump version merely for this task). Prerequisite: P3-2. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-028: Investigate completed quests and unavailable quest rewards.
- FGK-029: Separate gear upgrades from items safe to sell.

## Scope and acceptance criteria
Investigate supported quest completion APIs and unavailable rewards; distinguish unknown from unavailable. Separate upgrade, retention, review and explicit vendor approval. Never automatically sell or discard.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P3-3-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P3-3.
