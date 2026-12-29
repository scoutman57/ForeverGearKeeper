# P0-6 — Engineering audit of the 0.3.1 runtime

Audited revision: `72a31eb`. Client reference: the 1.60.1 (71619) interface source on the `forever` branch of [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), commit `2b3f093`. Baganator reference: the installed version 878, read for its interface only. No third-party code was copied.

"Confirmed" means shown by the FGK code together with the client or Baganator source. Nothing here was observed in a running client.

## Why items could not be moved

**Confirmed cause in Automatic mode.** FGK called `C_Item.LockItem` on every protected bag item, and Automatic was the default. In the client, that flag marks an item as in use. Blizzard sets it on an item placed in the auction sell slot. Client code greys the item, refuses to split its stack, and refuses to switch to an equipment set that contains it (`EquipmentManager_EquipSet` checks `EquipmentSetContainsLockedItems`). The flag cannot tell a move from a sale, so no version of this design could have worked. The owner's own earlier test recorded the effect: protected items turned grey and read `Locked: Yes (FGK)`.

The refusal to pick up a locked item happens inside the game engine, so it is not visible in the interface source. It is the established behavior of the flag and matches the reported symptom.

**Advisory mode and /reload: likely cause, not proven.** FGK remembered its locks only in memory. Three confirmed paths lost that memory while an item was still locked:

1. Switching to Advisory in combat skipped the release, and logout or reload in combat skipped it again.
2. `release()` dropped its record even when it could not find the item, for example after the item moved or the bank closed.
3. An error inside `syncLocks` left its `busy` flag set, which disabled every later release for the session.

If the client keeps item locks across `/reload`, those items stay stuck with no owner, and Advisory cannot free them. The new test reproduces the owner's symptom under that assumption. The assumption is unverified, and the report that disabling FGK restores items immediately does not fully fit it.

A second route to the same symptom is confirmed: a login could switch a saved Advisory profile back to Automatic, and `/fgk guard on` always did.

Because this part is unproven, the repair removes every mechanism found that could affect an item button, not only the locks.

**Ruled out by reading the code.** The marker overlay had its mouse input disabled, and the Alt-click overlay was hidden unless Alt was held. Neither explains the defect with Alt-click disabled. Both were removed anyway.

## Defects by priority

| Severity | Defect | Status |
|---|---|---|
| Critical | Native item locks used as disposal protection | Confirmed. Removed in all modes |
| Critical | Locks lost track of across combat, reload, moves and errors | Confirmed in code. Removed |
| High | Saved Advisory switched to Automatic at login and by `guard on` | Confirmed. Fixed |
| High | Mouse-enabled Alt-click frame over item buttons. With Alt held, or released while the game was unfocused, it swallowed clicks | Confirmed. Replaced by a hook on the client's modified-click handler |
| High | Tests treated a lock as a value with no consequences, so 60 passed on a build that broke inventory | Confirmed. New suite models the consequences |
| Medium | Baganator passes `{bagID, slotIndex}` tables. FGK required an ItemLocation object, so its padlock and To Vendor category never matched an item | Confirmed. Fixed. Explains the active widget that drew no padlock |
| Medium | Saved-set lookup called `EquipmentManager_UnpackLocation`, which was not found in the Forever source. Sets stayed "unresolved" | Confirmed. Uses `EquipmentManager_GetLocationData` |
| Medium | Any addon's item-data event triggered a full scan and Baganator redraw, including during a drag | Confirmed. Fixed |
| Medium | Open bags reclassified every item twice a second. With 60 items: 300 tooltip reads in 20 idle polls, and 797 for one scan | Measured in the fixture. Now at most 10 and 200 |
| Medium | Destroy protection closed Blizzard's shared dialog from addon code, which risks taint | Risk, not observed. It now only clears the cursor, and the dialog closes itself |
| Low | An error while building the main window could leave an invisible mouse-blocking frame on screen | Confirmed in the fixture. Hidden at creation |

## Open gaps, not changed here

| Severity | Gap |
|---|---|
| High | Nothing prevents selling, trading, mailing, auctioning or disenchanting a protected item. A safe design needs its own live test |
| Medium | The BiS data has three ranks per slot, and two for idols. It is not a top five |
| Medium | There is no Balance BiS list. Balance has only a gear category and a spell-power rule |
| Low | The client defines a reagent bag (index 5) that FGK does not scan. Whether Forever players can use one is unverified |
| Low | Loot history recognizes English chat messages only |
| Low | Core.lua mixes scanning, scoring, auctions and UI in one file, which makes isolated testing hard |
