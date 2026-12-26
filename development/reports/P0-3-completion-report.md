# P0-3 — Compatibility regression completion report

- Date: 2026-12-26
- Target version: 0.3.1
- Branch / starting HEAD: `main` / `7432faa1db4a422cf050f8bca36db29d23e6d145`
- Prerequisites reviewed: AGENTS.md, PROJECT_PLAN.md, AGENT_PROMPTS.md, ROADMAP.md, CHANGELOG.md, the P0-3 prompt, the P0-2 completion report, the TOC and the relevant FGK runtime modules.
- Status: FGK-008 implementation and offline verification complete. Owner live verification is pending for P0-5.

## Scope and decisions

FGK's TOC lists Baganator, Syndicator and Auctionator as optional. The runtime has its own inventory scanner, GUID resolution, native lock ownership, categories, recommendation and review implementations. Syndicator appears only as an optional TOC dependency. FGK neither calls it nor reads its cache. The standalone tests boot FGK without any gear-locking addon or integration globals. The compatibility fixtures were written against FGK's own call sites and client-facing expectations. No third-party addon source was used.

A failed or unavailable Auctionator detector leaves the load state unknown. Native search, pagination and replication require both a visible Blizzard Buy tab and an affirmative indication that Auctionator is inactive. An observed Auctionator load cancels pending FGK work and ignores an outstanding replicate response. A native request already sent cannot be withdrawn by this change. Cached prices, passive observation in Blizzard Buy, and explicit Favorites updates from known keys remain available where supported. When detection is unknown, use Blizzard Buy for manual searches.

Baganator registration tolerates a missing or partial API. The To Vendor source requires an explicitly approved, verified live copy whose native state is unlocked. A recorded approval survives a temporarily unknown or locked state. FGK defers native lock writes in combat, including logout cleanup, and yields Alt-click interception while the AH is visible. The existing secure popup callback can cancel a verified protected-item confirmation. It leaves the original functions in place.

## Files changed

- `source/Core.lua` hardens Auctionator load detection, cache API handling and cancellation of queued AH work.
- `source/Baganator.lua` guards optional registration and verifies native unlock before returning approved items to the vendor source.
- `source/Locks.lua` applies combat lockdown to logout release and guards a missing item API in the secure popup callback.
- `development/tests/p0-3.lua` adds the standalone and compatibility regression suite.
- `CHANGELOG.md` and `development/README.md` record behavior and the test command.
- `PROJECT_PLAN.md`, this report and the P0-5 prompt record offline completion and the owner verification handoff.

## Acceptance criteria

| FGK-008 criterion | Result | Evidence |
|---|---|---|
| Independent operation without another gear-locking addon | Pass offline | The TOC has no required addon dependency. All seven runtime modules loaded into standalone mocks and exercised FGK operations using only synthetic native APIs. |
| Baganator and Syndicator boundaries | Pass offline | Registration retries after partial API failure and successful widgets register once. Review alone gives no vendor approval. A GUID mismatch, native lock or unknown state keeps the item out of the vendor source. The Syndicator fixture traps direct access while inventory continues to use native reads. P0-2 still verifies Baganator widget location and recycling. |
| Auctionator and native AH boundaries | Pass offline | Mocks count browse, pagination and replication. They verify standalone Blizzard Buy, selling-tab suppression, saved price reads, explicit cached Favorites, unavailable detectors, queued work and late load. Known prices survive absent or failing cache methods. |
| Combat and AH lock behavior | Pass offline | Mocked combat defers acquisition and release. Context can apply an FGK-owned lock at the AH outside combat. FGK's Alt-click overlay is hidden and its callback is inert at the AH and during combat. The original button handler and unrelated native lock are preserved. |
| Inventory, categories, recommendations and review | Pass offline | Standalone tests cover bags, equipment, bank and read-only mail, closed caches, existing gear recommendations, explicit category assignment, and distinct review state for duplicate item links. Prior P0-1 and P0-2 suites still pass. |
| Global destructive API replacements | Pass offline | Source audit and guarded mock globals verified original function identities and zero calls to the instrumented destructive APIs. The only secure hook audited was the existing conditional popup cancellation. |
| WoW Forever and currently installed addon versions | Pending owner | The live matrix below records the remaining P0-5 checks. |

## Verification

Tools: Lua and luac 5.5.1, Git 2.98.0. Commands run from the repository root:

```sh
lua -v && luac -v && git --version
for file in source/*.lua development/tests/*.lua; do luac -p "$file" || exit; done
lua development/tests/p0-1.lua
baseline=$(mktemp /tmp/fgk-p0-3-tooltip.XXXXXX)
git show 7f2baea:Protection.lua > "$baseline"
lua development/tests/p0-1.lua "$baseline"
lua development/tests/p0-2.lua
lua development/tests/p0-3.lua
git diff --check
git diff --cached --check
git diff 7432faa HEAD --check
git diff --exit-code 7432faa HEAD -- source/ForeverGearKeeper.toc source/GearSets.lua source/Data.lua source/Protection.lua source/Minimap.lua source/Media/Lock.tga
```

- Syntax: 10 files passed, 0 failed.
- P0-1: 20 passed, 0 failed per run, including the historical tooltip comparison.
- P0-2: 17 passed, 0 failed. P0-3: 16 passed, 0 failed. The three suites account for 53 passing cases, with a second successful run of P0-1 against the historical comparator.
- Reviewed runtime global writes, optional-addon references, native AH call sites and the popup hook with `rg` and the scoped diff. The TOC and the unchanged runtime files listed above match the starting commit.

Baseline comparison:

```sh
baseline_dir=$(mktemp -d /tmp/fgk-p0-3-baseline.XXXXXX)
git archive 7432faa source | tar -x -C "$baseline_dir"
lua development/tests/p0-3.lua "$baseline_dir/source"
```

The starting runtime passed 6 and failed 10. The failing cases reproduced incomplete addon API handling, To Vendor accepting a native-locked copy, Auctionator detector and late-load gaps, a combat logout write, and the popup error with the native item API missing.

### Owner live-client matrix for P0-5

Use the validated v0.3.1 package on WoW Forever. Back up the current addon and SavedVariables. Keep Forever Gear Lock absent for the matrix and record the client build, installed addon versions, enabled set, observed result, and any UI error. Use inspection and reversible settings only. The mock tests cover the destruction-confirmation callback and combat logout path. A live run need not trigger either.

| Configuration | Owner steps and expected result | Result |
|---|---|---|
| FGK alone | Open `/fgk`, run `/fgk scan`, then open and close the bank and mailbox without taking attachments. Expect current bag and equipped counts and retained bank/mail snapshots. Compare recommendations and review on two identical copies. Make and remove an explicit test category assignment and review decision on one copy. Confirm Advisory status and the absence of both removed tooltip lines. | Pending |
| FGK alone, AH and combat | On a harmless test bag copy with a Lock override, enter Context. At the AH, expect an FGK padlock if the native API supports it, with FGK Alt-click interception inactive. Close the AH and expect only FGK's lock to release. During ordinary combat, change the mode or an override on a test copy, then confirm the native change is deferred until combat ends. Return to Advisory. | Pending |
| FGK with Baganator and its supported Syndicator configuration | View live and cached inventory. Expect FGK Small Lock only on verified locked live copies, in the bottom-left corner, and use the P0-2 steps to check slot reuse. In FGK's To Vendor list, explicitly approve a harmless unlockable test item and verify it appears in Baganator only when verifiably unlocked. Undo approval without selling. Compare FGK's inventory totals with its standalone totals for the same contents. | Pending |
| FGK with Auctionator inactive | Open Blizzard Buy and request one explicit FGK search. Expect a browse request and matching feedback where the native API is available. Stop the task or leave Buy and check that FGK stops processing queued searches. | Pending |
| FGK with Auctionator active, then with all supported optional addons active | Try FGK search, Scan AH and full scan in Blizzard Buy. Expect manual-search guidance or cached prices and no competing browse, pagination or replication requests. Check Auctionator's own manual search behavior and compare a known cached FGK price. Check absent cached prices and unresolved Favorites without forcing a query. If testing a known-key favorite, add it explicitly and restore its prior state. Repeat the AH Alt-click check and verify that FGK's inventory and lock displays still work. | Pending |

Owner-reported results: pending. Live client timing, actual third-party API availability and rendering, and native enforcement on the installed client remain unverified.

## Compatibility and safety

Version 0.3.1, Interface 16001, TOC load order, module paths and the per-character SavedVariables schema are unchanged. Lock actions still require a verified copy and never attribute external locks to a specific addon. The test harness used synthetic items, price results and addon API stubs. Combat logout preserves the restriction on native writes. The client controls native lock lifetime after logout.

## Remaining work / blockers

No blockers to the offline P0-3 criteria. P0-5 carries the live-client matrix forward. Release packaging remains a separate milestone.

## Git and handoff

Implementation commit: `fbfdbc483fc4be0eb1a272c195405f21ea583abf`. The report, P0-5 handoff link and verified plan status are committed separately. Next milestone is P0-4 (FGK-049), pending owner direction.
