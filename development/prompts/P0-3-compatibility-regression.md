# P0-3 — Compatibility Regression

Target: v0.3.1 (do not bump version merely for this task). Prerequisite: P0-2. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-008: Test compatibility without Forever Gear Lock installed.

## Scope and acceptance criteria
Verify from `source/ForeverGearKeeper.toc` and the runtime modules that FGK has no dependency on Forever Gear Lock. Do not copy or attribute its code. Audit optional-addon boundaries, no global destructive API replacement, lock handling during combat/AH, and existing category/recommendation/inventory behavior. Run static and mocked regressions; document the manual client matrix with Forever Gear Lock absent. Do not install/remove addons yourself.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P0-3-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P0-3.
