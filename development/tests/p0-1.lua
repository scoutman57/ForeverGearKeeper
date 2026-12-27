-- Run from the repository root with lua development/tests/p0-1.lua.
-- An optional argument supplies a baseline Protection.lua for exact tooltip comparison.
local name = 'Bleak Howler Armguards'
local link = 'item:90001 [' .. name .. ']'
local other = 'item:90002 [Synthetic Supply]'
local now = 1700000000
local passed, failed = 0, 0
local function test(label, run)
 local ok, err = pcall(run)
 if ok then passed = passed + 1 else failed = failed + 1; print('FAIL ' .. label .. ': ' .. err) end
end

local function setup(saved)
 local addon, frames, messages = {}, {}, {}
 local items = {['0:1'] = 'bag-1', ['0:2'] = 'bag-2', ['6:1'] = 'bank-1', ['9'] = 'equipped-1'}
 local locked = {['0:2'] = true}
 local methods = {}
 local function frame()
  return setmetatable({events = {}, scripts = {}}, {
   __index = function(_, key) return methods[key] or function() end end,
  })
 end
 function methods:RegisterEvent(event) self.events[event] = true end
 function methods:SetScript(script, handler) self.scripts[script] = handler end
 function methods:Show() self.shown = true end
 function methods:Hide() self.shown = false end
 function methods:SetShown(shown) self.shown = shown end
 function methods:IsShown() return rawget(self, 'shown') == true end
 methods.IsVisible = methods.IsShown
 function methods:GetFrameLevel() return 1 end
 function methods:GetStringHeight() return 12 end
 methods.CreateFontString = frame
 local env = setmetatable({
  ForeverGearKeeperDB = saved, SlashCmdList = {}, UISpecialFrames = {},
  print = function(message) messages[#messages + 1] = message end,
  time = function() return now end, date = os.date,
  UnitClass = function() return 'Druid', 'DRUID' end,
  GetInventoryItemLink = function(_, slot) if slot == 9 then return link end end,
  IsAltKeyDown = function() return true end,
  C_Timer = {After = function(_, handler) handler() end},
  Enum = {TooltipDataType = {Item = 1}},
  TooltipDataProcessor = {AddTooltipPostCall = function(_, handler) addon.postTooltip = handler end},
  CreateFrame = function()
   local f = frame()
   frames[#frames + 1] = f
   return f
  end,
  C_Container = {
   GetContainerNumSlots = function(bag) return bag == 0 and 2 or bag == 6 and 1 or 0 end,
   GetContainerItemInfo = function(bag, slot)
    if items[bag .. ':' .. slot] then return {hyperlink = link, stackCount = 1} end
   end,
  },
  ItemLocation = {
   CreateFromBagAndSlot = function(_, bag, slot) return bag .. ':' .. slot end,
   CreateFromEquipmentSlot = function(_, slot) return tostring(slot) end,
  },
  C_Item = {
   GetItemStats = function(item) if item == link then return {ITEM_MOD_STAMINA_SHORT = 12} end end,
   GetItemInfo = function(item)
    if item == other or item == 90002 then return 'Synthetic Supply', other, 1, 1, nil, nil, nil, nil, '', nil, 0, 7 end
    if item == link or item == 90001 then return name, link, 3, 60, nil, nil, nil, nil, 'INVTYPE_WRIST', nil, 1, 4 end
   end,
   GetItemGUID = function(location) return items[location] end,
   IsLocked = function(location) return locked[location] == true end,
   LockItem = function(location) locked[location] = true end,
   UnlockItem = function(location) locked[location] = nil end,
  },
  C_EquipmentSet = {
   GetEquipmentSetIDs = function() return {1, 2} end,
   GetEquipmentSetInfo = function(id) return id == 1 and 'Exact loadout' or 'Unresolved loadout' end,
   GetItemIDs = function() return {[9] = 90001} end,
   GetItemLocations = function(id) return {[9] = id == 1 and 10 or -1} end,
  },
  EquipmentManager_UnpackLocation = function() return true, false, true, 1, 0 end,
  GetInboxNumItems = function() return 1, 1 end,
  GetInboxItem = function(_, slot) if slot == 1 then return name, 90001, nil, 2, 3 end end,
  GetInboxItemLink = function() return link end,
 }, {__index = _G})
 env._G = env
 local function event(eventName, ...)
  for _, f in ipairs(frames) do
   if f.events[eventName] then f.scripts.OnEvent(f, eventName, ...) end
  end
 end
 local source = 'source/'
 for line in io.lines(source .. 'ForeverGearKeeper.toc') do
  if line:match('%.lua$') then assert(loadfile(source .. line, 't', env))('ForeverGearKeeper', addon) end
 end
 event('ADDON_LOADED', 'ForeverGearKeeper')
 event('PLAYER_LOGIN')
 local function command(input)
  env.SlashCmdList.FOREVERGEARKEEPER(input)
  return messages[#messages]
 end
 return addon, env, event, command, locked, frames
end

local legacy = {
 lockMode = 'preview', guardEnabled = false, lockSize = 16, showMinimap = false,
 gearCategories = {Test = true}, gearAssignments = {['bag-1'] = {Test = true}},
 lockOverrides = {['bag-1'] = 'locked'}, reviewDecisions = {['bag-2'] = 'Keep'},
}
local addon, env, event, command, locked, frames = setup(legacy)
local fresh, freshEnv, _, freshCommand = setup()
test('legacy settings and GUID decisions survive loading', function()
 assert(legacy.lockMode == 'preview' and not legacy.guardEnabled and not legacy.showMinimap)
 assert(legacy.lockSize == 16 and legacy.gearAssignments['bag-1'].Test)
 assert(legacy.lockOverrides['bag-1'] == 'locked' and legacy.reviewDecisions['bag-2'] == 'Keep')
 assert(command('lockstatus'):find('Mode Advisory', 1, true) and not locked['0:1'])
end)
test('fresh settings and missing optional integrations', function()
 assert(freshEnv.ForeverGearKeeperDB.lockMode == 'strict')
 assert(freshCommand('lockstatus'):find('Mode Automatic', 1, true))
 assert(fresh.sets.categories()[1] and next(freshEnv.ForeverGearKeeperDB.gearAssignments) == nil)
 freshEnv.C_Item.LockItem = nil
 assert(freshCommand('lockstatus'):find('native API unavailable', 1, true))
end)
test('user-facing help, invalid input and Protection manager', function()
 assert(command('help'):find('guard on/off', 1, true))
 assert(command('lockmode invalid'):find('Use advisory', 1, true) and legacy.lockMode == 'preview')
 command('protection')
 assert(addon.test.buildRows()[1].details:find('Use Unlock to exempt this copy', 1, true))
end)
for _, mode in ipairs({'strict', 'context'}) do
 test(mode .. ' transitions and owned lock release through both aliases', function()
  assert(command('lockmode ' .. mode):find('Lock mode: ' .. (mode == 'strict' and 'Automatic' or mode), 1, true))
  assert(legacy.lockMode == mode and legacy.guardEnabled)
  assert((locked['0:1'] == true) == (mode == 'strict'))
  event('MERCHANT_SHOW')
  assert(locked['0:1'] and locked['0:2'])
  local alias = mode == 'strict' and 'advisory' or 'preview'
  assert(command('lockmode ' .. alias):find('Lock mode: Advisory', 1, true))
  assert(legacy.lockMode == 'preview' and not locked['0:1'] and locked['0:2'])
  event('MERCHANT_CLOSED')
 end)
end
test('Advisory disables the Alt-click overlay', function()
 local button = {GetFrameLevel = function() return 1 end, IsVisible = function() return true end}
 addon.attachLockClick(button, function() return addon.inventoryAPI.live()[2] end)
 local overlay = frames[#frames]
 command('lockmode strict')
 event('MODIFIER_STATE_CHANGED')
 assert(overlay:IsShown())
 command('lockmode advisory')
 event('MODIFIER_STATE_CHANGED')
 assert(not overlay:IsShown() and legacy.lockOverrides['bag-1'] == 'locked')
end)

event('BANKFRAME_OPENED')
event('MAIL_SHOW')
event('MAIL_INBOX_UPDATE')
local bankOwner = {GetBankTabID = function() return 6 end, GetContainerSlotID = function() return 1 end}
local equippedOwner = {GetName = function() return 'CharacterWristSlot' end}
local bagOwner = {GetBagID = function() return 0 end, GetID = function() return 1 end}
local ownerParent = {GetParent = function() return bagOwner end}
legacy.looted[90001] = {at = now - 60}
local baseline
if arg[1] then
 local oldAddon = setmetatable({}, {__index = addon})
 local baseEnv = setmetatable({TooltipDataProcessor = false}, {__index = env})
 assert(loadfile(arg[1], 't', baseEnv))('ForeverGearKeeper', oldAddon)
 baseline = oldAddon.protectionTest.tooltip
end
local function tooltip(label, data, expected, owner, getItem, handler)
 test(label, function()
  local lines = {}
  local tip = {GetOwner = function() return owner end, GetItem = getItem,
   AddLine = function(_, ...) lines[#lines + 1] = table.pack(...) end}
  if handler then
   env[handler] = tip
   addon.postTooltip(tip, data)
  else
   addon.protectionTest.tooltip(tip, data)
  end
  local text = {}
  for _, line in ipairs(lines) do text[#text + 1] = line[1] end
  text = table.concat(text, '\n')
  assert(not text:find('Cached:', 1, true) and not text:find('FGK policy:', 1, true))
  for _, line in ipairs(expected) do assert(text:find(line, 1, true), line .. ' missing from ' .. text) end
  local first,last=1,#lines
  if #expected == 0 then
   assert(#lines == 0)
  else
   local divider=lines[1][1]
   assert(divider:match('^|TInterface\\Buttons\\WHITE8X8:1:') and lines[#lines][1] == divider,
    'FGK section is missing its horizontal dividers')
   assert(lines[2][1] == 'Forever Gear Keeper')
   first,last=2,#lines-1
   for index=first,last do assert(lines[index][1] ~= divider) end
  end
  if baseline then
   local old = {}
   tip.AddLine = function(_, ...)
    local line = table.pack(...)
    if not line[1]:match('^Cached:') and not line[1]:match('^FGK policy:') then old[#old + 1] = line end
   end
   baseline(tip, data)
   assert(last-first+1 == #old, 'retained line count differs')
   for index=first,last do
    local line,previous=lines[index],old[index-first+1]
    for col = 1, line.n do assert(line[col] == previous[col], 'retained line content or style differs') end
    assert(line.n == previous.n)
   end
  end
 end)
end

test('tooltip dividers follow the content width and clear when the tooltip is reused', function()
 local lines,hooks,textures={},{},{}
 local tip={
  AddLine=function(_,text)
   local line={text=text,GetLeft=function() return 112 end}
   lines[#lines+1]=line
   env['FGKMockTooltipTextLeft'..#lines]=line
  end,
  GetName=function() return 'FGKMockTooltip' end,
  GetLeft=function() return 100 end,
  GetWidth=function() return 320 end,
  NumLines=function() return #lines end,
  HookScript=function(_,event,fn) hooks[event]=fn end,
  CreateTexture=function()
   local texture={
    SetColorTexture=function() end,
    SetHeight=function(self,h) self.height=h end,
    SetWidth=function(self,w) self.width=w end,
    ClearAllPoints=function() end,
    SetPoint=function(self,_,line) self.line=line end,
    Show=function(self) self.visible=true end,
    Hide=function(self) self.visible=false end,
   }
   textures[#textures+1]=texture
   return texture
  end,
 }
 tip:AddLine('Earlier tooltip line')
 addon.protectionTest.tooltip(tip,{hyperlink=link})
 assert(#textures==2 and lines[3].text=='Forever Gear Keeper')
 assert(textures[1].line==lines[2] and textures[2].line==lines[#lines])
 tip:AddLine('Later tooltip line')
 for _,texture in ipairs(textures) do
  assert(texture.visible and texture.height==1 and texture.width==298)
 end
 hooks.OnSizeChanged(tip,480)
 for _,texture in ipairs(textures) do assert(texture.width==458) end
 hooks.OnTooltipCleared(tip)
 for _,texture in ipairs(textures) do assert(not texture.visible) end
 addon.protectionTest.tooltip(tip,{})
 for _,texture in ipairs(textures) do assert(not texture.visible) end
 function tip:GetLeftLine(number) return lines[number] end
 lines={}
 addon.protectionTest.tooltip(tip,{hyperlink=link})
 assert(#textures==2 and textures[1].visible and textures[1].line==lines[1])
end)

test('open bank and mail refresh cached snapshots', function()
 assert(legacy.bankAt == now and legacy.mailAt == now and addon.inventoryAPI.mailOpen())
 local bag, bank, equipped, mail = addon.inventoryAPI.counts(name:lower())
 assert(bag == 2 and bank == 1 and equipped == 1 and mail == 2)
end)
tooltip('open bank and review status', {hyperlink = link}, {'Locked: No', 'Needs Review'}, bankOwner)
tooltip('equipped copy', {hyperlink = link}, {'Locked: No', 'Needs Review'}, equippedOwner)
event('BANKFRAME_CLOSED')
event('MAIL_CLOSED')
test('closed bank and mail preserve cached snapshots and counts', function()
 assert(not addon.inventoryAPI.bankOpen() and not addon.inventoryAPI.mailOpen())
 assert(legacy.bankAt == now and legacy.mailAt == now)
 local bag, bank, equipped, mail = addon.inventoryAPI.counts(name:lower())
 assert(bag == 2 and bank == 1 and equipped == 1 and mail == 2)
end)
for _, mode in ipairs({'advisory', 'context', 'strict'}) do
 command('lockmode ' .. mode)
 tooltip(mode .. ' bag owner and retained gear details', {hyperlink = link}, {
  mode == 'strict' and 'Locked: Yes (FGK)' or 'Locked: No',
  'Reviewed - Keep (assigned set)', 'Override: Manual lock', 'Pre-Raid BiS:',
  'Owned estimate:', 'Recommendation:', 'Reason:', 'Recommended sets:',
  'Assigned sets: Test', 'Saved sets: Exact loadout', 'Unresolved saved sets: Unresolved loadout',
  'FGK owned: 6 (Bag 3 | Bank 1 | Mail 2)', 'First looted:', 'First seen:',
 }, ownerParent, nil, 'GameTooltip')
end
tooltip('external lock and explicit review via GUID', {hyperlink = link, guid = 'bag-2'},
 {'Locked: Yes (Unknown)', 'Reviewed - Keep'})
tooltip('closed bank cache via GUID', {hyperlink = link, guid = 'bank-1'}, {'Locked: Unknown', 'First seen:'})
tooltip('linked item without verified copy', nil, {'Locked: Unknown', 'exact copy unresolved'}, nil,
 function() return name, link end, 'ItemRefTooltip')
tooltip('ordinary item ID without inventory history', {id = 90002}, {'FGK owned: 0', 'Never looted'})
tooltip('missing item link', {}, {})
tooltip('non-item owner mismatch falls back to linked item', {hyperlink = other}, {'Never looted'}, bagOwner)
env.C_Item.IsLocked = nil
tooltip('missing native lock API', {hyperlink = link}, {'Locked: Unknown', 'Reviewed - Keep'}, bagOwner)

print(string.format('%d passed, %d failed', passed, failed))
if failed > 0 then os.exit(1) end
