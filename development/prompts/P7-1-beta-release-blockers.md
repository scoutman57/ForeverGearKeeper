# P7-1 — Beta Release Blockers

Target: v1.0.0 (do not bump version merely for this task). Prerequisite: P6-2. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-047: Complete real-account beta testing.
- FGK-048: Resolve release-blocking defects.

## Scope and acceptance criteria
Review owner-provided live beta evidence, fix scoped release blockers and rerun regression tests. Keep unverified or failed tests open. Do not declare stable until owner accepts.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P7-1-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P7-1.
