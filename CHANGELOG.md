# Changelog

## 0.3.1 — existing baseline / corrections pending

The TOC at `source/ForeverGearKeeper.toc` identifies version 0.3.1. Existing source includes inventory scanning, gear categories, protection and review logic, optional-addon integrations, shopping lists and minimap/admin UI. This is a baseline observation, not a verified release history. Record each scoped correction here as it is implemented; do not backfill unverified history.

- Removed `Cached:` and `FGK policy:` from item tooltips. Actual lock status, review status, gear recommendations, set information, ownership counts, and acquisition history remain visible.
- Renamed Preview mode to Advisory. `/fgk lockmode advisory` selects it, and existing saved `preview` settings and the legacy command still work.
- Moved the repository's addon files into `source/`. The installed `ForeverGearKeeper/` layout stays the same.
- The bottom-left padlock on default and Baganator item buttons now indicates a verified native lock. Inventory exports distinguish native lock status from FGK protection policy. Tooltips with an item GUID use that copy's status even when the hovered button shows an identical item.
- FGK pauses native AH requests when Auctionator's load status is unknown and stops pending scans when Auctionator loads. Baganator's To Vendor source requires a verified unlocked copy. Native lock release also respects combat lockdown during logout.
- Added validated release builds for the versioned ZIP and the identical `ForeverGearKeeper.zip` download, with SHA-256 checksums for both. GitHub Actions can publish the assets after explicit owner authorization for a matching version tag.
- Automatic native protection is now the default. FGK's Unlock button releases FGK's lock and exempts that item copy across scans and reloads. Lock and Automatic restore the chosen protection. Existing per-copy overrides and explicit protection-off settings are preserved.
- Manual Lock, Unlock and Automatic actions now report the item and native lock result in chat. Deferred or unverified changes are identified separately.
- The default combined backpack accepts indexed and button-only item iterators and can find visible slot buttons when the iterator is unavailable.
- Baganator refresh requests identify item widgets when the API supports it. FGK lock status reports whether the FGK Small Lock widget is registered and active when Baganator exposes that information.
- Added thin horizontal dividers around the FGK tooltip section. They follow the tooltip width when its layout API is available.
