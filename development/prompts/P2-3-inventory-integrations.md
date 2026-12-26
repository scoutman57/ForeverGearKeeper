# P2-3 — Inventory Integrations

Target: v0.5.0 (do not bump version merely for this task). Prerequisite: P2-2. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-023: Verify Baganator and Syndicator interoperability.

## Scope and acceptance criteria
Verify optional Baganator/Syndicator behavior using available supported APIs; absence or version mismatch must degrade safely. Test pooled buttons, stale markers, identity resolution and stack counts.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P2-3-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P2-3.
