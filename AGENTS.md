# ForeverGearKeeper — Codex development instructions

## Before work
Read this file, PROJECT_PLAN.md, AGENT_PROMPTS.md, ROADMAP.md, CHANGELOG.md, the assigned milestone prompt, and available dependency reports. Inspect the addon code and `source/ForeverGearKeeper.toc`. Run `git status --short`, `git branch --show-current`, `git rev-parse HEAD`, and inspect recent history. Never discard unrelated changes. Stop and report blockers if they prevent scoped work. Execute only the assigned milestone; no next milestone without owner direction.

## Repository layout
- Keep runtime Lua, the TOC and assets under `source/`. Preserve their relative paths when installing or packaging the addon as `ForeverGearKeeper/`.
- Keep documentation at the root or in `development/`, and tests in `development/tests/`.
- Reserve `scripts/` for build and packaging tools, `.github/workflows/` for GitHub Actions and the Git-ignored `dist/` for generated release artifacts.

## Non-negotiable rules
- Target WoW Forever, not assumed retail WoW APIs. Verify client/API availability; guard optional calls and unknown item state. Preserve TOC load order and interface metadata unless specifically authorized.
- Never automatically sell, destroy, disenchant, trade, auction, purchase, or equip items. No destructive live tests. No insecure global API overrides. Respect combat restrictions and existing lock ownership; never misrepresent FGK policy as an actual lock. FGK must never call `C_Item.LockItem` or `C_Item.UnlockItem`: a client-locked item cannot be moved, equipped, banked or switched by an equipment set. Never parent a frame to an item button. Only `Guard.lua` may place a frame over an item, only while a merchant is open or the Disenchant cursor is active, and it must let left clicks and drags through at a merchant.
- Lock icon bottom-left; bottom-right reserved for stack count. Actual locks, recommendations and review status are independent. Do not restore removed Cached: or FGK policy: tooltip lines.
- Gear categories may be created for the class, but assignment is manual; recommendations do not auto-assign. Native equipment manager actions are explicit and must not overwrite saved loadouts without authorization.
- Preserve SavedVariables, GUID-based assignments, overrides and settings across migration. Distinguish live/cached/unknown inventory internally. Mail scanning is read-only.
- Keep compatibility with Baganator, Syndicator and Auctionator; no competing AH requests when Auctionator owns the stream. Optional addons must be optional.
- Do not copy or attribute third-party addon code, including Forever Gear Lock. Independent implementation only. Cite verified game data sources where applicable.
- Keep v0.3.1 for all P0 corrections; later version groups are provisional. Do not tag, publish or upload releases without explicit approval. Every published GitHub release must include an install-ready versioned ZIP and an identical `ForeverGearKeeper.zip`, checksum entries for both filenames, and release notes. Place the validated TOC and required runtime files from `source/` directly under one `ForeverGearKeeper/` root in each ZIP. Keep development documents, tests, Git metadata and SavedVariables out of install ZIPs. Tag-triggered publishing is permitted only for an explicitly owner-authorized version tag; never move existing tags or replace assets without approval.
- Do not commit real SavedVariables, account data, credentials or machine-specific absolute paths. Use synthetic fixtures. Never claim an in-game test was run when it was not.

## Completion protocol
Run applicable syntax checks and regression tests (record tool versions, exact commands, pass/fail counts and omissions). Use mocked client APIs if available; do not modify the live game install. Run `git diff --check` and review the scoped diff. Update PROJECT_PLAN.md only for acceptance criteria supported by evidence; owner live-test/acceptance stays pending until confirmed. Update CHANGELOG.md for runtime changes. Commit scoped implementation/design changes with the milestone ID, then write the report at the prompt's exact path using development/REPORT_TEMPLATE.md. Commit the report and plan status separately; include implementation commit SHA in report, not report's own SHA. If no implementation was needed, say so. Push normally only when explicitly requested; no force pushes, history rewriting or automatic merges. Report final HEAD, push status, blockers and next milestone. Stop after the assigned report.
