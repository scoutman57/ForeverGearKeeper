# Changelog

## 0.3.1 — existing baseline / corrections pending

The TOC at `source/ForeverGearKeeper.toc` identifies version 0.3.1. Existing source includes inventory scanning, gear categories, protection and review logic, optional-addon integrations, shopping lists and minimap/admin UI. This is a baseline observation, not a verified release history. Record each scoped correction here as it is implemented; do not backfill unverified history.

- Removed `Cached:` and `FGK policy:` from item tooltips. Actual lock status, review status, gear recommendations, set information, ownership counts, and acquisition history remain visible.
- Renamed Preview mode to Advisory. `/fgk lockmode advisory` selects it, and existing saved `preview` settings and the legacy command still work.
- Moved the repository's addon files into `source/`. The installed `ForeverGearKeeper/` layout stays the same.
- **Fixed items that could not be dragged, equipped or moved while FGK was enabled (P0-6).** FGK no longer locks items in any mode. The client's item lock blocks every use of an item, not only disposal. Pending owner confirmation in the live client.
- Protection now means one thing: FGK cancels the destroy confirmation for a protected item. It does not block selling, trading, mailing, auctioning or disenchanting. Advisory mode does nothing to items. Lock and Unlock buttons are now Protect and Unprotect. Saved per-copy decisions carry over.
- A saved Advisory choice is no longer switched to Automatic at login or by `/fgk guard on`. `/fgk lockmode automatic` selects protection, and `strict` and `context` remain as aliases.
- Removed all frames over item buttons, including the Alt-click overlay. Alt-click now observes the client's own modified-click handler and never intercepts a click or drag.
- Inventory scans and Baganator redraws wait while an item is held. Item-data events from other addons no longer trigger rescans, and open bags no longer reclassify every item twice a second.
- Baganator padlocks and the To Vendor category now recognize the item locations that Baganator passes. Saved equipment sets now use the location function that WoW Forever provides.
- `/fgk lockstatus` counts the bag items that the client itself reports as locked.
- The bottom-left padlock on default and Baganator item buttons indicates a verified native lock. Inventory exports distinguish native lock status from FGK protection policy. Tooltips with an item GUID use that copy's status even when the hovered button shows an identical item.
- FGK pauses native AH requests when Auctionator's load status is unknown and stops pending scans when Auctionator loads. Baganator's To Vendor source requires a verified unlocked copy.
- Added validated release builds for the versioned ZIP and the identical `ForeverGearKeeper.zip` download, with SHA-256 checksums for both. GitHub Actions can publish the assets after explicit owner authorization for a matching version tag.
- The default combined backpack accepts indexed and button-only item iterators and can find visible slot buttons when the iterator is unavailable.
- Baganator refresh requests identify item widgets when the API supports it. `/fgk lockstatus` reports whether the FGK Small Lock widget is registered and active when Baganator exposes that information.
- Added thin horizontal dividers around the FGK tooltip section. They follow the tooltip width when its layout API is available.
