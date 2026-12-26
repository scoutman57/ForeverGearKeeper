# Changelog

## 0.3.1 — existing baseline / corrections pending

The TOC at `source/ForeverGearKeeper.toc` identifies version 0.3.1. Existing source includes inventory scanning, gear categories, protection and review logic, optional-addon integrations, shopping lists and minimap/admin UI. This is a baseline observation, not a verified release history. Record each scoped correction here as it is implemented; do not backfill unverified history.

- Removed `Cached:` and `FGK policy:` from item tooltips. Actual lock status, review status, gear recommendations, set information, ownership counts, and acquisition history remain visible.
- Renamed Preview mode to Advisory. `/fgk lockmode advisory` selects it, and existing saved `preview` settings and the legacy command still work.
- Moved the repository's addon files into `source/`. The installed `ForeverGearKeeper/` layout stays the same.
