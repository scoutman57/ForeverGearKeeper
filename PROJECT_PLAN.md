# ForeverGearKeeper — Project plan

The current version is v0.3.2 in `source/ForeverGearKeeper.toc`. The plan tracks 54 numbered addon items and the P0-0 repository organization task. Existing Lua features should be retained, not rewritten without evidence. Later release numbers are proposed.

Checkboxes are evidence-based; completion reports distinguish code/static checks from owner live testing. Milestone dependencies and prompts are indexed in AGENT_PROMPTS.md.

## v0.3.1 — Corrections and stabilization

- [x] P0-0 — Project Organization. Move the addon runtime into `source/`, update repository references, and reserve `scripts/`, `.github/workflows/` and Git-ignored `dist/` for release tooling and outputs. See the [P0-0 completion report](development/reports/P0-0-completion-report.md).

- [x] FGK-001 — Remove the Cached: tooltip line. (P0-1)

- [x] FGK-002 — Remove the FGK policy: tooltip line. (P0-1)

- [x] FGK-003 — Rename Preview mode to Advisory, preserving existing settings. (P0-1)

P0-1 is verified by source review and mocked regression tests. Owner live verification is pending. See [P0-1 completion report](development/reports/P0-1-completion-report.md).

- [x] FGK-004 — Verify Locked: Yes/No, colors and lock ownership. (P0-2)

- [x] FGK-005 — Verify lock icon remains bottom-left. (P0-2)

- [x] FGK-006 — Verify Needs Review is independent of lock status. (P0-2)

- [x] FGK-007 — Verify minimap button and administrative panel. (P0-2)

P0-2 is verified by source review and mocked regression tests. Owner live verification is pending. See the [P0-2 completion report](development/reports/P0-2-completion-report.md).

- [x] FGK-008 — Test compatibility without Forever Gear Lock installed. (P0-3)

P0-3 is verified by source review and mocked regression tests. The owner live-client matrix remains pending for P0-5. See the [P0-3 completion report](development/reports/P0-3-completion-report.md).

- [x] FGK-049 — Implement reusable GitHub release packaging and automation. (P0-4)
  - [x] Build `dist/ForeverGearKeeper-v0.3.1.zip` and an identical `dist/ForeverGearKeeper.zip` for the permanent latest-release download. Place the validated TOC and required runtime files from `source/` directly inside a single `ForeverGearKeeper/` archive root.
  - [x] Validate TOC version, file references, Lua syntax, archive layout and identical contents. Test failure paths.
  - [x] Add a tag-triggered GitHub Actions workflow that attaches both ZIPs and their SHA-256 checksums to the corresponding release after validation.
  - [x] Document installation, release notes and the explicit owner-controlled publication process.

P0-4 passed local and GitHub branch validation. The publishing path was tested with mocks. Live acceptance and publication remain pending, and the existing `v0.3.1` tag requires owner resolution. See the [P0-4 completion report](development/reports/P0-4-completion-report.md).

- [ ] FGK-009 — Package and test on the real account. Publish both validated ZIPs only after explicit owner approval. (P0-5)

P0-5 local archives have been rebuilt and validated with the owner-requested automatic protection and per-copy Unlock. The owner test matrix, installation and rollback steps are in the [P0-5 report](development/reports/P0-5-completion-report.md). Owner live verification, acceptance and publication remain pending.

- [ ] FGK-051 — **Release blocker.** Restore normal inventory use while FGK is enabled. (P0-6)
  - [x] Remove native item locks and frames over item buttons.
  - [x] Add regression tests that fail on the previous runtime.
  - [x] Build matching local ZIPs and checksums.
  - [ ] Owner confirms moving, equipping, banking, set switching and looting in the live client.

P0-6 replaces the automatic native protection described in P0-2 and P0-5. See the [audit](development/reports/P0-6-engineering-audit.md) and [completion report](development/reports/P0-6-completion-report.md).

## v0.4.0 — Gear categories and equipment management

- [ ] FGK-010 — Verify automatic creation of class-specific gear categories. (P1-1)

- [ ] FGK-011 — Support manual assignment to multiple gear categories. (P1-1)

- [ ] FGK-012 — Improve Add to Gear Set functionality. (P1-2)

- [ ] FGK-013 — Verify native equipment manager integration. (P1-2)

- [ ] FGK-014 — Improve category creation, renaming and deletion. (P1-3)

- [ ] FGK-015 — Detect duplicate and obsolete equipment assignments. (P1-3)

- [ ] FGK-016 — Improve gear recommendations without automatic assignments. (P1-3)

## v0.5.0 — Inventory and protection

- [ ] FGK-017 — Improve inventory scanning across bags, bank and equipment. (P2-1)

- [ ] FGK-018 — Improve mail attachment inventory tracking. (P2-1)

- [ ] FGK-019 — Investigate account-wide and alternate-character inventory. (P2-1)

- [ ] FGK-020 — Verify persistent GUID-based item protection. (P2-2)

- [ ] FGK-021 — Test selling, auctioning, trading and disenchanting protection. (P2-2)

- [ ] FGK-052 — Protect against accidental selling and disenchanting without locking items. Moved into v0.3.1 at the owner's request. (P0-6)
  - [x] Build the merchant and Disenchant guard, with offline tests.
  - [ ] Owner live test.
  - [ ] Decide whether trading, mailing and auctioning need a guard. (P2-2)
  - [x] Padlock follows FGK protection and responds at once to a configurable left-click shortcut (Alt+Shift by default): red for FGK, gold for a real lock. Offline tests only; owner live test pending.

- [ ] FGK-022 — Improve duplicate gear and replacement detection. (P2-2)

- [ ] FGK-023 — Verify Baganator and Syndicator interoperability. (P2-3)

## v0.6.0 — Gear intelligence and BiS

- [ ] FGK-024 — Expand verified WoW Forever BiS datasets. (P3-1)
  - [x] Druid pre-raid lists for all four specializations, with checked item IDs and sources.
  - [ ] Other classes, and owner live test.

- [ ] FGK-025 — Support pre-raid and raid-phase gear recommendations. (P3-1)

- [ ] FGK-053 — Extend pre-raid rankings from three to five per slot, from verified sources. (P3-1)
  - [x] Up to five per slot from five guides, with offline tests. Idols (Bear, Cat) and Resto two-handers and off-hands have fewer because the guides list fewer.
  - [ ] Owner live test.

- [ ] FGK-054 — Add a Balance ranking list and working specialization views. Moved into v0.3.2 at the owner's request.
  - [x] Add the sourced pre-raid list, buttons, highlight and saved selection, with offline tests.
  - [ ] Owner live test.

- [ ] FGK-026 — Improve specialization-specific stat scoring. (P3-2)

- [ ] FGK-027 — Identify resistance, utility and encounter-specific gear. (P3-2)

- [ ] FGK-028 — Investigate completed quests and unavailable quest rewards. (P3-3)

- [ ] FGK-029 — Separate gear upgrades from items safe to sell. (P3-3)

- [ ] FGK-030 — Expand support to additional classes. (P3-4)

## v0.7.0 — Acquisition and auction house

- [ ] FGK-031 — Improve gear shopping lists. (P4-1)

- [ ] FGK-032 — Verify Auctionator compatibility. (P4-1)

- [ ] FGK-033 — Improve native auction house favorites. (P4-1)

- [ ] FGK-034 — Track estimated acquisition costs. (P4-2)

- [ ] FGK-035 — Identify gear acquisition sources and alternatives. (P4-2)

## v0.8.0 — User interface and configuration

- [ ] FGK-036 — Improve administrative dashboard. (P5-1)

- [ ] FGK-037 — Add inventory filtering and search. (P5-1)

- [ ] FGK-038 — Add category and specialization filters. (P5-1)

- [ ] FGK-039 — Improve review queue and bulk review workflows. (P5-2)

- [ ] FGK-040 — Add configurable tooltip sections. (P5-2)

- [ ] FGK-041 — Improve inventory and gear-set exports. (P5-2)

## v0.9.0 — Quality assurance

- [ ] FGK-042 — Audit performance and event handling. (P6-1)

- [ ] FGK-043 — Validate SavedVariables migrations. (P6-1)

- [ ] FGK-044 — Develop regression and Lua syntax tests. (P6-2)

- [ ] FGK-045 — Test addon compatibility and failure handling. (P6-2)

- [ ] FGK-046 — Complete documentation and installation instructions. (P6-2)

## v1.0.0 — Public stable release

- [ ] FGK-047 — Complete real-account beta testing. (P7-1)

- [ ] FGK-048 — Resolve release-blocking defects. (P7-1)

- [ ] FGK-050 — Prepare CurseForge distribution. (P7-2)
