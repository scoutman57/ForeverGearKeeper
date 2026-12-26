# P2-1 — Inventory

Target: v0.5.0 (do not bump version merely for this task). Prerequisite: P1-3. Review dependency completion report(s) and owner acceptance where applicable.

## Assigned checklist items
- FGK-017: Improve inventory scanning across bags, bank and equipment.
- FGK-018: Improve mail attachment inventory tracking.
- FGK-019: Investigate account-wide and alternate-character inventory.

## Scope and acceptance criteria
Verify bags, equipped items, open bank and cached closed bank behavior. Track loaded mail attachments read-only. Investigate account-wide/alt data as a design question first; do not implement unsupported APIs or change per-character persistence without approval. Distinguish live, cached and unknown counts.

## Verification and completion
Follow AGENTS.md. Inspect current implementations first; avoid reimplementing working features. Provide reproducible evidence for each assigned checklist item, including unchanged behavior and failure paths. For any client-only behavior, provide exact manual test steps, expected result and mark pending owner verification. If API/data is not verified, document the limitation rather than inventing behavior. Run available syntax and regression checks, inspect `git diff --check`, and record results. No unrelated changes, no publication or live destructive tests.

Save the report to `development/reports/P2-1-completion-report.md` using development/REPORT_TEMPLATE.md. Update only verified checklist items and applicable changelog entries. Commit implementation and report separately per AGENTS.md; push only if requested. Stop after P2-1.
