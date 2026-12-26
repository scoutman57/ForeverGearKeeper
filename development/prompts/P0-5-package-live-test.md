# P0-5 — Package Live Test

Target: v0.3.1 (do not bump version merely for this task). Prerequisite: P0-4. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-009: Package and test on the real account.

## Scope and acceptance criteria
Use the P0-4 packaging script to build an installable v0.3.1 ZIP containing a single ForeverGearKeeper folder, TOC and only required runtime files/assets. Verify TOC load order, version and archive layout. Provide owner test checklist and exact installation/rollback instructions including SavedVariables backup. No automatic client installation. After owner live-test acceptance and explicit publication approval, check the version tag and release state, then use the approved workflow to publish the ZIP and checksum to GitHub Releases. Verify the actual downloadable assets and record their URLs and checksum. If approval is absent, leave publication pending; do not create or move tags or overwrite existing assets. Owner performs real-account tests; do not mark live acceptance until results are provided.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no unapproved publication or live destructive tests.

Save the report to `development/reports/P0-5-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P0-5.
