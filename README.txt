FOREVER GEAR KEEPER 0.3.2 (real-account test build)
WoW Forever 1.60.1 / Interface 16001 / English client

IMPORTANT: Read TESTING.txt first. FGK does not lock items. Protected items can
always be moved, equipped, banked and switched by equipment sets. Protection
cancels the destroy confirmation for a protected item, and blocks right-click
selling and disenchanting it. It does NOT block trading, mailing, auctioning,
macros or other addons. Use Unprotect to exempt
one copy, /fgk guard off to pause protection, or /fgk lockmode advisory for
recommendations only. The notes below describe earlier releases; descriptions
of automatic locks and merchant guards there no longer apply.

INSTALL
Latest packaged release (available once a release with the ZIP is published):
  https://github.com/scoutman57/ForeverGearKeeper/releases/latest/download/ForeverGearKeeper.zip
Exit WoW and back up the existing addon folder and character SavedVariables.
Extract the ForeverGearKeeper folder into:
  World of Warcraft/_forever_/Interface/AddOns/
Use the actual Forever installation's Interface/AddOns directory if its name differs.
For a manual install from a repository checkout, copy the contents of source/
into Interface/AddOns/ForeverGearKeeper/. The installed folder must contain
ForeverGearKeeper.toc, the Lua files and Media/ directly.
Keep the client's WTF directory in place, then restart WoW.
Enable Forever Gear Keeper on the character selection AddOns screen.

FIRST RUN (Saphrag, level 60 Alliance, Leatherworking/Skinning)
1. /fgk opens the standalone window. It needs no external addon.
2. Open your character bank, wait for it to load, then click Scan bags.
   Bank data is cached per character and its timestamp appears in diagnostics.
   Open the bank again after changes. Mail, other characters and account-bank
   tabs are excluded from this bank scan.
3. Inventory shows KEEP, REVIEW, and SELL? (a possible low-level vendor candidate).
   Click an inventory row to manage exact-copy locks and FGK category assignments.
   No automatic vendoring,
   destruction, equipping, bidding, purchasing or auction posting is performed.
4. Gear: select Bear, Cat, Resto or All. These are ranked target lists, not a
   mathematical simulator. Every listed option remains protected even if a higher
   ranked item is owned. Equipped gear, saved equipment sets (if supported),
   Wildheart/Feralheart, explicit quest prerequisites and custom keeps are protected.
   Review random suffixes, resistance pieces, raid gear and special-use items.
   Non-listed high-level gear is intentionally REVIEW, not safe to sell.
5. Supplies: choose the role for raid night. The defaults cover ~3-4 hours.
   Click a row, change the quantity in the command box, then press Enter.
   Optional / competing buffs default to zero where practical. Protection potion
   quantities default to zero; set them according to your raid's encounter plan.
   All uses the maximum per-item requirement, not the sum across specs. Use one
   role for normal raid prep; check overlapping flask, food, oil and elixir buffs.
6. At the Auction House, click Scan AH. Keep the AH open until the chat message
   reports completion. This uses C_AuctionHouse.ReplicateItems, not a legacy API.
   A conservative 15-minute request cooldown is imposed; server throttling may
   be different. The snapshot may omit uncached names. Missing price is not proof
   of no listings. Old data remains if the request fails or returns zero rows.
7. Shopping shows outstanding quantities after subtracting bags/equipped and the
   cached bank. Vendor/farm/group supplies are labeled separately from AH items.
   Click an AH supply row to request a name search. If the Blizzard Buy tab does
   not display those results, enter the displayed item name in its search box.
   Market shows watched gear and prerequisite listings, minimum unit price and
   available quantity; Gear shows source details and known AH prices.
   Estimates walk the observed price tiers; noncommodity stack rounding, changing
   auctions, own-auction visibility and stale data can affect the actual total.
   Retrieve bank stock before buying. No gold is spent automatically.
8. Export opens a selectable text report; Ctrl+A / Ctrl+C to copy it. Inventory
   export covers evaluated gear, not every junk or reagent stack.

COMMANDS
/fgk                              Open/close panel
/fgk scan                         Refresh bags/equipped and open bank
/fgk ah                           Request full AH snapshot
/fgk search Major Mana Potion     Request an AH browse query
/fgk keep Wildheart Bracers       Manually protect by name (item links accepted)
/fgk unkeep Item Name             Remove manual protection only
/fgk target Item Name             Add custom protected / AH-watched target
/fgk untarget Item Name           Remove custom target
/fgk qty Major Mana Potion = 25   Set selected role's target (select Resto or Cat)
/fgk extra Greater Fire Protection Potion = 10  Add/override custom supply target
/fgk extra Item Name = 0          Disable custom supply target
/fgk shortcut ctrl+shift          Change the protection shortcut; also on or off
/fgk help                         Command summary

DATA AND LIMITS
- Pre-raid lists hold up to five items per slot for Bear, Cat, Resto and Balance.
  FGK combines five WoW Forever guides, linked below; no single guide publishes
  this exact order. The Gear list shows each guide's own placement. Horde versions
  of a reward count as the listed Alliance item.
- A red padlock means FGK protects the item; it can still be moved and equipped.
  Alt+Shift+left-click toggles it. Pick another combination, or Off, in FGK Admin
  (right-click the minimap button). Shortcuts with Shift do nothing while a chat
  box is open. A gold padlock is a real lock from the client or another addon.
  The tooltip has a line for each: Protected for FGK, Locked for real locks.
- Pre-raid lists and "Owned estimate" are separate. The estimate only compares
  gear you own. Neither one ever assigns an item to a gear set.
- Bears and cats get their weapon's DPS and ignore its speed in WoW Forever, so
  the owned estimate does the same.
- Some listed items need a profession to make or wear; the row says so. Druid only,
  and random-suffix items match by English name.
- Some quests compete: Mark of Tyranny vs Blackhand's Breadth; Fordring's Seal
  vs Mark of Fordring; Horn of Ve'han vs Ring of Nature's Cycles. Do not pursue
  already forfeited quest rewards. Ranked rows can be alternatives, not simultaneous
  equip sets. Two ring/trinket alternatives can overlap. The addon protects them
  but does not solve unique-equipped rules or simulate set bonuses.
- Horn of Ve'han and Wildheart Bracers are protected by the data; actual possession
  is determined from inventory rather than hardcoded acquisition flags.
- Manual keeps are name-based; all copies are protected. Exact English-name
  matching may miss renamed/suffix variants, which should be reviewed.
- Optional consumables and raid-dependent quantities need human selection; the
  preset is a shopping plan, not a rule that all buffs stack.
- Tested offline with Lua 5.4 and mock WoW API: load, protection, quantity changes,
  pricing tiers and UI opening. NOT yet tested in the live Forever client; bank
  tab accessibility, auction scan results, UI appearance and item names need
  in-game validation. If there is an error, /console scriptErrors 1 then /reload,
  and report the error text. The source is editable Lua; no network access.

REFERENCE LINKS
https://wowaddons.gg/forever-api/C_AuctionHouse
https://wowaddons.gg/forever-api/C_Container
https://wowaddons.gg/forever-api/BagIndexConstants
https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-tank
https://www.wowhead.com/forever/guide/classes/druid/restoration/bis-gear
https://www.wowhead.com/forever/guide/classes/druid/feral/bis-gear-dps
https://www.wowhead.com/forever/guide/classes/druid/balance/bis-gear
https://www.wowhead.com/forever/guide/classes/druid/balance/stat-priority-pve-dps
https://www.wowhead.com/forever/guide/classes/druid/balance/enchants-consumables-pve-dps
https://www.method.gg/wow-forever/class-guides/feral-dps-druid/bis-gear-and-stats
https://www.method.gg/wow-forever/class-guides/feral-tank-druid/bis-gear-and-stats
https://www.method.gg/wow-forever/class-guides/restoration-druid/bis-gear-and-stats
https://www.method.gg/wow-forever/class-guides/balance-druid/bis-gear-and-stats
https://www.icy-veins.com/wow-forever/feral-druid-melee-dps-and-tank-pve-gear-best-in-slot
https://www.icy-veins.com/wow-forever/restoration-druid-healer-pve-gear-best-in-slot
https://www.icy-veins.com/wow-forever/balance-druid-ranged-dps-pve-gear-best-in-slot
https://conquestcapped.com/guides/wow-forever/wow-forever-feral-tank-druid-bis/
https://conquestcapped.com/guides/wow-forever/wow-forever-feral-druid-bis/
https://conquestcapped.com/guides/wow-forever/wow-forever-restoration-druid-bis/
https://conquestcapped.com/guides/wow-forever/wow-forever-balance-druid-bis/
https://mobalytics.gg/wow-forever/bis-lists/feral-druid-tank
https://mobalytics.gg/wow-forever/bis-lists/feral-druid-dps
https://mobalytics.gg/wow-forever/bis-lists/restoration-druid
https://mobalytics.gg/wow-forever/bis-lists/balance-druid
https://worldofwarcraft.blizzard.com/en-gb/news/24301515/world-of-warcraft-forever-class-deep-dives-hunter-and-druid
https://www.wowhead.com/forever/guide/classes/druid/feral/enchants-consumables-pve-tank
https://www.wowhead.com/forever/guide/classes/druid/feral/enchants-consumables-pve-dps


VERSION 0.2.0 - PROTECTION & INVENTORY MARKERS
- /fgk protection opens the Protection tab. Click a row to toggle manual keep.
  Automatic rules remain in force even after a manual keep is removed.
  /fgk keep ITEM and /fgk unkeep ITEM also accept pasted item links.
- All positive resistance stats are protected by default, for current and future raids.
- Tools (including Graverobber's Shovel, item 273817, torches, fishing poles,
  skill-increasing equipment), cosmetic items, quest items, and detected equipment
  use/proc effects are protected. Unrecognized gear is REVIEW, not auto-sold.
- Default bag/bank icons: green K = keep, yellow ? = review, orange S? = possible
  sell candidate. The blue xN counter shows total same-name items across equipped,
  carried and last-scanned character bank. Open the bank to refresh its count.
- Tooltips show reasons, quantities by location, bank timestamp, first seen and
  first recorded self-loot (English loot chat). Initial inventory is a baseline,
  not loot history. No addon can reconstruct all pre-installation loot history.
- Merchant guard: overlays the supported default bag item buttons at NPC vendors
  to intercept clicks on KEEP and REVIEW items. It is not a permanent Blizzard
  item lock and cannot guarantee prevention via other addons, scripts, keybinds,
  AH, mail, trade or deletion. It also blocks moving those items while the merchant
  is open. Close the vendor to move/equip; /fgk guard off disables the guard,
  /fgk guard on restores it. It never automatically sells anything.
- Duplicate copies remain protected conservatively (e.g., both Wildheart Bracers
  and both Shadowcraft Belts). Per-copy release/quantity rules are not implemented.
- Tested with a Lua mock harness, not the live client. Third-party bag addons
  and gamepad selling are not supported by the guard. English tooltips required
  for text-based detection. Bank counts are cached, mail and account banks excluded.

VERSION 0.2.1 - TOOLTIP LABEL
- Display Lock: Enabled / Lock: Disabled instead of merchant-click guard wording.
- Lock is still a vendor-click safeguard, not a permanent client item lock.

v0.2.2: Baganator and native AH Favorites
- /fgk vendor opens a per-copy review list. Click an eligible live item to
  approve or undo. Approval is stored by item GUID + exact link. Any KEEP
  rule overrides approval. No automatic selling or automatic approval.
- Baganator optional integration registers a virtual item-set source named
  To Vendor and a FGK Protection corner widget. In Baganator categories
  enable equipment-set categories (and the FGK source if selectable); use
  To Vendor as the category. Do not use bulk sale on unrelated categories.
  If your installed Baganator version does not expose these APIs, FGK's
  own Vendor tab remains available. Cached/offline bank rows are not
  eligible for category membership. This is not a real equipment set.
- /fgk favorites opens missing AH-buyable gear and raid consumable targets.
  Open AH, select Bear/Cat/Resto/All, Scan AH, then click the top Add row or
  a single target. /fgk favorite adds the selected-spec list; /fgk favorite
  Item Name adds a single target if its key is available. Use a normal AH
  exact-name search for an item if its key is unresolved. The addon adds
  favorites, never removes or buys anything, and stops at the native cap.
  It prioritizes missing consumables. Wildheart prerequisites may need
  manual removal after completing their upgrade quests.
- Baganator's own bulk selling and locking are not intercepted by the
  default bag vendor click guard. Use the To Vendor category and inspect
  it first. Exact live Baganator integration still requires in-game test.


v0.2.3: Class eligibility before gear protection
- Druid mail, plate, shields and incompatible weapon subclasses are UNUSABLE
  (X icon); explicit tooltip class restrictions are also checked.
- Class-ineligible items never receive an automatic or manual FGK vendor lock,
  even if they have a set ID, resistance or a proc. They are not auto-sold or
  auto-approved. BoE gear is flagged for AH review before vendor approval.
- Usable resistance gear, tools, set pieces and existing BiS rules remain
  protected. Level and weapon-training requirements are not permanent class
  restrictions. Cached bank entries use instant metadata where available.
- Druid weapon/armor compatibility is explicit; other classes currently use
  explicit tooltip class restrictions only. Requires live client validation.

Mailbox tracking (v0.2.3):
- Open mailbox to refresh inbox attachments; MAIL_INBOX_UPDATE triggers scan.
- Mail tab (/fgk mail), Inventory and Gear show unclaimed attachments separately.
- Cached mailbox timestamps, partial-inbox warning, COD and sender in Mail tab.
- Per-item first/last observed mail history is retained; it is not loot history.
- Mail quantities are excluded from usable ownership and shopping calculations; collect first.
- Druid cloth and leather both eligible. Class-ineligible gear is unlocked even if a set piece.
- No automatic mail collection, deletion, auctioning or vendoring.

0.2.4: AH workflow
Open Blizzard's Buy tab, choose Bear/Cat/Resto/All and click Scan AH to search missing shopping targets (not the whole auction house). The status displays request progress, latest actual price observation, responses and failures. Do not run other AH searches during a scan. Click Stop AH to cancel. Browse results contain lowest advertised price only; shopping subtotal excludes these unconfirmed quantity estimates. Add AH Favorites searches unresolved item names and adds exact observed keys, preserving existing favorites; favorites are not purchases. Individual rows on Favorites do the same for a single target. /fgk favorite [item], /fgk ah, /fgk ahstop. Legacy full scan is available via /fgk fullscan for diagnostics only and may not respond on Forever. No saved variables reset.

0.2.5: Auctionator compatibility hotfix
With Auctionator loaded, FGK never sends browse, pagination, or full-scan requests. Scan AH reads available Auctionator cached prices through the public API; unknown prices stay unknown. Cached prices are not live offers. In Blizzard Buy, manual searches can supply exact item keys for explicit Favorites additions. FGK will not automatically search unresolved favorites while Auctionator is loaded. Without Auctionator, FGK searches only in the visible Blizzard Buy tab and stops continuing when that tab is left. Stop AH or close the AH before switching to another addon. No changes to Auctionator settings, postings, or FGK saved history.

0.2.6 - More selective protection
- Removed permanent protection for the old personal gear snapshot and blanket set-ID protection.
- BiS ranks 1-3, saved/equipped sets, manual keeps, Wildheart/Feralheart, Shadowcraft, resistance, and actual utility remain protected.
- Best owned ordinary gear estimated independently for Bear/Cat/Resto, using available live item stats; not a simulator. Missing stats or unknown effects are REVIEW.
- Ordinary combat spells/procs do not alone imply utility. Set bonus text is excluded from utility/resistance parsing.
- Reviewed obsolete gear becomes SELL? only while listed replacements are owned. Ordinary armor comparisons are advisory. No auto-sale or automatic vendor approval.
- REVIEW is unlocked by default; /fgk reviewlock on restores the cautious review guard; /fgk reviewlock off disables it. KEEP remains protected.
- Inventory clicks no longer silently create manual keeps; manage those in Protection. Existing explicit manual keeps remain.
- Auctionator behavior and SavedVariables remain unchanged.

0.2.7 - Compact item tooltip history
- One FGK owned line with Bags / Bank / Mail; equipped copies count in the
  displayed total without their own count. Unclaimed mail counts in this
  tooltip total only; gear and shopping calculations still exclude it.
- Never looted is shown only when there is no recorded sighting, loot, mail
  history, or currently known possession. It describes FGK knowledge only.
- First seen and actual first-loot timestamps remain distinct. Existing
  saved loot event counts, baseline flags, and mail history are unchanged.
- Cache timestamps follow history; open bank/mail do not show cached labels.
- Tooltip-only update. Bank completeness, missing inventory diagnosis and
  resistance classification are not changed in this release.

0.2.8 - Actual resistance and export formatting
- Physical armor (RESISTANCE0_NAME) is not elemental resistance. Actual named
  resistance stats and flat tooltip bonuses are protected; set and proc text
  does not establish intrinsic resistance. The reason lists detected schools
  and amounts; duplicate API aliases are not added together.
- Armor is included in stat-based equipment comparisons using its actual API key.
- Recipes and ammunition are excluded from wearable gear scores. Existing
  manual, set, utility, and other independent protection reasons remain.
- Export headers read the installed TOC version automatically; inventory,
  protection, gear and supply/shopping count fields use Bag | Bank | Mail
  in exports. Bag includes equipped copies; shopping still excludes mail.
- Existing history and Auctionator integration unchanged. Full stat exports
  and bank scan completeness validation remain future work.

0.3.0 — Gear categories, tooltip cleanup and experimental native locks
- See TESTING.txt for setup, commands, testing and limitations.
- Original implementation using native game APIs and existing FGK modules.
- Existing character SavedVariables preserved with additive schema version 1.
- Separate gear recommendations, named native sets, manually assigned FGK sets,
  individual overrides and live native lock status. Small bottom-left padlock.
- Raw item API stats, tooltip text, item IDs, enchant IDs, suffix IDs and set IDs
  in inventory exports when available. Partial bank preservation and diagnostics.

0.3.1 — Actual lock status, manual review decisions and minimap controls
- Native lock status is gold for Yes, grey for No or Unknown.
- Review status remains separate from the actual native lock; internal protection
  policy is unchanged.
- Per-copy review decisions are advisory; no automatic selling/disenchanting.
- Admin button and /fgk admin toggle the saved minimap button; /fgk minimap on restores it.
- Minimap left-click opens FGK, right-click opens Admin, drag repositions.
- External lock source cannot be reliably attributed by current native API.

0.3.1 tooltip and Advisory corrections:
- Item tooltips omit Cached, bank/mail snapshot timestamps and FGK policy lines
  in every locking mode. Internal caches and snapshot timestamps are retained.
- Actual lock status and source remain: gold Yes, grey No or
  Unknown. Review status, recommendations, recommended/assigned/saved gear sets,
  inventory ownership and acquisition history remain visible.
- Preview is now named Advisory. Use /fgk lockmode advisory; the legacy
  /fgk lockmode preview command and saved preview value remain compatible.
  Superseded: 0.3.1 no longer uses native item locks (see the top of this file).
