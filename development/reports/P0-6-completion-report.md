# P0-6 — Critical audit and repair completion report

- Date: 2026-12-29
- Target version: 0.3.1
- Branch / starting HEAD: `main` / `72a31eb`
- Prerequisites reviewed: AGENTS.md, plan, index, roadmap, changelog, P0-2 to P0-5 reports, and all runtime Lua
- Status: **repair built and tested offline. Not confirmed in the live client. Not approved for release.**

## Scope and decisions

FGK-051 covers the owner's report that items cannot be dragged or equipped while FGK is enabled. The cause analysis and full defect list are in the [engineering audit](P0-6-engineering-audit.md).

- FGK no longer calls the client's lock or unlock functions. No mode locks an item.
- Protection now cancels the destroy confirmation for a protected item. It is inactive in Advisory, while paused, and in combat. In gamepad mode it only warns.
- **Protected items can now be sold, traded, mailed, auctioned or disenchanted.** The old locks were the only thing preventing that, and they are what broke inventory.
- `strict` and `context` now both mean Automatic. The Lock and Unlock buttons are Protect and Unprotect.
- Saved data keeps its format. Overrides, assignments, review decisions, manual keeps and history carry over.
- The P0-4 packaging work was already committed and the tree was clean, so there was no uncommitted work to preserve.

## Files changed

- Runtime: `Locks.lua`, `Protection.lua`, `Baganator.lua`, `Core.lua`, `GearSets.lua`. The TOC, data, minimap and media are unchanged.
- Tests: new `p0-6.lua`. Eight older cases that required native locks or the overlay were removed or replaced, and others were updated. CI runs the new suite.
- Documents: AGENTS.md, README, TESTING, changelog, roadmap, index, plan, development README and the audit.

## Acceptance criteria

| Criterion | Result | Evidence |
|---|---|---|
| Items move, equip, bank and switch sets in every mode | Pass offline, **pending owner** | `p0-6.lua` |
| Advisory does not interfere | Pass offline, **pending owner** | `p0-6.lua` |
| Existing decisions preserved | Pass offline | `p0-6.lua`, `p0-2.lua` |
| Identical install-ready ZIPs | Pass | Byte comparison, checksums, extraction equals `source/` |
| Looting | Not tested | FGK only reads loot chat messages. Owner check |

## Verification

Lua 5.1.5 compiler, Lua 5.4.8 interpreter, Python 3.11.8.

```sh
for file in source/*.lua; do luac5.1 -p "$file" || exit; done
for suite in 1 2 3 6; do lua development/tests/p0-$suite.lua || exit; done
FGK_LUAC51=luac5.1 python3 -m unittest discover -s development/tests -p 'test_*.py'
python3 scripts/package_release.py --luac luac5.1 --tag v0.3.1
```

- Lua suites: 21, 17, 15 and 31 passed, 0 failed. Packaging: 17 passed.
- The new suite run against the previous runtime: 4 passed, **27 failed**, including the dragging cases.
- The new suite also passed against the files extracted from the ZIP.
- Both ZIPs: SHA-256 `fca8597a6a345d5fefbebe53c7a25f352092287cc3d6818f3f8bcb736bc6aab0`.

These are models of the client, not the client. The previous build also had a passing suite.

## Owner live test

Follow "RELEASE BLOCKER: NORMAL INVENTORY TEST" in [TESTING.txt](../../TESTING.txt). Quit the game completely before installing. If anything still sticks, `/fgk lockstatus` reports how many bag items the client considers locked, which separates a lock problem from any other cause.

The WoW Forever installation on the development Mac contains FGK **0.2.8**, with no FGK saved data. Confirm that the tested installation shows 0.3.1 in the `/fgk` window title. Version 0.2.8 has its own overlay that blocks protected items while a merchant is open.

## Addendum: sale and disenchant guard, list icons

Requested by the owner after the repair above, before the live test. The statements above about unprotected selling and disenchanting, the test counts and the archive checksum describe the first build.

- `Guard.lua` shows one shield over the item under the mouse, only while the merchant window is visible or the Disenchant cursor is active. At a merchant it takes the right button only. It is not created if the client refuses left-button pass-through.
- It is off in Advisory, while paused, in combat, and while an item is held. It never locks an item.
- A protected item sold another way produces a Buy back button. FGK buys nothing by itself.
- Item rows in the FGK window show icons.
- Client evidence (1.60.1, build 71619): `SetPassThroughButtons`, `SetMouseMotionEnabled`, `GetMouseFoci`, `C_Spell.GetTargetSpellID`, `C_Item.GetItemIconByID`, `GetBuybackItemLink`. `BuybackItem` is called by the client's own merchant window.
- Lua suites: 21, 17, 15 and 42 passed, 0 failed. Packaging: 17 passed. Six deliberate faults (guard removed, pass-through removed, stuck merchant state, automatic buyback, any spell blocked, stale icons) were each detected.
- **Unverified in the live client:** that drags pass through the shield, that spell ID 13262 is Disenchant in WoW Forever, and that a bought-back item keeps its identity and manual decision.
- Commits: `be0e179e444b3d878ae2b63990c1cb72da0b03b9` (guard) and `c198b8598f6cf2f39b78f6e8f8b54272d701ad2b` (icons). Both ZIPs: SHA-256 `b6d539d601a0ed6705abbb0497495c92f8414c9d1146e675a41b82890f6c3ed5`.
- Risk: this puts a frame over bag items again. If dragging fails only at a merchant, `/fgk guard off` separates the guard from any other cause.

## Compatibility and safety

FGK does not release locks held by the client or other addons. No live game file was modified. To roll back, restore the previous addon folder; saved data remains readable by it, although an earlier 0.3.1 build will lock items again.

## Remaining work / blockers

- Owner live test. This blocks release.
- The open gaps in the audit are listed as FGK-052 to FGK-054.
- The existing `v0.3.1` tag still points to the initial commit (see P0-4).

## Git and handoff

Implementation commit: `c8d2770da7eeed3f5485fc9135ef7ad5f73e1488`. No tag or release was created. Next: owner live test, then P0-5 acceptance.
