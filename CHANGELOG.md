# Changelog

## 0.3.2 — specialization views

Includes every 0.3.1 correction below. Pending owner confirmation in the live client.

- The specialization buttons now affect every gear list. In Inventory and Protection, the selected specialization's listed gear and best owned items (a stat estimate) come first, with rankings and suggested sets on each row. All restores the review-first order.
- Added Balance, with pre-raid rankings, consumables and stat weights from Wowhead's WoW Forever Balance guides. Raid drops are excluded.
- The selected specialization is highlighted and remembered per character.
- Pre-raid rankings now hold up to five items per slot for Bear, Cat, Resto and Balance, combined from the Wowhead, Icy Veins, Method, Conquest Capped and Mobalytics WoW Forever guides. The Gear list shows which guides list each item and where. `development/BIS_SOURCES.md` has the sources, method and disagreements. The old hand-made lists are replaced.
- Every ranked item has an item ID checked against Wowhead's WoW Forever database. Rankings match by ID, so a lower-level version with the same name is no longer ranked, and Horde versions of listed rewards are recognized.
- Owned bear and cat gear is now scored by the WoW Forever weapon rule: weapon DPS counts as 14 attack power each and speed is ignored. Bear uses Wowhead's published tank weights. These estimates stay separate from the pre-raid lists.
- Because the lists are longer, more owned items become KEEP, including some that could be sold before. Nine items left the lists and are no longer kept for that reason: Burst of Knowledge, Darkmoon Card: Maelstrom, Frozen Heart of the Mountain, Master's Belt, Gloves and Robe of Magic, Outlaw's Collar, Second Wind and Staff of Jordan. Manual protection and set assignments are unchanged.
- Switching specialization changes only the view. It never changes assignments, protection, approvals or review decisions.
- The bottom-left padlock now follows FGK protection, so protecting or unprotecting an item changes it at once. Red means FGK protects the item, which can still be moved and equipped. Gold means the client or another addon has locked it, which FGK cannot clear. Advisory and paused modes show no red padlock. More items show a padlock than before, because automatic protection counts.
- Item tooltips now say whether FGK protects your copy (`Protected: Yes (FGK)`, in red), on a separate line from real locks. `Locked: Yes` is now gold, matching its padlock.
- The protection shortcut is now Alt+Shift+left-click, because Polestar opens a guide on Alt+click. It is on by default for new profiles, and a saved choice is kept. Choose another combination, or turn it off, in FGK Admin or with `/fgk shortcut`. Shortcuts with Shift do nothing while a chat box is open, so Shift-click can still link items.
- Balance now counts toward automatic protection in the same way as the other specializations, whichever one is selected. Owned items on the Balance list, or rated best for Balance in their slot, become KEEP.

## 0.3.1 — existing baseline / corrections pending

The TOC at `source/ForeverGearKeeper.toc` identifies version 0.3.1. Existing source includes inventory scanning, gear categories, protection and review logic, optional-addon integrations, shopping lists and minimap/admin UI. This is a baseline observation, not a verified release history. Record each scoped correction here as it is implemented; do not backfill unverified history.

- Removed `Cached:` and `FGK policy:` from item tooltips. Actual lock status, review status, gear recommendations, set information, ownership counts, and acquisition history remain visible.
- Renamed Preview mode to Advisory. `/fgk lockmode advisory` selects it, and existing saved `preview` settings and the legacy command still work.
- Moved the repository's addon files into `source/`. The installed `ForeverGearKeeper/` layout stays the same.
- **Fixed items that could not be dragged, equipped or moved while FGK was enabled (P0-6).** FGK no longer locks items in any mode. The client's item lock blocks every use of an item, not only disposal. Pending owner confirmation in the live client.
- Protection no longer uses item locks. FGK cancels the destroy confirmation for a protected item, blocks right-click selling at a merchant, and blocks clicks on it with the Disenchant cursor. If a protected item is sold another way, FGK offers a Buy back button and never buys by itself. Trading, mailing and auctioning are not blocked. Pending owner confirmation in the live client. Advisory mode does nothing to items. Lock and Unlock buttons are now Protect and Unprotect. Saved per-copy decisions carry over.
- A saved Advisory choice is no longer switched to Automatic at login or by `/fgk guard on`. `/fgk lockmode automatic` selects protection, and `strict` and `context` remain as aliases.
- Removed the frames attached to item buttons, including the Alt-click overlay. The sale and disenchant guard uses one frame that covers only the item under the mouse, and only in those two situations. Alt-click now observes the client's own modified-click handler and never intercepts a click or drag.
- Inventory scans and Baganator redraws wait while an item is held. Item-data events from other addons no longer trigger rescans, and open bags no longer reclassify every item twice a second.
- Baganator padlocks and the To Vendor category now recognize the item locations that Baganator passes. Saved equipment sets now use the location function that WoW Forever provides.
- `/fgk lockstatus` counts the bag items that the client itself reports as locked, and says whether sale and disenchant blocking are available.
- Item rows in the FGK window show the item's icon, or a question mark when the client cannot identify the item yet.
- The bottom-left padlock on default and Baganator item buttons indicates a verified native lock. Inventory exports distinguish native lock status from FGK protection policy. Tooltips with an item GUID use that copy's status even when the hovered button shows an identical item.
- FGK pauses native AH requests when Auctionator's load status is unknown and stops pending scans when Auctionator loads. Baganator's To Vendor source requires a verified unlocked copy.
- Added validated release builds for the versioned ZIP and the identical `ForeverGearKeeper.zip` download, with SHA-256 checksums for both. GitHub Actions can publish the assets after explicit owner authorization for a matching version tag.
- The default combined backpack accepts indexed and button-only item iterators and can find visible slot buttons when the iterator is unavailable.
- Baganator refresh requests identify item widgets when the API supports it. `/fgk lockstatus` reports whether the FGK Small Lock widget is registered and active when Baganator exposes that information.
- Added thin horizontal dividers around the FGK tooltip section. They follow the tooltip width when its layout API is available.
