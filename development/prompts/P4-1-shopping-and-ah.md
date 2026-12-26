# P4-1 — Shopping And Ah

Target: v0.7.0 (do not bump version merely for this task). Prerequisite: P3-4. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-031: Improve gear shopping lists.
- FGK-032: Verify Auctionator compatibility.
- FGK-033: Improve native auction house favorites.

## Scope and acceptance criteria
Audit shopping lists, Auctionator and native favorites. Never issue competing AH requests when Auctionator owns the stream; use verified item keys and explicit user actions. Test unavailable addon and AH cases; no purchases.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P4-1-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P4-1.
