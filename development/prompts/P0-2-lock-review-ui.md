# P0-2 — Lock Review Ui

Target: v0.3.1 (do not bump version merely for this task). Prerequisites: P0-0 and P0-1. Review dependency completion reports and owner acceptance where applicable.

## Assigned checklist items
- FGK-004: Verify Locked: Yes/No, colors and lock ownership.
- FGK-005: Verify lock icon remains bottom-left.
- FGK-006: Verify Needs Review is independent of lock status.
- FGK-007: Verify minimap button and administrative panel.

## Scope and acceptance criteria
Under `source/`, audit `Locks.lua`, `Protection.lua`, `Baganator.lua`, `Minimap.lua` and relevant code in `Core.lua`. Distinguish verified active native lock state from FGK intent and unknown ownership; do not claim another addon owns a lock. Verify bottom-left icon on default and Baganator buttons, stack count unobstructed, pooled buttons clear correctly, review state independent, minimap opens the admin panel. Test advisory, protected, unlocked, unknown and stale GUID cases.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P0-2-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P0-2.
