# P0-5 — Live-test preparation report

- Date: 2026-12-26
- Target version: 0.3.1
- Branch / starting HEAD: `main` / `303e29a4e6c27a19807af9eb49ffee77d4ae173b`
- Prerequisites reviewed: repository instructions, plan, index, roadmap, changelog, P0-5 prompt, P0-4 packaging report and the owner checks from P0-1 through P0-3.
- Status: automatic-protection package rebuilt with manual lock confirmations in chat. Prior-build owner observations are recorded below. Live verification of the refreshed package, acceptance and publication are pending.

## Scope and decisions

FGK-009 is prepared through the local package and owner handoff. The refreshed package incorporates the owner-requested automatic protection and per-copy Unlock behavior. It retains version 0.3.1, Interface 16001 and per-character `ForeverGearKeeperDB`. The build is suitable for the owner's live-test matrix. Live checks remain pending.

## Files changed

- `PROJECT_PLAN.md` records the verified preparation and keeps FGK-009 open.
- This report provides build evidence, installation, rollback and the results matrix.
- Generated files are `dist/ForeverGearKeeper-v0.3.1.zip`, `dist/ForeverGearKeeper.zip` and `dist/SHA256SUMS`. All remain Git-ignored. The follow-up changes the lock defaults and controls in Core.lua, GearSets.lua and Locks.lua, adds mocked regression coverage, and updates the changelog and test instructions.

## Acceptance criteria

| FGK-009 criterion | Result | Evidence |
|---|---|---|
| Build matching install-ready archives | Pass offline | The P0-4 builder generated both ZIPs from `source/`. Byte comparison, both checksum entries and both archive integrity checks passed. |
| Verify version, TOC load order and installed layout | Pass offline | The archive includes nine runtime files with a single `ForeverGearKeeper/` root. The seven Lua entries retain their TOC order. A temporary extraction matched `source/` byte for byte. |
| Prepare installation, rollback and owner acceptance checks | Ready | The steps below cover SavedVariables backup and the P0-3 compatibility matrix. |
| Owner live test and acceptance | Pending owner | The matrix is ready for owner results. |
| Publication and verification of GitHub Release assets | Pending | Publication is outside the preparation scope. P0-4 records the existing `v0.3.1` tag collision. |

## Verification

Python 3.11.8, Lua 5.1.5 compiler, Lua 5.4.8 interpreter and compiler, Git 2.98.0, shasum 6.02 and UnZip 6.00. Set `tools` to the directory with the two checksum-verified Lua toolchains from P0-4, then run from the repository root:

```sh
for file in source/*.lua; do "$tools/lua-5.1.5/src/luac" -p "$file" || exit; done
for file in development/tests/*.lua; do "$tools/lua-5.4.8/src/luac" -p "$file" || exit; done
for suite in development/tests/p0-*.lua; do "$tools/lua-5.4.8/src/lua" "$suite" || exit; done
FGK_LUAC51="$tools/lua-5.1.5/src/luac" python3 -m unittest discover -s development/tests -p 'test_*.py'
python3 scripts/package_release.py --luac "$tools/lua-5.1.5/src/luac" --tag v0.3.1
(cd dist && cmp ForeverGearKeeper-v0.3.1.zip ForeverGearKeeper.zip && shasum -a 256 -c SHA256SUMS)
(cd dist && unzip -tq ForeverGearKeeper-v0.3.1.zip && unzip -tq ForeverGearKeeper.zip && unzip -Z1 ForeverGearKeeper-v0.3.1.zip)
staging=$(mktemp -d /tmp/fgk-p0-5-install.XXXXXX)
mkdir -p "$staging/Interface/AddOns"
unzip -q dist/ForeverGearKeeper-v0.3.1.zip -d "$staging/Interface/AddOns"
diff -qr source "$staging/Interface/AddOns/ForeverGearKeeper"
git diff --exit-code -- source/ForeverGearKeeper.toc
git diff --check
```

Ten Lua syntax checks, 60 Lua regression cases and 17 packaging tests passed with zero failures. The P0-1 suite with historical tooltip comparison passed another 21 cases. Both refreshed ZIPs have SHA-256 `5f9d192b7fbde94150bd8c33917a36d8c7e0aa64df4bb1dc4f962ad61f70a4b9`. The prior fixed-width divider ZIPs used `eafa7c4ea56ad8fde027d6755d3acb4142efebdbc11d725daedaad86d8677ae7`. The previous Baganator diagnostic build used `33935ec7d52530107ea3204f50ffc8889ce8176d2c262b4ac9f20a6b855f154f`. The extraction matched the current source tree in a temporary directory outside the game installation. The verified default-backpack build used digest `6a1673bc8efbf2e83107ee3d632be652f8e2c3a9d4b7e3c1b28adbc0da13699c`. The prior chat-feedback ZIP used digest `2838f349891d85f628b9b925ac77f36a89891e374ed2ab852e44097722a9b4d0`. Earlier packages used `e6f089bf5196be74ec2c9c8ab512b73b02d43fd96a508d52d0bf9ba4d152528d` for the automatic-protection build and `d099e67a5f6b4a5388dffde03e14b11b83882e80ad5f8a31b9d17ee71590ba6b` for the initial test build.

## Owner installation and rollback

1. Exit WoW Forever completely. Find the WoW Forever client directory that contains `Interface/` and `WTF/`. Back up `Interface/AddOns/ForeverGearKeeper/` if it exists and each test character's `WTF/Account/<account>/<realm>/<character>/SavedVariables/ForeverGearKeeper.lua` and corresponding `.lua.bak` if present. Keep backups outside the game folder and repository. Record which FGK files were absent.
2. Verify the versioned ZIP against the digest above. On macOS or Linux, run `shasum -a 256 ForeverGearKeeper-v0.3.1.zip` from its directory. In Windows PowerShell, use `Get-FileHash -Algorithm SHA256 .\ForeverGearKeeper-v0.3.1.zip`. If both ZIPs and `SHA256SUMS` are together, `shasum -a 256 -c SHA256SUMS` verifies the pair.
3. Move the previous addon directory out of `Interface/AddOns/` after verifying your backup. Extract the ZIP into `Interface/AddOns/`. Confirm the exact installed path is `Interface/AddOns/ForeverGearKeeper/ForeverGearKeeper.toc`, with `Media/Lock.tga` inside the same addon folder. Leave `WTF/` in place so this run tests the existing settings.
4. Launch WoW Forever and enable Forever Gear Keeper on the character selection screen. Start with other optional addons off and keep Forever Gear Lock absent throughout the matrix. Log in and run `/fgk lockstatus` before changing settings. Record the original mode for cleanup. Use an expendable test item for reversible override and review changes. Use inspection only at a merchant and the AH. Leave mail attachments in place.
5. After testing, undo the test approvals, overrides, categories and review decisions, and restore the previous mode and enabled addons. For rollback, use `/fgk guard off` if the client is responsive and exit the game. Move the test addon folder out of AddOns and restore the previous addon folder. To roll back settings too, archive the test-created FGK SavedVariables outside the game, then restore the backed-up FGK files to their original paths. If a file was absent before the test, leave it absent after moving the test copy aside. Leave other addons' files alone.

## Owner test matrix

Record the client build, package digest, enabled addons and versions, and visible errors. For each row, record **Pass**, **Fail**, or **Unavailable**, plus the observed result. An unavailable check stays pending. Use redacted screenshots or error excerpts if needed.

| Configuration / check | Steps and expected behavior | Owner result |
|---|---|---|
| FGK alone, startup and prior settings | Run `/fgk` and `/fgk lockstatus`. Expect Automatic on a fresh or previously enabled Advisory profile. Verify saved assignments, overrides, review decisions and any explicit protection-off setting. | Pending on updated ZIP |
| FGK alone, inventory and tooltips | Open bank and mailbox, wait for data, run `/fgk scan`, and inspect ranked gear in bag, bank and equipped slots plus an item link. Close bank and mail and repeat. Counts, recommendations, assignments and acquisition history remain visible where applicable. Cached counts remain available. Neither `Cached:` nor `FGK policy:` appears on tooltips. | Pending |
| Default bags, lock state, placement and review | Outside combat, inspect a protected bag copy. Expect a bottom-left FGK padlock and `Locked: Yes (FGK)` where supported. Press **Unlock** in the FGK item panel. Expect `Locked: No`, a cleared padlock, and the copy to stay unlocked after `/fgk scan` and `/reload`. Choose **Lock** to lock it again or **Automatic** to restore the default protection policy. Verify another copy and any existing external lock stay independent of the override. Check that review decisions and bottom-right stack counts stay separate. | Owner-reported pass for default bag icon placement, native Lock and Unlock, tooltip agreement, and Unlock persistence after `/reload`. The remaining review and copy-isolation checks are pending. |
| FGK alone, AH and combat | In ordinary combat, use FGK Unlock on a harmless protected copy. Expect the native change to wait until combat ends. Observe FGK protection and disabled modifier interception at the AH. Use `/fgk guard off` and `/fgk guard on` to check pause and resume outside combat. | Pending on updated ZIP |
| FGK alone, minimap and Admin | Left-click the minimap button to open FGK and right-click it to open Admin. Hide the button using the checkbox, reload and restore with `/fgk minimap on`. Drag it, reload and check persistence. Confirm the main window Admin button and `/fgk admin` open the same panel. The minimap review count should follow review decisions. | Owner-reported pass for left- and right-click. Addon configuration and remaining checks pending. |
| Baganator with its supported Syndicator configuration | Run `/fgk lockstatus` for FGK Small Lock registration and activation status. Confirm placement, clear-on-reuse, and stack-count visibility. Cached and aggregate widgets should omit exact-copy padlocks. Compare FGK totals against its standalone totals for the same contents. Explicitly approve an eligible harmless unlocked item through FGK and confirm it appears in Baganator's To Vendor set only when verifiably unlocked. Undo the approval. | Owner reported native greying with Baganator enabled and missing FGK padlocks. Retest the widget with the refreshed ZIP. |
| Auctionator inactive | In visible Blizzard Buy, issue one explicit `/fgk search <item>` and confirm the request feedback where supported. Leave Buy or stop the job using `/fgk ahstop` if testing a queued scan. FGK should stop queued searches. | Pending |
| Auctionator active, then all supported optional addons active | Try FGK search, Scan AH and full scan in Blizzard Buy. Expect guidance or cached prices, with no competing browse, pagination or replication. Use Auctionator's manual search to confirm it still works. Check known and missing price results and an unresolved favorite. If testing an explicit known-key favorite, restore its prior state. Recheck FGK's lock display, AH Alt-click behavior and inventory. | Pending |

### Chat feedback retest

The owner requested chat messages for lock actions. The mocks cover successful locking and unlocking, an externally held lock, an unavailable status API, disabled enforcement, combat deferral and restoring Automatic. On the chat-feedback ZIP, the owner's screenshot shows FGK confirming Lock and Unlock for Deep Fried Plantains. The owner observed the item icon appear grey while locked, but no separate padlock. Chat feedback and the native lock cycle pass for that item. The owner confirmed Baganator and the other lock addon were disabled.

The default combined backpack path previously only read the first iterator return value as a button. The new mocked cases reproduce the missing padlock with an index-and-button iterator and with an unavailable iterator (20 passes and 2 failures before the change). FGK now accepts both iterator shapes and can look for visible item buttons below the combined backpack. All 22 cases in the updated suite pass. On the refreshed ZIP, the owner confirmed that the new bottom-left padlocks appear in the default bags and their tooltips report locked. Clicking Lock in Protection greys the item and shows the padlock. Clicking Unlock restores the normal item appearance and removes the padlock. A Combined Backpack screenshot shows the new bottom-left padlocks with stack counts still visible at bottom right. The owner identified the older Skinning Knife icon as visually distinct. The precise iterator shape on the live client remains unverified.

The owner then verified that an unlocked item stayed unlocked after `/reload`. With Baganator enabled, items still greyed out but the FGK padlock was absent. The refreshed build requests Baganator's item-widget refresh when its optional refresh reason is available and adds widget status to `/fgk lockstatus`. Mocks cover explicit refresh, the older refresh call, and active, inactive and unverified widget states. The owner then confirmed that Baganator reported FGK Small Lock as active, but the padlock still did not appear. This distinguishes widget activation from rendering on the live item button. An exact, ungrouped slot with a verified native lock is the next reproduction check.

### Tooltip divider retest

The owner confirmed the initial thin rules rendered but stopped short of the tooltip edge. The follow-up places texture rules on the FGK boundary rows and resizes them with the tooltip's content width. Mocked checks cover width changes, anchors, cleanup and reuse, with compact inline rules as a fallback for missing layout APIs. The historical comparison verifies existing content and colors between the two rules. Live full-width appearance remains pending. [WoW tooltip line API](https://warcraft.wiki.gg/wiki/API_GameTooltip_GetLeftLine), [WoW inline texture formatting](https://warcraft.wiki.gg/wiki/UI_Escape_Sequences#Textures).

### Owner observations on the automatic-protection ZIP before chat feedback

The owner reports that the lock icon is missing after deploying the updated package. The lock state in the FGK tooltip, the output of `/fgk lockstatus`, and the bag view for that observation are pending. These distinguish a lock that was not applied from a padlock that was not drawn.

On a subsequent game launch, the owner observed a padlock on Skinning Knife and FGK identified its lock as `Yes (FGK)`. This confirms native acquisition and padlock display for that copy. The owner also reported that another item failed to lock when using the FGK item-panel procedure. The second item's name, location, chat response and tooltip status are pending, so the manual Lock check remains open.

The owner initially reported that `/fgk protection` did not display a window. They subsequently confirmed that it opens even with the bags visible and that they could filter to Skinning Knife and click Unlock. The tooltip then showed the knife as unlocked, but an icon remained on the bag slot. The owner confirmed the icon persisted after scanning with the bag closed and reopening it. A screenshot with Baganator disabled shows `Locked: No` and `Override: Manual unlock` in FGK's tooltip. The owner confirmed that the padlock was still visible on that same slot. The native unlock passed. The live source of the lingering icon remains unresolved.

Follow-up test commit `3f7d4cb336740c14ffbd17cc173ab866a51470ea` adds same-slot visibility checks to the existing default bag fixture. FGK's texture appears while natively locked, hides immediately after Unlock, stays hidden after a scan and bag update, and returns after Lock. The Lua suites passed 20, 19 and 16 cases again. The live client and other enabled addons are outside this mock.

The owner reported that changing FGK's lock size did not resize the lingering icon and recalled Alt-clicking the knife while the other gear-lock addon was enabled. The prior Alt-click is a possible origin for the marker. Its source remains unverified. FGK's live `Locked: No` result still applies to the native lock state observed in the tooltip.

The owner identified the other addon as ItemLockForever and observed its own lock/unlock chat feedback and top-right padlock. The lingering small padlock is distinct from that observed ItemLockForever indicator. Its source remains open.

The owner clarified that the client was reloaded when toggling addons and that the lingering padlock stayed. The earlier run with both FGK and the other item-lock addon disabled therefore demonstrates that the visible icon can persist without FGK loaded. The specific source remains unverified.

### Owner observations on the previous ZIP

The owner confirmed that the Impervious Giant screenshot was taken after installing the P0-5 ZIP. The FGK section shows `Recommendation: KEEP`, recommended sets, `Locked: No`, `Status: Needs Review`, `FGK owned: 1 (Bag 0 | Bank 1 | Mail 0)` and a `First seen` timestamp. The `Cached:` and `FGK policy:` lines are absent. This verifies those tooltip details on the installed test build. The FGK-alone configuration and broader inventory checks remain pending.

An owner screenshot shows `/fgk lockstatus` reporting `Mode Advisory; native API available; FGK acquired 0 locks.` The owner saw no padlocks. Zero FGK-acquired locks is expected in Advisory. Strict and Context acquisition remain pending.

The owner later reported two visible padlocks, and `/fgk lockstatus` still showed Advisory and zero FGK-acquired locks. The owner identified Skinning Knife as one of the padlocked items. Its FGK tooltip shows `Locked: No`, `Recommendation: KEEP` and `Recommended sets: Utility`. The visible padlock and tooltip status differ for that item. The source of the padlock remains unverified, as does the other slot's native status.

The owner reports that the small padlock persisted after disabling FGK and the other item-lock addon. They distinguish it from the larger centered lock icon they recognize in Baganator. This observation does not establish an FGK display defect. The small icon's source and the controlled FGK widget check remain pending.

Owner acceptance remains pending.

## Compatibility and safety

The installed folder name, TOC and SavedVariables key match the existing addon. No live-client APIs or third-party addon combinations were exercised in this preparation. The checks use a temporary extraction, compiler and synthetic regression fixtures.

## Remaining work / blockers

Owner testing of the updated ZIP and live acceptance are the next outstanding FGK-009 steps. Existing per-copy overrides and explicit enforcement-off settings are preserved. Previously enabled Advisory profiles switch to Automatic once. The old slash modes remain available for compatibility. P0-4's recorded tag collision is a later publication blocker. The existing `v0.3.1` tag identifies the initial addon commit, so it cannot identify this package.

## Git and handoff

The initial preparation required no runtime change. Automatic protection is in implementation commit `dba92af3a4e44ae6a511f9de9ea99fbfc2566139`. Chat feedback is in `5f26277ec49b00cc6ca7b9161389c39841075d18`. The default backpack fix is in `935b8a093f505d315de77a67ed9c9415063b033b`. The Baganator widget refresh and status update is in `66273dc2da4d624969fef884e33cf92ab7ab437c`. The tooltip dividers are in `315c9fd37005a0d0bba1fc4a375919569081f6df` with the adaptive width in `3bb854bd305bbbdca7d2f7e6fb81e31255c8ae64`. FGK-009 stays open for P0-5 owner testing. Publication remains contingent on later authorization.
