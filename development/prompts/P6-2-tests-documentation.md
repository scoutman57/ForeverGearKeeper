# P6-2 — Tests Documentation

Target: v0.9.0 (do not bump version merely for this task). Prerequisite: P6-1. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-044: Develop regression and Lua syntax tests.
- FGK-045: Test addon compatibility and failure handling.
- FGK-046: Complete documentation and installation instructions.

## Scope and acceptance criteria
Add repeatable Lua syntax checks for `source/` and mocked regression tests under `development/tests/` for the supported runtime, optional addons and failure handling. Document installation from a release ZIP or from `source/` in a repository checkout, commands, modes, limitations, testing and recovery. No claims of live test success without owner evidence.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P6-2-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P6-2.
