# P0-2 — Lock, review and UI completion report

- Date: 2026-12-26
- Target version: 0.3.1
- Branch / starting HEAD: `main` / `2597f1d6a7cd63c02fcc23a824e2cc4a6274ecbf`
- Prerequisites reviewed: AGENTS.md, PROJECT_PLAN.md, AGENT_PROMPTS.md, ROADMAP.md, CHANGELOG.md, the P0-2 prompt, and the P0-0 and P0-1 reports. Reviewed the TOC and relevant Lua in `source/`.
- Status: implementation and offline verification complete. Owner live verification and acceptance pending.

## Scope and decisions

FGK-004 through FGK-007 cover native lock status and attribution, placement and reuse of padlocks, independent review status, and minimap and Admin behavior. A padlock now means the live copy is verifiably locked, even when the native API cannot identify the owner. In Advisory, choosing the per-copy Lock override can set protection policy while the native status stays `Locked: No`. Inventory exports report these as separate fields.

When a tooltip supplies a GUID, a same-link owner or parent must match that GUID before contributing copy-specific lock or review details. Otherwise the tooltip looks for that GUID in the inventory snapshot. Native status remains unknown until the live location confirms the GUID. The existing review and minimap implementations passed the mocked checks.

## Files changed

- `source/Locks.lua` clears FGK's tracked ownership when a copy is observed unlocked and defers owned-lock release while the lock API is unavailable.
- `source/Protection.lua` reconciles tooltip identity and renders only verified locks on the existing bottom-left default overlay.
- `source/Baganator.lua` keeps its bottom-left widget and exact-copy resolver and bases its padlock on native lock status.
- `source/Core.lua` reports native lock status and protection policy separately in inventory exports.
- `development/tests/p0-2.lua` adds 17 mocked regression cases using the runtime TOC, synthetic items and captured UI callbacks.
- `CHANGELOG.md`, `TESTING.txt` and `development/README.md` record runtime changes, manual checks and the new test command.
- `PROJECT_PLAN.md` records offline verification of FGK-004 through FGK-007. This report records the evidence and remaining live checks.

## Acceptance criteria

| Task ID / criterion | Result | Evidence |
|---|---|---|
| FGK-004 — Verify lock text, colors and attribution | Pass offline | Red `Locked: Yes (FGK)` follows verified acquisition. Red `Locked: Yes (Unknown)` covers a pre-existing external lock. Grey `Locked: No` follows a verified unlock, and grey `Locked: Unknown` covers stale identity and unavailable, failing or non-boolean native reads. Mocked failures confirm no false acquisition. Context and combat deferral, release ownership, replacement slots and same-link tooltip identity are covered. The export distinguishes native state from policy. |
| FGK-005 — Keep the padlock bottom-left and clear reused buttons | Pass offline | Default padlock anchor is `BOTTOMLEFT`. Baganator registers `bottom_left`. Mocked default overlays leave the bottom-right stack count alone. Reused, empty, cached, aggregate and GUID-mismatched cases clear or omit the padlock. The lock image and installed asset paths are preserved. |
| FGK-006 — Keep review independent of the lock state | Pass offline | The item manager starts with Needs Review on a locked copy. Keep, Sell, Disenchant and Ignore record review for that GUID while leaving the native lock and vendor approval unchanged. Review resets the decision. Advisory releases the owned lock without changing review status, and stale copies cannot write overrides or decisions. |
| FGK-007 — Verify minimap and Admin | Pass offline | Mocked callbacks cover minimap left and right clicks, opening Admin from the main window and slash command, checkbox visibility, slash restore, drag position and visibility across reload, and review count changes. |
| P0-1 regressions and v0.3.1 | Pass offline | Both P0-1 runs passed. The comparison against the old tooltip verified retained lines and color arguments in the exercised cases. The TOC is unchanged byte for byte. |
| Live WoW Forever and Baganator rendering | Pending | No live client run or owner results are available. |

## Verification

Tools: Lua and luac 5.5.1, Git 2.98.0. Commands from the repository root:

```sh
lua -v && luac -v && git --version
for file in source/*.lua development/tests/*.lua; do luac -p "$file" || exit; done
lua development/tests/p0-1.lua
baseline=$(mktemp /tmp/fgk-p0-2-tooltip.XXXXXX)
git show 7f2baea:Protection.lua > "$baseline"
lua development/tests/p0-1.lua "$baseline"
lua development/tests/p0-2.lua
git diff --check
git diff --cached --check
git diff --exit-code -- source/ForeverGearKeeper.toc source/GearSets.lua source/Media/Lock.tga source/Minimap.lua
git diff 2597f1d HEAD --check
```

- Syntax: 9 files passed, 0 failed.
- P0-1: 20 passed, 0 failed each with and without the historical tooltip comparator.
- P0-2: 17 passed, 0 failed. The existing minimap handlers passed without runtime changes.
- The scoped diff and whitespace checks passed. The TOC, SavedVariables initializer, lock texture and minimap source match the starting revision.

The P0-2 suite was also run against the starting runtime:

```sh
baseline_dir=$(mktemp -d /tmp/fgk-p0-2-baseline.XXXXXX)
git archive 2597f1d source | tar -x -C "$baseline_dir"
lua development/tests/p0-2.lua "$baseline_dir/source"
```

That comparison exited with status 1 as expected, with 11 passed and 6 failed. The six cases caught the same-link tooltip GUID mismatch, ownership surviving an observed unlock, the release error when the native API was absent, the policy-only export field, and the policy-based padlocks in the default and Baganator views.

### Owner live checks pending

1. Back up the addon folder and SavedVariables, then install the contents of `source/` directly into `Interface/AddOns/ForeverGearKeeper/` on WoW Forever. Log in outside combat, run `/fgk lockmode advisory`, and use the FGK item manager to set Lock on a harmless, initially unlocked test item. Hover it and expect grey `Locked: No` with no padlock. With another already locked item, expect red `Locked: Yes (Unknown)` if FGK did not acquire that lock. An inspected item link without an exact live copy should show grey `Locked: Unknown` when lock status is shown.
2. For the same harmless copy, run `/fgk lockmode strict`. If the native API is available and FGK acquires the lock, expect red `Locked: Yes (FGK)` and a bottom-left padlock. Confirm stack counts still occupy the bottom-right in the default bag and in Baganator with its FGK Small Lock widget enabled. Return to Advisory, confirm the FGK padlock clears, and check an empty slot or another unlocked copy after moving the released test item. Open a merchant in Context to observe the lock transition, then close it and return to Advisory. Use inspection only at the merchant.
3. Select a locked test copy in the FGK item manager and press Ignore. Expect `Status: Reviewed - Ignore` while the native state stays the same. Check an identical second copy and confirm it keeps its own status. Press Review to clear the first decision and look for Needs Review when there is no assignment or vendor approval. The minimap tooltip count should follow the review change.
4. Left-click the minimap button to open FGK and right-click it to open Admin. Toggle the Admin checkbox off, reload to confirm it stays hidden, then restore with `/fgk minimap on`. Drag the button, reload and confirm it returns to the saved position. Check the Admin button in the main window and `/fgk admin`.
5. With Baganator active, verify an exact locked copy shows the widget and that a reused slot, cached view or aggregate has no stale padlock. Record the installed client and Baganator versions and which cases were available. Where an API or an already externally locked test copy is unavailable, record that case as unverified.

Owner-reported results: pending. The offline runs did not exercise live client rendering or live third-party integration.

## Compatibility and safety

The TOC still defines version 0.3.1, Interface 16001, the same module load order and the same per-character SavedVariables. Existing `preview` settings and the legacy slash alias still work in Advisory. FGK validates the GUID before a native write and treats another lock's source as unknown. Ownership is tracked for the current session. The available API cannot distinguish a lock released and reapplied by another source between observations. Tests used synthetic data and mock UI, bag, tooltip and lock APIs.

## Remaining work / blockers

Owner checks remain pending for real native lock behavior, Baganator widget rendering and pooling, stack count visibility, and the minimap interaction in the game client. Offline verification is complete for P0-2.

## Git and handoff

Implementation commit: `16e7ec08190da2ba493113c35066507214def7ea`. The report and the verified plan status are committed separately. Next milestone: P0-3 (FGK-008), pending owner direction.
