# P0-1 — Completion report

This report records the layout used for P0-1. P0-0 later moved the runtime files into `source/`. See the [P0-0 completion report](P0-0-completion-report.md) for current verification commands.

- Date: 2026-12-26
- Target version: 0.3.1
- Branch / starting HEAD: `main` / `7f2baea88efcb6edec38ad2d102e2c0e7e80cbc3`
- Prerequisites reviewed: AGENTS.md, PROJECT_PLAN.md, AGENT_PROMPTS.md, ROADMAP.md, CHANGELOG.md, the P0-1 prompt, the TOC and Lua sources. P0-1 has no prerequisite milestone or dependency report.
- Status: implementation and offline verification complete. Owner live test and acceptance pending.

## Scope and decisions

FGK-001 through FGK-003 remove two item tooltip lines and rename the displayed mode to Advisory. The worktree already contained scoped edits for these corrections. The implementation carries them forward and keeps `preview` as the saved value and a legacy command alias. This avoids a SavedVariables migration. Context and Strict keep their existing behavior.

The P0-4 requirements now call for `ForeverGearKeeper-v0.3.1.zip` and an identical `ForeverGearKeeper.zip` on the same GitHub release. The fixed filename supports the permanent latest-release download. Both filenames will have SHA-256 checksum entries. The P0-5 handoff now calls for verification of both downloaded archives. This work changed requirements only. The packaging script, workflow, archives, tags and release are outside this milestone.

## Files changed

- `Protection.lua` removes only the two unwanted tooltip lines and their tooltip-only cache formatting.
- `Core.lua` and `Locks.lua` advertise Advisory in slash help, the Protection manager, mode selection and status. `GearSets.lua` documents the existing persisted value.
- `README.txt`, `TESTING.txt` and `CHANGELOG.md` document the corrections and the legacy alias.
- `development/tests/p0-1.lua` exercises the TOC load order, tooltip callbacks, slash commands and inventory scans with synthetic client fixtures.
- `development/prompts/P0-4-release-packaging.md`, `development/prompts/P0-5-package-live-test.md` and `PROJECT_PLAN.md` record the two-asset requirements and acceptance checks.
- `development/reports/P0-1-completion-report.md` records verification and owner steps.

## Acceptance criteria

| Task ID / criterion | Result | Evidence |
|---|---|---|
| FGK-001 — Remove `Cached:` | Pass offline | The line is absent with open and closed bank and mailbox snapshots. Mocked scans retained counts and snapshot timestamps. |
| FGK-002 — Remove `FGK policy:` | Pass offline | The line is absent for a protected item in Advisory, Context and Strict. Tooltip comparisons against the baseline verified retained text, order, colors and wrapping arguments for the exercised cases. |
| FGK-003 — Rename Preview to Advisory and preserve settings | Pass offline | The default and legacy settings render Advisory. Both slash command forms select the same persisted value. Invalid input gives updated guidance and preserves the current mode. Mocked Strict and Context locks release on return to Advisory, and the pre-existing external lock stays set. |
| Preserve lock, review, gear and inventory behavior | Pass offline | Fixtures cover unlocked, FGK-owned, external and unknown lock states, independent review, ranks, owned estimates, recommended, assigned, saved and unresolved sets, and inventory history. Fresh settings start with an empty assignment table. |
| Keep version 0.3.1 and TOC load order | Pass static | The TOC is byte-identical to the starting revision and all seven listed modules loaded in order under the mock client. |
| WoW Forever live behavior and owner acceptance | Pending | No owner results are available. |
| P0-4 requirements for both release downloads | Pass documentation review | Both filenames, archive equality, checksum entries and the permanent latest-release path are specified. FGK-049 remains open. |

## Verification

Tools: Lua and luac 5.5.1, Git 2.98.0. Exact commands run from the repository root:

```sh
git show 7f2baea:Protection.lua > /tmp/fgk-p0-1-baseline-protection.lua
lua development/tests/p0-1.lua /tmp/fgk-p0-1-baseline-protection.lua
lua development/tests/p0-1.lua
for file in *.lua development/tests/p0-1.lua; do luac -p "$file" || exit; done
git diff --check
git diff --exit-code -- ForeverGearKeeper.toc
git diff --cached --check
git diff HEAD^ HEAD --check
```

- Both final mocked runs passed 20 cases with zero failures. The first baseline comparison passed 17 of 20 before the fixture supplied item stats required to exercise the retained owned-estimate line.
- Syntax checks passed for eight files with zero failures. The scoped diff and whitespace checks passed. Source review found the legacy mode token only in storage, compatibility handling and existing enforcement conditions. The two removed tooltip strings have no runtime producers.
- The mock client exercised direct and parent bag owners, bank and equipment owners, GUID lookup, a linked item, an item-ID fallback, a missing or mismatched link, and a missing native lock API. It exercised GameTooltip and ItemRefTooltip callbacks, as well as direct tooltip output.
- Lua 5.5.1 verifies offline syntax and mock behavior. WoW Forever API availability, live tooltip rendering and third-party addon behavior were outside these runs. No game install, real SavedVariables or destructive action was used. Release builds and automation tests belong to P0-4.

### Owner live checks pending

1. On WoW Forever 1.60.1, back up the current addon and character SavedVariables before testing. Load the v0.3.1 build with an existing saved Preview profile. Run `/fgk lockstatus` and expect Advisory. Confirm the existing manual category assignments, overrides and review decisions still appear. On a profile with fresh FGK settings, expect Advisory by default.
2. Open the character bank and mailbox, wait for the inbox to load, then use `/fgk scan`. Hover a ranked gear item in the bag, bank and equipped slots, and inspect an item link. Close the bank and mailbox and repeat the bag and link checks. Expect no `Cached:` or `FGK policy:` lines. Confirm recommendation and set lines where applicable, retained history and location counts, and separate lock and review entries. The Mail and export/diagnostic views should still carry the snapshot information. Leave attachments in the mailbox.
3. Run `/fgk help` and `/fgk protection` and check that each advertises `advisory`. Run `/fgk lockmode advisory` and `/fgk lockmode preview` and expect Advisory confirmation for both. Reload and verify `/fgk lockstatus` still reports Advisory. With Alt held over a bag item, confirm the FGK lock click overlay stays inactive.
4. Out of combat, select a protected test item and run `/fgk lockmode strict`. Where the native lock API is available, expect `Locked: Yes (FGK)` for a verified item FGK acquires. Return via `/fgk lockmode advisory` and expect that lock to release. If an externally locked copy is present, expect it to remain locked with source Unknown. Expect the review status and categories to remain independent. Run the tooltip check in Context at a merchant without interacting with vendor items, then return to Advisory. Record any unavailable native lock APIs and observed results.

Owner-reported results: pending.

## Compatibility and safety

SavedVariables structure and default value are preserved. The live-location and GUID checks, lock ownership, release rules, cache writes, recommendation inputs and category assignment logic are unchanged. The mock runs loaded all modules with optional addons absent. The TOC still declares Baganator, Syndicator and Auctionator as optional dependencies. Live integration checks remain separate. Returning to the prior build can reuse the saved `preview` value.

## Remaining work / blockers

Owner verification remains pending. The two-asset packaging workflow and publication are tracked in P0-4 and P0-5. Neither is part of P0-1 implementation.

## Git and handoff

Implementation commit: `adcbd8ccbe240ddb62bc33ff2a4d86b7c677c942`. This report and the plan updates are committed separately. FGK-001 through FGK-003 are checked on offline evidence. Next milestone is P0-2 (FGK-004 through FGK-007), pending owner direction.
