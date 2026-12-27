-- Run from the repository root with lua development/tests/p0-3.lua.
-- The optional argument selects a runtime directory for baseline comparisons.
local source = (arg[1] or 'source') .. '/'
local name = 'Bleak Howler Armguards'
local key = name:lower()
local link = 'item:90001 [' .. name .. ']'
local auctionName = 'Synthetic AH Target'
local auctionKey = auctionName:lower()
local auctionLink = 'item:90002 [' .. auctionName .. ']'
local itemKey = {itemID = 90002}
local location = {GetBagAndSlot = function() return 0, 1 end, IsBagAndSlot = function() return true end}
local function fail() error('synthetic API failure') end
local passed, failed = 0, 0

local function setup(beforeLoad)
 local addon, frames, timers, messages = {}, {}, {}, {}
 local writes, browse, favorites, hooks, destructive = {}, {}, {}, {}, {}
 local calls = {more = 0, replicate = 0, prices = 0, popupHides = 0, clears = 0}
 local visible = {ah = false, buy = true, combat = false, ready = true}
 local locked = {['0:2'] = true}
 local results, complete = {}, true
 local methods, noop = {}, function() end
 local function frame(_, _, parent)
  local f = setmetatable({events = {}, scripts = {}, parent = parent, shown = true}, {
   __index = function(_, field) return methods[field] or (field:match('^Set') and noop or nil) end,
  })
  frames[#frames + 1] = f
  return f
 end
 function methods:RegisterEvent(event) self.events[event] = true end
 function methods:SetScript(script, handler) self.scripts[script] = handler end
 function methods:Show() self.shown = true end
 function methods:Hide() self.shown = false end
 function methods:SetShown(value) self.shown = value end
 function methods:IsShown() return self.shown end
 methods.IsVisible = methods.IsShown
 function methods:GetFrameLevel() return 1 end
 function methods:GetStringHeight() return 12 end
 methods.CreateFontString = frame
 methods.EnableMouse = noop
 methods.RegisterForClicks = noop
 methods.RegisterForDrag = noop
 methods.ClearAllPoints = noop
 methods.UpdateScrollChildRect = noop
 local function forbidden(label)
  local fn = function() destructive[#destructive + 1] = label; fail() end
  return fn
 end
 local items = {['0:1'] = 'bag-a', ['0:2'] = 'bag-b', ['6:1'] = 'bank-a', equipped = 'equipped-a'}
 local env = {
  SlashCmdList = {}, UISpecialFrames = {}, ForeverGearKeeperDB = {lockMode = 'preview', lockDefaultsApplied = true},
  time = function() return 1700000000 end, date = os.date, CreateFrame = frame,
  print = function(message) messages[#messages + 1] = message end,
  UnitClass = function() return 'Druid', 'DRUID' end,
  InCombatLockdown = function() return visible.combat end, IsAltKeyDown = function() return true end,
  AuctionHouseFrame = {
   IsShown = function() return visible.ah end,
   BuyFrame = {IsVisible = function() return visible.ah and visible.buy end},
  },
  C_Timer = {After = function(delay, run) timers[#timers + 1] = {delay = delay, run = run} end},
  C_AddOns = {IsAddOnLoaded = function() return false end},
  C_AuctionHouse = {
   IsThrottledMessageSystemReady = function() return visible.ready end,
   SendBrowseQuery = function(query) browse[#browse + 1] = query.searchString end,
   RequestMoreBrowseResults = function() calls.more = calls.more + 1 end,
   ReplicateItems = function() calls.replicate = calls.replicate + 1 end,
   GetBrowseResults = function() return results end,
   GetItemKeyInfo = function() return {itemName = auctionName} end,
   HasFullBrowseResults = function() return complete end,
   MakeItemKey = function(id) return {itemID = id} end,
   IsFavoriteItem = function(ik) return favorites[ik.itemID] == true end,
   SetFavoriteItem = function(ik, value) favorites[ik.itemID] = value end,
   PostItem = forbidden('PostItem'), PostCommodity = forbidden('PostCommodity'),
   PlaceBid = forbidden('PlaceBid'), StartCommoditiesPurchase = forbidden('StartCommoditiesPurchase'),
  },
  C_Container = {
   GetContainerNumSlots = function(bag) return bag == 0 and 2 or bag == 6 and 1 or 0 end,
   GetContainerItemInfo = function(bag, slot)
    if items[bag .. ':' .. slot] then return {hyperlink = link, stackCount = 1} end
   end,
   UseContainerItem = forbidden('C_Container.UseContainerItem'),
  },
  ItemLocation = {
   CreateFromBagAndSlot = function(_, bag, slot) return bag .. ':' .. slot end,
   CreateFromEquipmentSlot = function() return 'equipped' end,
  },
  C_Item = {
   GetItemInfo = function(item)
    if item == name or item == link or item == 90001 then
     return name, link, 3, 60, nil, nil, nil, nil, 'INVTYPE_WRIST', nil, 1, 4
    end
    if item == auctionName or item == auctionLink or item == 90002 then
     return auctionName, auctionLink, 3, 60, nil, nil, nil, nil, 'INVTYPE_WRIST', nil, 1, 4
    end
   end,
   GetItemGUID = function(loc) return items[loc] end,
   IsLocked = function(loc) return locked[loc] == true end,
   LockItem = function(loc) writes[#writes + 1] = 'lock:' .. loc; locked[loc] = true end,
   UnlockItem = function(loc) writes[#writes + 1] = 'unlock:' .. loc; locked[loc] = nil end,
   EquipItem = forbidden('C_Item.EquipItem'),
  },
  GetInventoryItemLink = function(_, slot) if slot == 9 then return link end end,
  GetInboxNumItems = function() return 1, 1 end,
  GetInboxItem = function(_, slot) if slot == 1 then return name, 90001, nil, 2, 3 end end,
  GetInboxItemLink = function() return link end,
  C_Cursor = {GetCursorItem = function() return '0:1' end},
  StaticPopup_Show = noop,
  StaticPopup_Hide = function() calls.popupHides = calls.popupHides + 1 end,
  ClearCursor = function() calls.clears = calls.clears + 1 end,
  hooksecurefunc = function(target, handler)
   assert(target == 'StaticPopup_Show' and not hooks[target])
   hooks[target] = handler
  end,
 }
 for _, label in ipairs({'DeleteCursorItem', 'UseContainerItem', 'PickupContainerItem', 'SellCursorItem',
  'BuyMerchantItem', 'EquipItemByName', 'AcceptTrade', 'CastSpellByID', 'TakeInboxItem'}) do
  env[label] = forbidden(label)
 end
 if beforeLoad then beforeLoad(env) end
 local globals = {}
 for label, value in pairs(env) do globals[label] = value end
 local nativeMembers = {}
 for _, native in ipairs({env.C_Item, env.C_Container, env.C_AuctionHouse}) do
  for label, value in pairs(native) do nativeMembers[#nativeMembers + 1] = {native, label, value} end
 end
 env._G = env
 setmetatable(env, {
  __index = _G,
  __newindex = function(t, label, value)
   assert(label == 'SLASH_FOREVERGEARKEEPER1', 'unexpected global write: ' .. label)
   rawset(t, label, value)
  end,
 })
 for line in io.lines(source .. 'ForeverGearKeeper.toc') do
  if line:match('%.lua$') then assert(loadfile(source .. line, 't', env))('ForeverGearKeeper', addon) end
 end
 local function event(eventName, ...)
  for _, f in ipairs(frames) do if f.events[eventName] then f.scripts.OnEvent(f, eventName, ...) end end
 end
 event('ADDON_LOADED', 'ForeverGearKeeper')
 event('PLAYER_LOGIN')
 return {
  addon = addon, env = env, db = env.ForeverGearKeeperDB, calls = calls, visible = visible,
  writes = writes, browse = browse, locked = locked, favorites = favorites, hooks = hooks, event = event,
  newFrame = frame, frames = frames, destructive = destructive, globals = globals, nativeMembers = nativeMembers,
  command = function(text) env.SlashCmdList.FOREVERGEARKEEPER(text); return messages[#messages] end,
  runTimers = function(delay)
   local queued = timers; timers = {}
   for _, t in ipairs(queued) do
    if t.delay == delay then t.run() else timers[#timers + 1] = t end
   end
  end,
  setBrowse = function(rows, done) results, complete = rows, done end,
  entry = function(guid)
   for _, e in ipairs(addon.inventoryAPI.live()) do if e.guid == guid then return e end end
  end,
  openAH = function() visible.ah = true; event('AUCTION_HOUSE_SHOW') end,
  closeAH = function() visible.ah = false; event('AUCTION_HOUSE_CLOSED') end,
 }
end

local function test(label, run, beforeLoad)
 local ok, err = xpcall(function()
  local f = setup(beforeLoad)
  run(f)
  assert(#f.destructive == 0, table.concat(f.destructive, ', '))
 end, debug.traceback)
 if ok then passed = passed + 1 else failed = failed + 1; print('FAIL ' .. label .. ': ' .. err) end
end

local function noRequests(f)
 assert(#f.browse == 0 and f.calls.more == 0 and f.calls.replicate == 0)
end

test('standalone inventory, recommendations, assignments, review and cached counts', function(f)
 f.event('BANKFRAME_OPENED')
 f.event('MAIL_SHOW')
 f.event('MAIL_INBOX_UPDATE')
 f.runTimers(.3)
 local bag, bank, equipped, mail = f.addon.inventoryAPI.counts(key)
 assert(bag == 2 and bank == 1 and equipped == 1 and mail == 2)
 local a, b = f.entry('bag-a'), f.entry('bag-b')
 assert(f.addon.inventoryAPI.recommendation(a) == 'KEEP')
 assert(f.addon.sets.recommend(a)[1] == 'Resto - Healing')
 assert(not next(f.db.gearAssignments))
 f.command('setcreate P0 Test')
 assert(f.addon.sets.setAssignment(a, 'P0 Test', true))
 f.addon.setReview(b, 'Ignore')
 assert(f.addon.reviewStatus(a) == 'Reviewed - Keep (assigned set)')
 assert(f.addon.reviewStatus(b) == 'Reviewed - Ignore' and not next(f.db.vendorApproved))
 f.event('BANKFRAME_CLOSED')
 f.event('MAIL_CLOSED')
 f.runTimers(.3)
 assert(f.db.bankAt and f.db.mailAt and f.addon.lockStatus(f.entry('bank-a')) == nil)
 assert(f.addon.inventoryAPI.idCounts(90001).Mail == 2)
 assert(#f.writes == 0)
end)

test('Syndicator is outside the FGK inventory data boundary', function(f)
 assert(f.addon.inventoryAPI.counts(key) == 2)
 f.command('scan')
 f.event('ADDON_LOADED', 'Syndicator')
 f.runTimers(.3)
 assert(#f.addon.inventoryAPI.live() == 3)
end, function(env)
 env.Syndicator = setmetatable({}, {
  __index = function() error('FGK read a Syndicator field') end,
  __newindex = function() error('FGK wrote a Syndicator field') end,
 })
end)

test('partial Baganator registration retries and refresh remains optional', function(f)
 rawset(f.env, 'Baganator', {API = true})
 f.command('scan')
 local sets, registrations, refreshed = 0, {}, 0
 local api = {
  RegisterItemSetSource = function(_, id) assert(id == 'fgk_vendor'); sets = sets + 1 end,
  RegisterCornerWidget = fail,
 }
 f.env.Baganator.API = api
 f.event('ADDON_LOADED', 'Baganator')
 assert(sets == 1)
 api.RegisterCornerWidget = function(_, id) registrations[id] = (registrations[id] or 0) + 1 end
 api.RequestItemButtonsRefresh = function() refreshed = refreshed + 1 end
 f.command('scan')
 f.command('scan')
 assert(sets == 1 and registrations.fgk_small_lock == 1 and registrations.fgk_protection == 1)
 assert(refreshed == 2)
end)

test('Baganator vendor source requires explicit approval and verified native unlock', function(f)
 local sourceCallback
 rawset(f.env, 'Baganator', {API = {
  RegisterItemSetSource = function(_, _, callback) sourceCallback = callback end,
 }})
 f.event('ADDON_LOADED', 'Baganator')
 assert(not sourceCallback(location, 'bag-a', link))
 f.addon.setReview(f.entry('bag-a'), 'Sell')
 assert(not sourceCallback(location, 'bag-a', link))
 assert(f.addon.setOverride(f.entry('bag-a'), 'unlocked'))
 f.addon.test.toggleVendor(f.entry('bag-a'))
 assert(sourceCallback(location, 'bag-a', link)[1].name == 'To Vendor')
 assert(not sourceCallback(location, 'bag-b', link))
 f.locked['0:1'] = true
 assert(not sourceCallback(location, 'bag-a', link))
 f.env.C_Item.IsLocked = nil
 assert(not sourceCallback(location, 'bag-a', link))
 assert(f.db.vendorApproved['bag-a'] == link)
end)

test('P0-5 Baganator receives widget refresh reason and exposes selection status', function(f)
 local request
 local active=false
 rawset(f.env, 'Baganator', {
  Constants = {RefreshReason = {ItemWidgets = 12}},
  API = {
   RegisterCornerWidget = function() end,
   RequestItemButtonsRefresh = function(reasons) request = reasons end,
   IsCornerWidgetActive = function(id) assert(id == 'fgk_small_lock');return active end,
  },
 })
 f.event('ADDON_LOADED', 'Baganator')
 assert(f.command('lockstatus'):find('FGK Small Lock is not active in Baganator.', 1, true))
 active=true
 assert(f.command('lockstatus'):find('FGK Small Lock is active in Baganator.', 1, true))
 f.command('scan')
 assert(type(request) == 'table' and request[1] == 12)
 f.env.Baganator.Constants = nil
 f.env.Baganator.API.IsCornerWidgetActive = nil
 f.command('scan')
 assert(request == nil)
 assert(f.command('lockstatus'):find('Visibility is unverified.', 1, true))
end)

test('native AH requests work only in visible Blizzard Buy without Auctionator', function(f)
 f.command('search ' .. name)
 noRequests(f)
 f.openAH()
 f.visible.buy = false
 f.command('search ' .. name)
 f.command('fullscan')
 f.command('ah')
 noRequests(f)
 f.visible.buy = true
 f.command('search ' .. name)
 assert(#f.browse == 1 and f.browse[1] == name)
 f.command('fullscan')
 assert(f.calls.replicate == 1)
end)

test('unconfirmed Auctionator state blocks requests with a failing or absent detector', function(f)
 f.openAH()
 f.env.C_AddOns.IsAddOnLoaded = fail
 f.command('search ' .. name)
 f.command('ah')
 f.command('fullscan')
 noRequests(f)
 f.env.C_AddOns = nil
 f.db.ahKeys[auctionKey] = itemKey
 f.command('favorite ' .. auctionName)
 assert(f.favorites[90002])
 noRequests(f)
end)

test('legacy detector handles an unavailable modern detector', function(f)
 f.openAH()
 f.env.C_AddOns.IsAddOnLoaded = fail
 rawset(f.env, 'IsAddOnLoaded', function() return 1 end)
 f.command('search ' .. name)
 f.command('fullscan')
 noRequests(f)
 f.env.IsAddOnLoaded = function() return false end
 f.command('search ' .. name)
 assert(#f.browse == 1)
end)

test('Auctionator cache and explicit favorites issue no competing AH requests', function(f)
 f.openAH()
 rawset(f.env, 'Auctionator', {API = {v1 = {
  GetAuctionPriceByItemLink = function(_, item)
   assert(item == auctionLink); f.calls.prices = f.calls.prices + 1; return 125
  end,
 }}})
 f.command('target ' .. auctionName)
 f.command('ah')
 assert(f.calls.prices == 1 and f.db.market[auctionKey].auctionatorCache and f.db.market[auctionKey].qty == 0)
 assert(f.db.market[auctionKey].min == 125)
 f.command('search ' .. name)
 f.command('fullscan')
 f.command('favorite ' .. auctionName)
 assert(not next(f.favorites))
 f.db.ahKeys[auctionKey] = itemKey
 f.visible.buy = false
 f.command('favorite ' .. auctionName)
 f.setBrowse({{itemKey = itemKey, minPrice = 99}}, true)
 f.event('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
 assert(f.db.market[auctionKey].min == 125 and not next(f.favorites))
 f.visible.buy = true
 f.event('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
 assert(f.db.market[auctionKey].min == 99 and not next(f.favorites))
 f.command('favorite ' .. auctionName)
 assert(f.favorites[90002])
 noRequests(f)
end)

test('partial and failing Auctionator cache exports preserve existing prices', function(f)
 f.openAH()
 f.command('target ' .. auctionName)
 f.db.market[auctionKey] = {min = 17}
 rawset(f.env, 'Auctionator', {API = true})
 f.command('ah')
 f.env.Auctionator.API = {v1 = {GetAuctionPriceByItemLink = fail}}
 f.command('ah')
 f.env.Auctionator.API.v1 = {GetAuctionPriceByItemLink = true, GetAuctionPriceByItemID = function(id, item)
  assert(id == 'ForeverGearKeeper' and item == 90002); f.calls.prices = f.calls.prices + 1; return -1
 end}
 f.command('ah')
 assert(f.calls.prices == 1 and f.db.market[auctionKey].min == 17)
 noRequests(f)
end)

test('late Auctionator load cancels pending pagination and job continuation', function(f)
 f.openAH()
 f.command('ah')
 assert(#f.browse == 1)
 f.setBrowse({}, false)
 f.event('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
 assert(f.calls.more == 1)
 f.event('ADDON_LOADED', 'Auctionator')
 f.event('AUCTION_HOUSE_BROWSE_RESULTS_ADDED')
 f.runTimers(1.1)
 f.runTimers(15)
 assert(#f.browse == 1 and f.calls.more == 1)
 assert(f.db.ahLastResult:find('Auctionator loaded', 1, true))
 f.command('search ' .. name)
 f.command('fullscan')
 assert(#f.browse == 1 and f.calls.replicate == 0)
end)

test('an already queued continuation stops if Auctionator appears', function(f)
 f.openAH()
 f.command('ah')
 f.event('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
 rawset(f.env, 'Auctionator', {})
 f.runTimers(1.1)
 assert(#f.browse == 1 and f.calls.more == 0)
end)

test('a vanished load detector stops queued browse continuations', function(f)
 f.openAH()
 f.command('ah')
 f.event('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
 f.env.C_AddOns.IsAddOnLoaded = fail
 f.runTimers(1.1)
 assert(#f.browse == 1)
end)

test('late Auctionator load ignores an outstanding replicate response', function(f)
 f.openAH()
 f.command('fullscan')
 assert(f.calls.replicate == 1)
 f.env.C_AuctionHouse.GetNumReplicateItems = function() f.calls.replicateReads = true; return 0 end
 f.event('ADDON_LOADED', 'Auctionator')
 f.event('REPLICATE_ITEM_LIST_UPDATE')
 f.runTimers(30)
 assert(not f.calls.replicateReads and f.calls.replicate == 1)
end)

test('Context lock and Alt-click do not take over AH or combat clicks', function(f)
 local button = f.newFrame('Button')
 local original = function() end
 button:SetScript('OnClick', original)
 f.addon.attachLockClick(button, function() return f.entry('bag-a') end)
 local overlay = f.frames[#f.frames]
 f.command('lockmode context')
 f.event('MODIFIER_STATE_CHANGED')
 assert(overlay:IsShown())
 f.visible.combat = true
 f.event('PLAYER_REGEN_DISABLED')
 assert(not overlay:IsShown())
 overlay.scripts.OnClick()
 f.openAH()
 assert(not next(f.db.lockOverrides) and #f.writes == 0 and not overlay:IsShown())
 f.visible.combat = false
 f.event('PLAYER_REGEN_ENABLED')
 assert(f.locked['0:1'] and not overlay:IsShown())
 overlay.scripts.OnClick()
 assert(not next(f.db.lockOverrides) and f.locked['0:1'])
 f.visible.combat = true
 f.closeAH()
 assert(f.locked['0:1'])
 f.visible.combat = false
 f.event('PLAYER_REGEN_ENABLED')
 assert(table.concat(f.writes, ',') == 'lock:0:1,unlock:0:1')
 assert(f.locked['0:2'] and button.scripts.OnClick == original)
end)

test('logout releases owned locks only outside combat', function(f)
 f.command('lockmode strict')
 f.visible.combat = true
 f.event('PLAYER_LOGOUT')
 assert(f.locked['0:1'] and #f.writes == 1)
 f.visible.combat = false
 f.event('PLAYER_LOGOUT')
 assert(not f.locked['0:1'] and f.locked['0:2'] and #f.writes == 2)
end)

test('destructive APIs stay intact and the secure popup hook is conditional', function(f)
 local popup = assert(f.hooks.StaticPopup_Show)
 popup('DELETE_ITEM')
 assert(f.calls.popupHides == 0 and f.calls.clears == 0)
 f.command('lockmode strict')
 f.visible.combat = true
 popup('DELETE_ITEM')
 assert(f.calls.popupHides == 0 and f.calls.clears == 0)
 f.visible.combat = false
 popup('UNRELATED_DIALOG')
 f.env.C_Cursor.GetCursorItem = function() return 'invalid' end
 popup('DELETE_ITEM')
 f.env.C_Cursor.GetCursorItem = function() return '0:1' end
 local native = f.env.C_Item
 f.env.C_Item = nil
 popup('DELETE_ITEM')
 rawset(f.env, 'C_Item', native)
 assert(f.calls.popupHides == 0 and f.calls.clears == 0)
 popup('DELETE_ITEM')
 assert(f.calls.popupHides == 1 and f.calls.clears == 1)
 for label, initial in pairs(f.globals) do
  assert(f.env[label] == initial, label .. ' was replaced')
 end
 for _, member in ipairs(f.nativeMembers) do
  assert(member[1][member[2]] == member[3], member[2] .. ' was replaced')
 end
end)

print(string.format('%d passed, %d failed', passed, failed))
if failed > 0 then os.exit(1) end
