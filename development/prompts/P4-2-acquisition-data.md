# P4-2 — Acquisition Data

Target: v0.7.0 (do not bump version merely for this task). Prerequisite: P4-1. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-034: Track estimated acquisition costs.
- FGK-035: Identify gear acquisition sources and alternatives.

## Scope and acceptance criteria
Track prices with source, timestamp and missing-value handling. Distinguish estimates from actual costs; verify drop/vendor/quest alternatives and availability. Do not fabricate prices or acquisition sources.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P4-2-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P4-2.
