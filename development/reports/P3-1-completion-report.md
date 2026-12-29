# P3-1 — Pre-raid ranking data completion report

- Date: 2026-12-29
- Target version: 0.3.2 (no version change; the owner did not ask for one)
- Branch / starting HEAD: `main` / `a5bd345`
- Prerequisites reviewed: AGENTS.md, plan, P3-1 prompt, P0-6 report, runtime Lua. P2-3 is not done; the owner asked for this work directly.
- Status: **partial. Druid pre-raid lists are built and tested offline. Raid-phase lists (FGK-025) are not started. Not tested in the live client.**

## Scope and decisions

- Five guides were read in full for Bear, Cat, Restoration and Balance: Wowhead, Icy Veins, Method, Conquest Capped and Mobalytics. Page dates and addresses are in [BIS_SOURCES.md](../BIS_SOURCES.md).
- The guides disagree, so FGK's order is a points total across all five. It is FGK's summary, not any guide's own ranking. Each row keeps every guide's placement, in the data and in the Gear list.
- One result to know about: Warpwood Bracers rank first for Cat wrists although no guide puts them first. Three guides put them second. Forest Stalker's Bracers are one point behind.
- Raid drops, tier tokens and raid-crafted tier pieces are excluded for all four specializations.
- Rankings match by item ID when both sides have one. Random-suffix items also need the listed suffix.
- Blizzard states that bears and cats take their weapon's DPS, with a fixed attack speed. Weapon DPS therefore scores as 14 attack power in both feral profiles, and speed is not scored. Bear now uses Wowhead's published tank weights. Cat's other weights are unchanged estimates.
- Pre-raid lists and the owned estimate stay separate in the data, tooltips, exports and views. Neither assigns items to a set.

## Files changed

- Runtime: `source/Data.lua` (gear tables only) and `source/Core.lua`.
- Data: `development/bis/guides.py` (what each guide lists), `items.json` (checked item facts), `build.py` (generator).
- Tests: new `test_bis_data.py`; `p0-6.lua` extended; `p0-1.lua` and `p0-3.lua` now use the real item ID.
- Documents: BIS_SOURCES, changelog, plan, README, TESTING, development README.

## Acceptance criteria

| Criterion | Result | Evidence |
|---|---|---|
| FGK-053: up to five pre-raid items per slot and specialization | Pass offline | 334 rows. Bear and Cat idols have three; Restoration two-handers and off-hands have four |
| Several guides used and disagreements shown | Pass offline | BIS_SOURCES.md; `test_bis_data.py` |
| Item IDs, names, stats, effects and set bonuses checked | Pass | 276 ranked items compared with Wowhead's WoW Forever tooltips on 2026-12-29 |
| Forever feral weapon rule | Pass offline | "feral weapons are rated by weapon DPS and not by speed" |
| Pre-raid separate from owned estimate; no automatic assignment | Pass offline | "a listed item stays only a suggestion" |
| FGK-024: other classes | Pending | Not in this request |
| FGK-025: raid-phase lists | Pending | Not started |

## Verification

- `lua development/tests/p0-1.lua`, `p0-2`, `p0-3`, `p0-6` with Lua 5.4.8: 21, 17, 15 and 52 passed, 0 failed.
- `python3 -m unittest discover -s development/tests -p 'test_*.py'` with Python 3.11.8: 21 passed.
- `python3 development/bis/build.py --check`: rankings match their sources.
- `luac -p` 5.1.5 on every runtime file: no errors. `git diff --check`: clean.
- Five deliberate faults were each caught: name-only matching, ignored suffix, low weapon DPS weight, name-only ownership and a raid source.
- The transcription was compared with the saved guide pages. That found and fixed 22 missing entries, which reordered Bear trinkets and Restoration feet. A test also caught one wrong suffix.
- Not run: anything in the live client. The owner steps are "PRE-RAID LIST TEST" in TESTING.txt.

## Compatibility and safety

- SavedVariables format, assignments, overrides and manual protection are unchanged.
- More owned items become KEEP because the lists are longer. Nine items left the lists and lose that reason to be kept; the changelog names them.
- Protection still recognizes listed items by name, so a lower-level version of a listed item stays protected although it is no longer ranked.
- No new network, auction or item actions. Development files are not in the install ZIP.

## Remaining work / blockers

- Owner live test, including whether the client reports hit and crit as ratings or percentages. The owned estimate assumes percentages.
- Guide lists change. Rerun the generator after updating `guides.py`.
- Where Malleable Essence of Nature drops is unverified, so Idol of Swiftness and Elderwild Waistcord may not be practical before raiding.
- Some rows have no acquisition source because no guide gives one. They say so.

## Git and handoff

- Implementation commit: `8886786`. This report and its commit are separate.
- Recommended next: owner live test, then P2-1.
