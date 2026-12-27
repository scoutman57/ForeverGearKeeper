-- Run from the repository root with lua development/tests/p0-2.lua.
-- An optional argument points to a different runtime directory for comparison.
local source = (arg[1] or 'source') .. '/'
local link = 'item:90001 [Bleak Howler Armguards]'
local passed, failed = 0, 0

local function setup(saved)
 local addon, frames, widgets = {}, {}, {}
 local slots = {[1] = 'bag-a', [2] = 'bag-b'}
 local locked, unlocks = {['bag-b'] = true}, {}
 local messages, tooltipLines = {}, {}
 local combat = false
 local noop = function() end
 local methods = {}
 local function frame(kind, name, parent)
  local f = setmetatable({
   kind = kind, name = name, parent = parent, events = {}, scripts = {}, shown = true,
  }, {__index = function(_, key) return methods[key] or (key:match('^Set') and noop or nil) end})
  frames[#frames + 1] = f
  return f
 end
 function methods:RegisterEvent(event) self.events[event] = true end
 function methods:RegisterForClicks(...) self.clicks = {...} end
 function methods:RegisterForDrag(...) self.dragButtons = {...} end
 function methods:SetScript(script, handler) self.scripts[script] = handler end
 function methods:GetName() return self.name end
 function methods:GetParent() return self.parent end
 function methods:Show() self.shown = true end
 function methods:Hide() self.shown = false end
 function methods:SetShown(shown) self.shown = shown end
 function methods:IsShown() return self.shown end
 methods.IsVisible = methods.IsShown
 function methods:SetChecked(value) self.checked = value end
 function methods:GetChecked() return self.checked end
 function methods:SetPoint(...) self.point = {...} end
 function methods:ClearAllPoints() self.point = nil end
 function methods:SetTexture(texture) self.texture = texture end
 function methods:SetText(text) self.text = text end
 function methods:GetFrameLevel() return 1 end
 function methods:GetStringHeight() return 12 end
 function methods:GetWidth() return 120 end
 function methods:GetHeight() return 120 end
 function methods:GetCenter() return 100, 100 end
 function methods:GetEffectiveScale() return 1 end
 methods.EnableMouse = noop
 methods.UpdateScrollChildRect = noop
 function methods:CreateFontString() return frame('FontString', nil, self) end
 function methods:CreateTexture() return frame('Texture', nil, self) end
 local bags = frame('Frame')
 local bagButton = frame('Button', nil, bags)
 function bags:EnumerateValidItems()
  local nextButton = bagButton
  return function() local button = nextButton; nextButton = nil; return button end
 end
 function bagButton:GetBagID() return 0 end
 function bagButton:GetID() return 1 end
 local stackCount = bagButton:CreateFontString()
 stackCount:SetPoint('BOTTOMRIGHT')
 stackCount:SetText('1')
 local function slotLocation(_, bag, slot)
  return {bag = bag, slot = slot, GetBagAndSlot = function(self) return self.bag, self.slot end,
   IsBagAndSlot = function() return true end}
 end
 local tooltip = frame('GameTooltip')
 function tooltip:SetOwner(owner) self.owner = owner; tooltipLines = {} end
 function tooltip:GetOwner() return self.owner end
 function tooltip:AddLine(text, r, g, b) tooltipLines[text] = {r, g, b} end
 local env = setmetatable({
  ForeverGearKeeperDB = saved, SlashCmdList = {}, UISpecialFrames = {},
  UIParent = frame('Frame'), Minimap = frame('Minimap'), GameTooltip = tooltip,
  ContainerFrameCombinedBags = bags, C_Timer = {After = function(_, run) run() end},
  CreateFrame = frame, GetCursorPosition = function() return 100, 200 end,
  print = function(message) messages[#messages + 1] = message end,
  time = function() return 1700000000 end, date = os.date,
  UnitClass = function() return 'Druid', 'DRUID' end,
  GetInventoryItemLink = function() end,
  InCombatLockdown = function() return combat end,
  Enum = {TooltipDataType = {Item = 1}},
  TooltipDataProcessor = {AddTooltipPostCall = function(_, handler) addon.postTooltip = handler end},
  ItemLocation = {CreateFromBagAndSlot = slotLocation},
  C_Container = {
   GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end,
   GetContainerItemInfo = function(bag, slot)
    if bag == 0 and slots[slot] then return {hyperlink = link, stackCount = 1} end
   end,
  },
  C_Item = {
   GetItemInfo = function() return 'Bleak Howler Armguards', link, 3, 60, nil, nil, nil, nil, 'INVTYPE_WRIST', nil, 1, 4 end,
   GetItemGUID = function(loc) if loc.bag == 0 then return slots[loc.slot] end end,
   IsLocked = function(loc) return locked[slots[loc.slot]] == true end,
   LockItem = function(loc) locked[slots[loc.slot]] = true end,
   UnlockItem = function(loc)
    local guid = slots[loc.slot]
    unlocks[#unlocks + 1] = guid
    locked[guid] = nil
   end,
  },
  Baganator = {API = {
   RegisterCornerWidget = function(_, key, update, init, options)
    widgets[key] = {update = update, init = init, options = options}
   end,
  }},
 }, {__index = _G})
 env._G = env
 for line in io.lines(source .. 'ForeverGearKeeper.toc') do
  if line:match('%.lua$') then assert(loadfile(source .. line, 't', env))('ForeverGearKeeper', addon) end
 end
 local function event(eventName, ...)
  for _, f in ipairs(frames) do
   if f.events[eventName] then f.scripts.OnEvent(f, eventName, ...) end
  end
 end
 event('ADDON_LOADED', 'ForeverGearKeeper')
 event('PLAYER_LOGIN')
 return {
  addon = addon, env = env, db = env.ForeverGearKeeperDB, frames = frames, widgets = widgets,
  unlockCalls = unlocks, locked = locked, slots = slots, bagButton = bagButton, stackCount = stackCount,
  newFrame = frame, event = event, setCombat = function(value) combat = value end,
  entry = function(guid)
   for _, entry in ipairs(addon.inventoryAPI.live()) do if entry.guid == guid then return entry end end
  end,
  command = function(command)
   env.SlashCmdList.FOREVERGEARKEEPER(command)
   return messages[#messages]
  end,
  lastMessage = function() return messages[#messages] end,
  tooltip = function(owner, guid)
   tooltip:SetOwner(owner)
   addon.postTooltip(tooltip, {hyperlink = link, guid = guid})
   for line in pairs(tooltipLines) do assert(not line:match('^Cached:') and not line:match('^FGK policy:')) end
   return tooltipLines
  end,
  tooltipLines = function() return tooltipLines end,
  location = function(slot, bag) return slotLocation(nil, bag or 0, slot) end,
 }
end

local function test(label, run, saved)
 local ok, err = xpcall(function()
  run(setup(saved or {lockMode = 'preview', lockDefaultsApplied = true}))
 end, debug.traceback)
 if ok then
  passed = passed + 1
 else
  failed = failed + 1
  print('FAIL ' .. label .. ': ' .. err)
 end
end

local function find(frames, field, value, parent)
 for _, f in ipairs(frames) do
  if f[field] == value and (not parent or f.parent == parent) then return f end
 end
 error('Frame missing ' .. field .. '=' .. value)
end

local function expectColor(lines, text, r, g, b)
 local color = assert(lines[text], text .. ' missing')
 assert(color[1] == r and color[2] == g and color[3] == b, text .. ' color differs')
end

local padlock = 'Interface\\AddOns\\ForeverGearKeeper\\Media\\Lock.tga'

test('FGK-004 advisory protection remains unlocked and grey', function(f)
 assert(f.addon.lockPolicy(f.entry('bag-a')))
 assert(f.addon.nativeStatus(f.entry('bag-a')) == 'No')
 expectColor(f.tooltip(f.bagButton), 'Locked: No', .55, .55, .55)
 expectColor(f.tooltip(nil, 'bag-b'), 'Locked: Yes (Unknown)', 1, .18, .18)
end)

test('FGK-004 Strict acquires and releases only the verified FGK lock', function(f)
 f.command('lockmode strict')
 expectColor(f.tooltip(f.bagButton), 'Locked: Yes (FGK)', 1, .18, .18)
 expectColor(f.tooltip(nil, 'bag-b'), 'Locked: Yes (Unknown)', 1, .18, .18)
 f.command('lockmode advisory')
 assert(table.concat(f.unlockCalls, ',') == 'bag-a' and f.locked['bag-b'])
 expectColor(f.tooltip(f.bagButton), 'Locked: No', .55, .55, .55)
end)

test('FGK-004 Context waits for an active context and defers writes in combat', function(f)
 f.command('lockmode context')
 assert(not f.locked['bag-a'])
 f.setCombat(true)
 f.event('MERCHANT_SHOW')
 assert(not f.locked['bag-a'])
 f.setCombat(false)
 f.event('PLAYER_REGEN_ENABLED')
 assert(f.locked['bag-a'])
 f.event('MERCHANT_CLOSED')
 assert(not f.locked['bag-a'] and f.locked['bag-b'])
end)

test('FGK-004 unavailable, failing and non-boolean native reads are unknown', function(f)
 f.env.C_Item.IsLocked = nil
 expectColor(f.tooltip(f.bagButton), 'Locked: Unknown', .55, .55, .55)
 f.env.C_Item.IsLocked = function() error('mock unavailable state') end
 expectColor(f.tooltip(f.bagButton), 'Locked: Unknown', .55, .55, .55)
 f.env.C_Item.IsLocked = function() return 0 end
 expectColor(f.tooltip(f.bagButton), 'Locked: Unknown', .55, .55, .55)
end)

test('FGK-004 a failed native acquisition stays unlocked', function(f)
 f.env.C_Item.LockItem = function() error('mock lock failure') end
 f.command('lockmode strict')
 expectColor(f.tooltip(f.bagButton), 'Locked: No', .55, .55, .55)
 assert(f.command('lockstatus'):find('FGK acquired 0 locks', 1, true))
end)

test('FGK-004 a tooltip GUID takes priority over a same-link pooled owner', function(f)
 f.db.reviewDecisions['bag-b'] = 'Keep'
 local lines = f.tooltip(f.bagButton, 'bag-b')
 expectColor(lines, 'Locked: Yes (Unknown)', 1, .18, .18)
 assert(lines['Status: Reviewed - Keep'])
 f.slots[2] = 'replacement'
 f.locked.replacement = true
 expectColor(f.tooltip(f.bagButton, 'bag-b'), 'Locked: Unknown', .55, .55, .55)
end)

test('FGK-004 a stale GUID cannot release a replacement slot lock', function(f)
 f.command('lockmode strict')
 local original = f.entry('bag-a')
 f.slots[1] = 'replacement'
 f.locked.replacement = true
 f.env.C_Item.GetItemLocation = function() return f.location(1) end
 assert(f.addon.lockStatus(original) == nil)
 f.command('lockmode advisory')
 assert(#f.unlockCalls == 0 and f.locked.replacement)
end)

test('FGK-004 an observed unlock clears ownership before another lock appears', function(f)
 f.command('lockmode strict')
 f.locked['bag-a'] = nil
 expectColor(f.tooltip(f.bagButton), 'Locked: No', .55, .55, .55)
 f.locked['bag-a'] = true
 expectColor(f.tooltip(f.bagButton), 'Locked: Yes (Unknown)', 1, .18, .18)
 f.command('lockmode advisory')
 assert(#f.unlockCalls == 0 and f.locked['bag-a'])
end)

test('FGK-004 a missing native API defers release until it returns', function(f)
 f.command('lockmode strict')
 local native = f.env.C_Item
 f.env.C_Item = nil
 f.db.lockMode = 'preview'
 f.addon.syncLocks()
 assert(f.locked['bag-a'] and #f.unlockCalls == 0)
 f.env.C_Item = native
 f.addon.syncLocks()
 assert(not f.locked['bag-a'] and table.concat(f.unlockCalls, ',') == 'bag-a')
end)

test('FGK-004 export distinguishes native status from policy', function(f)
 local details
 for _, row in ipairs(f.addon.test.buildRows(true)) do
  if row.details:find('Bag 0:1', 1, true) then details = row.details; break end
 end
 assert(details and details:find('Locked: No', 1, true))
 assert(details:find('Protection policy: Enabled (Automatic)', 1, true))
end)

test('FGK-005 default overlay stays bottom-left and clears on reuse', function(f)
 local icon = find(f.frames, 'texture', padlock)
 assert(icon.parent.parent == f.bagButton and icon.point[1] == 'BOTTOMLEFT' and not icon:IsShown())
 f.command('markers on')
 local total = find(f.frames, 'text', 'x2', icon.parent)
 assert(total.point[1] == 'TOPRIGHT')
 f.slots[1], f.slots[2] = 'bag-b', 'bag-a'
 f.event('BAG_UPDATE_DELAYED')
 assert(icon:IsShown())
 f.slots[1] = nil
 f.event('BAG_UPDATE_DELAYED')
 assert(not icon:IsShown() and not total:IsShown())
 f.slots[1], f.slots[2] = 'bag-a', 'bag-b'
 f.event('BAG_UPDATE_DELAYED')
 assert(not icon:IsShown() and total:IsShown())
 assert(f.stackCount:IsShown() and f.stackCount.point[1] == 'BOTTOMRIGHT' and f.stackCount.text == '1')
end)

test('P0-5 combined backpack accepts an indexed item iterator', function(f)
 local bags = f.env.ContainerFrameCombinedBags
 function bags:EnumerateValidItems() return ipairs({f.bagButton}) end
 local icon = find(f.frames, 'texture', padlock)
 f.command('lockmode strict')
 assert(f.addon.nativeStatus(f.entry('bag-a')) == 'Yes (FGK)' and icon:IsShown())
 assert(f.addon.setOverride(f.entry('bag-a'), 'unlocked') and not icon:IsShown())
end)

test('P0-5 combined backpack discovers nested item buttons without a working iterator', function(f)
 local bags = f.env.ContainerFrameCombinedBags
 local holder = f.newFrame('Frame', nil, bags)
 f.bagButton.parent = holder
 function holder:GetChildren() return f.bagButton end
 function bags:GetChildren() return holder end
 function bags:EnumerateValidItems() error('iterator unavailable in this fixture') end
 local icon = find(f.frames, 'texture', padlock)
 f.command('lockmode strict')
 assert(f.addon.nativeStatus(f.entry('bag-a')) == 'Yes (FGK)' and icon:IsShown())
 bags.EnumerateValidItems = nil
 assert(f.addon.setOverride(f.entry('bag-a'), 'unlocked') and not icon:IsShown())
 assert(f.addon.setOverride(f.entry('bag-a'), 'locked') and icon:IsShown())
end)

test('FGK-005 Baganator exact, aggregate, cached and recycled widgets', function(f)
 local widget = assert(f.widgets.fgk_small_lock)
 assert(widget.options.corner == 'bottom_left')
 assert(f.widgets.fgk_protection.options.corner == 'top_left')
 local button = f.newFrame('Button')
 local texture = widget.init(button)
 assert(texture.texture == padlock)
 local details = {itemLocation = f.location(2), itemGUID = 'bag-b', itemLink = link, itemCount = 1}
 assert(f.addon.setOverride(f.entry('bag-b'), 'unlocked') and not f.addon.lockPolicy(f.entry('bag-b')))
 assert(widget.update(texture, details) == true)
 assert(f.addon.baganatorEntry(button).guid == 'bag-b')
 details.itemCount = 2
 assert(widget.update(texture, details) == false and not f.addon.baganatorEntry(button))
 details.itemCount = 1
 assert(widget.update(texture, details) == true)
 f.slots[2] = 'replacement'
 assert(not f.addon.baganatorEntry(button) and widget.update(texture, details) == false)
 details.itemLocation = f.location(1, 6)
 assert(widget.update(texture, details) == false)
 details.itemLocation, details.itemGUID = f.location(1), 'bag-a'
 assert(widget.update(texture, details) == false)
 assert(widget.update(texture, nil) == false and not f.addon.baganatorEntry(button))
end)

test('FGK-006 item manager review actions preserve actual and policy state by GUID', function(f)
 f.command('lockmode strict')
 local a, b = f.entry('bag-a'), f.entry('bag-b')
 f.addon.openItem(a)
 local panel = find(f.frames, 'name', 'FGKSetManager')
 assert(panel.summary.text:find('Locked: Yes (FGK)', 1, true))
 assert(panel.summary.text:find('Status: Needs Review', 1, true))
 for _, decision in ipairs({'Keep', 'Sell', 'Disenchant', 'Ignore'}) do
  local control = find(f.frames, 'text', decision, panel)
  control.scripts.OnClick(control)
  assert(f.addon.reviewStatus(a) == 'Reviewed - ' .. decision and f.addon.reviewStatus(b) == 'Needs Review')
  assert(f.addon.lockPolicy(a) and f.locked['bag-a'] and not f.db.vendorApproved['bag-a'])
 end
 local review = find(f.frames, 'text', 'Review', panel)
 review.scripts.OnClick(review)
 assert(f.addon.reviewStatus(a) == 'Needs Review' and f.locked['bag-a'])
 f.command('lockmode advisory')
 assert(f.addon.reviewStatus(a) == 'Needs Review' and not f.locked['bag-a'])
end)

test('FGK-006 stale entries cannot write review decisions or overrides', function(f)
 local stale = f.entry('bag-a')
 f.slots[1] = 'replacement'
 f.addon.setReview(stale, 'Ignore')
 assert(not next(f.db.reviewDecisions))
 assert(not f.addon.setOverride(stale, 'locked') and not next(f.db.lockOverrides))
end)

test('P0-5 protection starts automatically and Unlock survives scans and reload', function(f)
 assert(f.addon.nativeStatus(f.entry('bag-a')) == 'Yes (FGK)')
 assert(f.db.altClick == false)
 local icon = find(f.frames, 'texture', padlock)
 assert(icon.parent.parent == f.bagButton and icon:IsShown())
 f.addon.openItem(f.entry('bag-a'))
 local panel = find(f.frames, 'name', 'FGKSetManager')
 local unlock = find(f.frames, 'text', 'Unlock', panel)
 unlock.scripts.OnClick(unlock)
 assert(f.lastMessage():find('Unlocked '..link..'.', 1, true))
 assert(f.addon.nativeStatus(f.entry('bag-a')) == 'No' and f.locked['bag-b'])
 assert(not icon:IsShown())
 f.command('scan')
 f.event('BAG_UPDATE_DELAYED')
 assert(not f.locked['bag-a'] and not icon:IsShown())
 local reloaded = setup(f.db)
 assert(not reloaded.locked['bag-a'] and reloaded.db.lockOverrides['bag-a'] == 'unlocked')
 local lock = find(f.frames, 'text', 'Lock', panel)
 lock.scripts.OnClick(lock)
 assert(f.lastMessage():find('Locked '..link..'.', 1, true))
 assert(f.addon.nativeStatus(f.entry('bag-a')) == 'Yes (FGK)' and icon:IsShown())
 f.addon.openItem(f.entry('bag-b'))
 unlock.scripts.OnClick(unlock)
 assert(f.addon.nativeStatus(f.entry('bag-b')) == 'Yes (Unknown)' and #f.unlockCalls == 1)
 assert(f.lastMessage():find('The item is still natively locked.', 1, true))
end, {})

test('P0-5 prior Advisory profiles preserve unlocks and can pause automatic protection', function(f)
 assert(f.db.lockMode == 'strict' and f.db.reviewDecisions['bag-a'] == 'Keep')
 assert(f.db.lockOverrides['bag-a'] == 'unlocked' and not f.locked['bag-a'])
 f.addon.openItem(f.entry('bag-a'))
 local panel = find(f.frames, 'name', 'FGKSetManager')
 local automatic = find(f.frames, 'text', 'Automatic', panel)
 automatic.scripts.OnClick(automatic)
 assert(f.locked['bag-a'] and f.db.lockOverrides['bag-a'] == nil)
 assert(f.lastMessage():find('Automatic protection restored for '..link..'. Locked: Yes (FGK).', 1, true))
 f.setCombat(true)
 local unlock = find(f.frames, 'text', 'Unlock', panel)
 unlock.scripts.OnClick(unlock)
 assert(f.locked['bag-a'])
 assert(f.lastMessage():find('Native lock changes wait until combat ends.', 1, true))
 f.setCombat(false)
 f.event('PLAYER_REGEN_ENABLED')
 assert(not f.locked['bag-a'])
 f.command('lockmode advisory')
 assert(setup(f.db).db.lockMode == 'preview')
 f.command('guard on')
 automatic.scripts.OnClick(automatic)
 assert(f.locked['bag-a'])
 f.command('guard off')
 assert(not f.locked['bag-a'] and f.locked['bag-b'])
end, {lockMode = 'preview', lockOverrides = {['bag-a'] = 'unlocked'}, reviewDecisions = {['bag-a'] = 'Keep'}})

test('P0-5 lock feedback distinguishes a saved override from a native lock', function(f)
 local entry = f.entry('bag-a')
 assert(f.addon.setOverride(entry, 'locked'))
 assert(f.lastMessage():find('Lock override saved for '..link..'. The item is still natively unlocked.', 1, true))
 f.env.C_Item.IsLocked = nil
 assert(f.addon.setOverride(entry, 'unlocked'))
 assert(f.lastMessage():find('Native lock status could not be verified.', 1, true))
end)

test('FGK-007 minimap clicks, Admin checkbox, slash restore and reload', function(f)
 local minimap = find(f.frames, 'name', 'FGKMinimapButton')
 local main = find(f.frames, 'name', 'ForeverGearKeeperFrame')
 assert(minimap:IsShown() and not main:IsShown())
 assert(table.concat(minimap.clicks, ',') == 'LeftButtonUp,RightButtonUp')
 minimap.scripts.OnClick(minimap, 'LeftButton')
 assert(main:IsShown())
 minimap.scripts.OnClick(minimap, 'RightButton')
 local panel = find(f.frames, 'name', 'FGKAdminPanel')
 local checkbox = find(f.frames, 'kind', 'CheckButton', panel)
 assert(panel:IsShown() and checkbox:GetChecked())
 checkbox:SetChecked(false)
 checkbox.scripts.OnClick(checkbox)
 assert(not f.db.showMinimap and not minimap:IsShown())
 local reloaded = setup(f.db)
 assert(not find(reloaded.frames, 'name', 'FGKMinimapButton'):IsShown())
 f.command('minimap on')
 assert(f.db.showMinimap and minimap:IsShown() and checkbox:GetChecked())
 panel:Hide()
 f.command('admin')
 assert(panel:IsShown())
 panel:Hide()
 local admin = find(f.frames, 'text', 'Admin', main)
 admin.scripts.OnClick(admin)
 assert(panel:IsShown() and find(f.frames, 'name', 'FGKAdminPanel') == panel)
end)

test('FGK-007 drag positioning persists and its update handler is removed', function(f)
 local button = find(f.frames, 'name', 'FGKMinimapButton')
 assert(button.dragButtons[1] == 'LeftButton')
 button.scripts.OnDragStart(button)
 button.scripts.OnUpdate(button)
 button.scripts.OnDragStop(button)
 assert(not button.scripts.OnUpdate and math.abs(f.db.minimapAngle - 90) < .001)
 local reloaded = setup(f.db)
 local point = find(reloaded.frames, 'name', 'FGKMinimapButton').point
 assert(point[2] == reloaded.env.Minimap and math.abs(point[4]) < .001 and point[5] == 65)
end)

test('FGK-007 minimap review count follows decisions across lock transitions', function(f)
 local button = find(f.frames, 'name', 'FGKMinimapButton')
 button.scripts.OnEnter(button)
 assert(f.tooltipLines()['Bag gear needing review: 2'])
 f.command('lockmode strict')
 button.scripts.OnEnter(button)
 assert(f.tooltipLines()['Bag gear needing review: 2'])
 f.addon.setReview(f.entry('bag-a'), 'Ignore')
 button.scripts.OnEnter(button)
 assert(f.tooltipLines()['Bag gear needing review: 1'])
 button.scripts.OnLeave(button)
 assert(not f.env.GameTooltip:IsShown())
end)

print(string.format('%d passed, %d failed', passed, failed))
if failed > 0 then os.exit(1) end
