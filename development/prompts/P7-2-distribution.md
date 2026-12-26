# P7-2 — Distribution

Target: v1.0.0 (do not bump version merely for this task). Prerequisite: P7-1. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-050: Prepare CurseForge distribution.

## Scope and acceptance criteria
Reuse and regression-test the P0-4 packaging workflow. Build versioned GitHub and CurseForge artifacts from `source/` into `dist/`, and prepare the changelog, install instructions and checksums. Validate that archive contents sit directly under one `ForeverGearKeeper/` root and that version metadata matches `source/ForeverGearKeeper.toc`. Publication/tag creation requires explicit owner approval; do not upload or tag automatically.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P7-2-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P7-2.
