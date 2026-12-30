-- Run from the repository root with lua development/tests/p0-6.lua.
-- An optional argument selects another runtime directory, for before/after comparison.
--
-- Earlier suites treated a native lock as a boolean with no consequences. This fixture
-- models what the 1.60.1 client does with one: a locked item cannot be picked up, used or
-- swapped, and an equipment set containing one is refused. It also delivers clicks to the
-- topmost mouse-enabled frame. It remains a model, not evidence of live-client behavior.
local source = (arg[1] or 'source') .. '/'
local passed, failed = 0, 0

local gear = {
 [13208] = {name = 'Bleak Howler Armguards', equip = 'INVTYPE_WRIST'},
 [90002] = {name = 'Synthetic Bracers', equip = 'INVTYPE_WRIST'},
 [90003] = {name = 'Synthetic Helm', equip = 'INVTYPE_HEAD'},
 [90020] = {name = 'Bleak Howler Armguards', equip = 'INVTYPE_WRIST'},
 [226773] = {name = 'Feralheart Cowl', equip = 'INVTYPE_HEAD'},
 [252561] = {name = 'Living Crown', equip = 'INVTYPE_HEAD'},
}
local function linkFor(id) return 'item:' .. id .. ' [' .. gear[id].name .. ']' end

local function setup(options)
 options = options or {}
 local addon, frames, timers, messages, hooks, widgets = {}, {}, {}, {}, {}, {}
 local calls = {lock = 0, unlock = 0, tooltips = 0, refresh = 0, clear = 0, infoScans = 0}
 local state = {combat = false, alt = false, ah = false, gamepad = false, merchant = false}
 local buyback, now = {}, 0
 local slots = {['0:1'] = {guid = 'a', id = 13208}, ['0:2'] = {guid = 'b', id = 90002}, ['6:1'] = {guid = 'bank', id = 13208}}
 local worn = {[1] = {guid = 'helm', id = 90003}}
 -- The client process keeps item locks across /reload, so the fixture can carry them over.
 local locked = options.locked or {}
 local cursor, popup
 for slot, item in pairs(options.slots or {}) do slots[slot] = item end

 local methods, noop = {}, function() end
 local function region(kind, name, parent)
  local r = setmetatable({kind = kind, name = name, parent = parent, events = {}, scripts = {}, shown = true, level = 1,
   mouse = kind == 'Button' or kind == 'CheckButton'},
   {__index = function(_, key) return methods[key] or (key:match('^Set') and noop or nil) end})
  frames[#frames + 1] = r
  return r
 end
 function methods:RegisterEvent(event) self.events[event] = true end
 function methods:SetScript(script, handler) self.scripts[script] = handler end
 function methods:GetName() return self.name end
 function methods:LockHighlight() self.highlighted = true end
 function methods:UnlockHighlight() self.highlighted = false end
 function methods:SetVerticalScroll(value) self.scrolled = value end
 function methods:GetParent() return self.parent end
 function methods:Show() self.shown = true end
 function methods:Hide() self.shown = false end
 function methods:SetShown(shown) self.shown = not not shown end
 function methods:IsShown() return self.shown end
 function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
 function methods:EnableMouse(on) self.mouse = on end
 function methods:SetFrameLevel(level) self.level = level end
 function methods:GetFrameLevel() return self.level end
 function methods:SetPoint(...) self.point = {...} end
 function methods:SetAllPoints(target) self.covers = target end
 function methods:SetMouseMotionEnabled(on) self.motion = on end
 function methods:IsObjectType(kind) return self.kind == kind end
 function methods:GetFrameStrata() return 'MEDIUM' end
 if not options.noPassThrough then function methods:SetPassThroughButtons(...) self.pass = {};for _, b in ipairs({...}) do self.pass[b] = true end end
 else function methods:SetPassThroughButtons() error('synthetic: unavailable') end end
 function methods:SetTexture(texture) self.texture = texture end
 function methods:SetVertexColor(r, g) self.lockColor = r == 1 and (g == 1 and 'gold' or g < .5 and 'red') end
 function methods:SetText(text) self.text = text end
 function methods:GetText() return self.text or '' end
 function methods:SetChecked(value) self.checked = value end
 function methods:GetChecked() return self.checked end
 function methods:GetStringHeight() return 12 end
 function methods:GetWidth() return 120 end
 function methods:GetHeight() return 120 end
 function methods:CreateTexture() return region('Texture', nil, self) end
 function methods:CreateFontString() return region('FontString', nil, self) end
 for _, key in ipairs({'RegisterForClicks', 'RegisterForDrag', 'ClearAllPoints', 'UpdateScrollChildRect', 'AddLine'}) do methods[key] = noop end

 local function key(loc) return loc.equipmentSlotIndex and loc.equipmentSlotIndex or loc.bagID .. ':' .. loc.slotIndex end
 local function itemAt(loc) if loc.equipmentSlotIndex then return worn[loc.equipmentSlotIndex] end;return slots[key(loc)] end
 local function location(bag, slot)
  return {bagID = bag, slotIndex = slot, GetBagAndSlot = function(self) return self.bagID, self.slotIndex end,
   IsBagAndSlot = function(self) return self.bagID ~= nil end}
 end
 local function equipped(slot) return {equipmentSlotIndex = slot, GetBagAndSlot = noop, IsBagAndSlot = function() return false end} end

 local function pickup(loc)
  local item = itemAt(loc)
  if cursor then
   -- Dropping: refused when the destination holds a locked item other than the one held.
   if item and item ~= cursor.item and locked[item.guid] then return false end
   local from = cursor.loc
   locked[cursor.item.guid] = nil
   local function put(where, value) if where.equipmentSlotIndex then worn[where.equipmentSlotIndex] = value else slots[key(where)] = value end end
   put(from, item ~= cursor.item and item or nil);put(loc, cursor.item)
   cursor = nil
   return true
  end
  if not item or locked[item.guid] then return false end
  cursor = {item = item, loc = loc};locked[item.guid] = true
  return true
 end

 local bags = region('Frame', 'ContainerFrameCombinedBags')
 local buttons = {}
 for slot = 1, 3 do
  local b = region('Button', nil, bags);b.level = 5;buttons[slot] = b
  b.GetBagID = function() return 0 end;b.GetID = function() return slot end
 end
 bags.EnumerateValidItems = function() return ipairs(buttons) end
 local wrist = region('Button', 'CharacterWristSlot');wrist.level = 5
 wrist.GetID = function() return 9 end
 local env
 env = setmetatable({
  ForeverGearKeeperDB = options.db, SlashCmdList = {}, UISpecialFrames = {}, UIParent = region('Frame'),
  Minimap = region('Minimap'), GameTooltip = region('GameTooltip'),
  ContainerFrameCombinedBags = bags, CharacterWristSlot = wrist, CreateFrame = region,
  C_Timer = {After = function(_, run) timers[#timers + 1] = run end},
  print = function(message) messages[#messages + 1] = message end,
  time = function() return 1700000000 end, date = os.date, UnitClass = function() return 'Druid', 'DRUID' end,
  InCombatLockdown = function() return state.combat end, IsAltKeyDown = function() return state.alt end,
  IsShiftKeyDown = function() return state.shift end, IsControlKeyDown = function() return state.ctrl end,
  ChatFrameUtil = {GetActiveWindow = function() return state.chat end},
  AuctionHouseFrame = {IsShown = function() return state.ah end},
  InputUtil = {IsGamepadUIEnabled = function() return state.gamepad end},
  GetInventoryItemLink = function(_, slot) if worn[slot] then return linkFor(worn[slot].id) end end,
  CursorHasItem = function() return cursor ~= nil end,
  GetTime = function() return now end, GetMouseFoci = function() return {state.hover} end,
  MerchantFrame = {IsShown = function() return state.merchant end},
  SpellCanTargetItem = function() return state.spell ~= nil end, C_Spell = {GetTargetSpellID = function() return state.spell or 0 end},
  GetNumBuybackItems = function() return #buyback end, GetBuybackItemLink = function(i) return buyback[i] and linkFor(buyback[i].id) end,
  BuybackItem = function(i) calls.buyback = (calls.buyback or 0) + 1;slots['0:3'] = table.remove(buyback, i) end,
  ClearCursor = function() calls.clear = calls.clear + 1;if cursor then locked[cursor.item.guid] = nil;cursor = nil end end,
  C_Cursor = {GetCursorItem = function() return cursor and cursor.loc end},
  hooksecurefunc = function(target, handler) assert(type(target) == 'string');hooks[target] = handler end,
  StaticPopup_Show = function(which, text, _, data)
   popup = which;if hooks.StaticPopup_Show then hooks.StaticPopup_Show(which, text, nil, data) end
  end,
  StaticPopup_Hide = function() calls.popupHide = (calls.popupHide or 0) + 1;popup = nil end,
  HandleModifiedItemClick = function(link, loc) if hooks.HandleModifiedItemClick then hooks.HandleModifiedItemClick(link, loc) end;return false end,
  ItemLocation = {CreateFromBagAndSlot = function(_, bag, slot) return location(bag, slot) end,
   CreateFromEquipmentSlot = function(_, slot) return equipped(slot) end},
  C_Container = {
   GetContainerNumSlots = function(bag) if bag == 0 then calls.infoScans = calls.infoScans + 1 end;return bag == 0 and (options.size or 3) or bag == 6 and 1 or 0 end,
   GetContainerItemInfo = function(bag, slot)
    local item = slots[bag .. ':' .. slot]
    if item then return {hyperlink = linkFor(item.id), stackCount = 1, itemID = item.id, isLocked = locked[item.guid] == true} end
   end,
  },
  C_Item = {
   GetItemInfo = function(item)
    local id = tonumber(item) or tonumber(tostring(item):match('item:(%d+)'));local g = id and gear[id]
    if g and not g.uncached then return g.name, linkFor(id), 3, 60, nil, nil, nil, nil, g.equip, nil, 1, 4 end
   end,
   GetItemIconByID = function(item) return tonumber(item) and 500000 + item or nil end,
   GetItemStats = function() return {ITEM_MOD_STAMINA_SHORT = 5} end,
   GetItemGUID = function(loc) local item = itemAt(loc);return item and item.guid end,
   IsLocked = function(loc) local item = itemAt(loc);return item ~= nil and locked[item.guid] == true end,
   LockItem = function(loc) calls.lock = calls.lock + 1;locked[itemAt(loc).guid] = true end,
   UnlockItem = function(loc) calls.unlock = calls.unlock + 1;locked[itemAt(loc).guid] = nil end,
  },
  C_TooltipInfo = {GetHyperlink = function() calls.tooltips = calls.tooltips + 1;return {lines = {{leftText = 'Item'}, {leftText = '+5 Stamina'}}} end},
  C_EquipmentSet = {
   GetEquipmentSetIDs = function() return {1} end, GetEquipmentSetInfo = function() return 'Raid' end,
   GetItemIDs = function() return {[9] = 13208} end,
   GetItemLocations = function() return {[9] = options.packed or 0x301} end,
  },
  -- The Forever client defines this and not EquipmentManager_UnpackLocation.
  EquipmentManager_GetLocationData = function(packed)
   assert(packed == 0x301);return {isPlayer = true, isBank = false, isBags = true, slot = 1, bag = 0}
  end,
  Baganator = {Constants = {RefreshReason = {ItemWidgets = 1}}, API = {
   RegisterCornerWidget = function(_, id, update, init) widgets[id] = {update = update, init = init} end,
   RegisterItemSetSource = function(_, _, callback) widgets.vendor = callback end,
   RequestItemButtonsRefresh = function() calls.refresh = calls.refresh + 1 end,
  }},
 }, {__index = _G})
 env._G = env
 if options.before then options.before(env) end
 for line in io.lines(source .. 'ForeverGearKeeper.toc') do
  if line:match('%.lua$') then assert(loadfile(source .. line, 't', env))('ForeverGearKeeper', addon) end
 end
 local f = {addon = addon, env = env, calls = calls, state = state, slots = slots, worn = worn, locked = locked, frames = frames,
  buttons = buttons, widgets = widgets, hooks = hooks, wrist = wrist, messages = messages}
 function f.event(name, ...) for _, frame in ipairs(frames) do if frame.events[name] then frame.scripts.OnEvent(frame, name, ...) end end end
 function f.tick(seconds) now = now + (seconds or 1);for _, frame in ipairs(frames) do if frame.scripts.OnUpdate and frame.shown then frame.scripts.OnUpdate(frame, seconds or 1) end end end
 function f.timers() local due = timers;timers = {};for _, run in ipairs(due) do run() end;return #due end
 function f.settle() f.tick();f.timers();f.tick() end
 function f.command(text) env.SlashCmdList.FOREVERGEARKEEPER(text);return messages[#messages] end
 function f.entry(guid) for _, e in ipairs(addon.inventoryAPI.live()) do if e.guid == guid then return e end end end
 -- A press goes to the highest visible mouse-enabled frame anchored to the button.
 local function target(button, mouseButton)
  local top = button
  for _, frame in ipairs(frames) do if (frame.parent == button or frame.covers == button) and frame.mouse and not (frame.pass and frame.pass[mouseButton]) and frame:IsVisible() and frame.level > top.level then top = frame end end
  return top
 end
 function f.hover(button) state.hover = button;f.tick(.01) end
 function f.press(button, loc)
  f.hover(button)
  if target(button, 'LeftButton') ~= button then return false, 'click intercepted' end
  if state.alt or state.shift or state.ctrl then env.HandleModifiedItemClick(linkFor(itemAt(loc).id), loc);return false, 'modified click' end
  local ok = pickup(loc);f.event('CURSOR_CHANGED');return ok
 end
 function f.drag(fromButton, from, toButton, to)
  if not f.press(fromButton, from) then return false end
  f.settle()
  local ok = f.press(toButton, to);f.event('BAG_UPDATE_DELAYED');f.settle();return ok
 end
 -- A right-click sells at a merchant and equips elsewhere; any click targets an item spell.
 function f.click(button, loc, mouseButton)
  f.hover(button);local top = target(button, mouseButton)
  if top ~= button then top.scripts.OnMouseUp(top, mouseButton);return 'blocked' end
  if state.spell then slots[key(loc)] = nil;return 'cast' end
  if mouseButton == 'RightButton' then
   if state.merchant then f.sell(loc);return 'sold' end
   return 'used'
  end
 end
 function f.sell(loc) buyback[#buyback + 1] = slots[key(loc)];slots[key(loc)] = nil;f.event('BAG_UPDATE_DELAYED');f.settle() end
 function f.merchant(open) state.merchant = open;f.event(open and 'MERCHANT_SHOW' or 'MERCHANT_CLOSED');f.settle() end
 function f.target(spell) state.spell = spell;f.event('CURRENT_SPELL_CAST_CHANGED') end
 function f.offer() local o = env.FGKBuybackOffer or nil;for _, frame in ipairs(frames) do if frame.name == 'FGKBuybackOffer' then o = frame end end;return o end
 function f.use(loc) local item = itemAt(loc);return item ~= nil and not locked[item.guid] end
 function f.equipSet() for _, item in pairs(slots) do if locked[item.guid] then return false end end;return true end
 function f.destroy(which)
  popup = nil;env.StaticPopup_Show(which or 'DELETE_ITEM', '', nil, {itemGUID = cursor and cursor.item.guid or f.gamepadGUID})
  if popup and not cursor and not state.gamepad then popup = nil end -- the dialog hides itself once the cursor is empty
  return popup ~= nil
 end
 f.bag, f.equipped, f.heldGUID = location, equipped, function() return cursor and cursor.item.guid end
 f.db = function() return env.ForeverGearKeeperDB end
 f.event('ADDON_LOADED', 'ForeverGearKeeper');f.event('PLAYER_LOGIN');f.settle()
 return f
end

local function test(label, run, options)
 local ok, err = xpcall(function() run(setup(options)) end, debug.traceback)
 if ok then passed = passed + 1 else failed = failed + 1;print('FAIL ' .. label .. ': ' .. err) end
end

local function normalInventory(f)
 assert(f.drag(f.buttons[1], f.bag(0, 1), f.buttons[3], f.bag(0, 3)), 'bag to empty bag slot')
 assert(f.slots['0:3'].guid == 'a' and not f.slots['0:1'])
 assert(f.drag(f.buttons[3], f.bag(0, 3), f.buttons[2], f.bag(0, 2)), 'swap two bag items')
 assert(f.slots['0:2'].guid == 'a' and f.slots['0:3'].guid == 'b')
 assert(f.drag(f.buttons[2], f.bag(0, 2), f.wrist, f.equipped(9)), 'bag to character slot')
 assert(f.worn[9].guid == 'a')
 assert(f.drag(f.wrist, f.equipped(9), f.buttons[1], f.bag(0, 1)), 'character slot to bag')
 assert(f.slots['0:1'].guid == 'a' and f.use(f.bag(0, 1)) and f.equipSet(), 'right-click use and equipment set')
end

local modes = {
 {'fresh profile'}, {'advisory', 'lockmode advisory'}, {'automatic', 'lockmode strict'}, {'legacy context', 'lockmode context'},
 {'guard off', 'guard off'}, {'review lock', 'reviewlock on'}, {'markers', 'markers on'}, {'alt-click enabled', 'altclick on'}, {'shortcut changed', 'shortcut ctrl+alt'},
}
for _, mode in ipairs(modes) do
 test('normal inventory works: ' .. mode[1], function(f) if mode[2] then f.command(mode[2]);f.settle() end;normalInventory(f) end)
end
for _, context in ipairs({'MERCHANT_SHOW', 'AUCTION_HOUSE_SHOW'}) do
 test('normal inventory works during ' .. context, function(f)
  f.state.ah = context == 'AUCTION_HOUSE_SHOW';f.state.merchant = context == 'MERCHANT_SHOW';f.event(context);f.settle();normalInventory(f)
 end)
end
test('normal inventory works after manually protecting every copy', function(f)
 for _, guid in ipairs({'a', 'b'}) do assert(f.addon.setOverride(f.entry(guid), 'locked')) end
 f.settle();normalInventory(f)
end)
test('bag and bank moves work with the bank open', function(f)
 f.event('BANKFRAME_OPENED');f.settle()
 assert(f.drag(f.buttons[1], f.bag(0, 1), f.buttons[3], f.bag(6, 2)) and f.slots['6:2'].guid == 'a', 'deposit')
 assert(f.drag(f.buttons[1], f.bag(6, 1), f.buttons[3], f.bag(0, 1)) and f.slots['0:1'].guid == 'bank', 'withdraw')
end)

test('FGK never calls the native lock or unlock APIs', function(f)
 for _, command in ipairs({'lockmode strict', 'guard on', 'reviewlock on', 'lockmode context', 'lockmode advisory', 'guard off', 'scan'}) do f.command(command);f.settle() end
 for _, event in ipairs({'MERCHANT_SHOW', 'BANKFRAME_OPENED', 'BANKFRAME_CLOSED', 'PLAYER_REGEN_ENABLED', 'PLAYER_LOGOUT'}) do f.event(event);f.settle() end
 assert(f.calls.lock == 0 and f.calls.unlock == 0)
end)

test('changing to Advisory and reloading leaves nothing locked, in or out of combat', function(f)
 f.state.combat = true
 f.command('lockmode advisory');f.event('PLAYER_LOGOUT')
 local reloaded = setup({db = f.db(), locked = f.locked, slots = f.slots})
 assert(f.db().lockMode == 'preview');normalInventory(reloaded)
end)

test('no frame is ever attached to an item button', function(f)
 f.command('lockmode strict');f.command('markers on');f.command('altclick on')
 f.state.alt = true;f.event('MODIFIER_STATE_CHANGED');f.settle()
 for _, frame in ipairs(f.frames) do
  local onItem = frame.parent == f.wrist;for _, b in ipairs(f.buttons) do onItem = onItem or frame.parent == b end
  assert(not onItem or frame.kind == 'Texture' or frame.kind == 'FontString', frame.kind .. ' covers an item button')
 end
end)

test('a stuck Alt state cannot swallow a drag', function(f)
 f.command('altclick on')
 f.state.alt = true;f.event('MODIFIER_STATE_CHANGED');f.settle()
 f.state.alt = false -- released while the client was unfocused: no event, no tick yet
 assert(f.press(f.buttons[1], f.bag(0, 1)))
end)

local function bagLock(f, button)
 for _, frame in ipairs(f.frames) do if frame.texture and frame.texture:find('Lock.tga', 1, true) and frame.parent == button then return frame:IsShown() and frame.lockColor or nil end end
end
test('Alt+Shift-click changes the padlock at once on default and Baganator buttons, on a fresh profile', function(f)
 local widget = f.widgets.fgk_small_lock;local texture = widget.init(f.env.CreateFrame('Button'))
 local details = {itemLocation = {bagID = 0, slotIndex = 1}, itemLink = linkFor(13208), itemCount = 1, guid = 'a'}
 f.command('scan');assert(bagLock(f, f.buttons[1]) == 'red' and widget.update(texture, details) and texture.lockColor == 'red')
 f.state.alt = true;f.state.shift = true;local before = f.calls.refresh
 f.press(f.buttons[1], f.bag(0, 1))
 assert(bagLock(f, f.buttons[1]) == nil and not widget.update(texture, details) and f.calls.refresh > before)
 f.press(f.buttons[1], f.bag(0, 1))
 assert(bagLock(f, f.buttons[1]) == 'red' and widget.update(texture, details))
 assert(not f.locked.a and f.calls.lock == 0 and not next(f.db().gearAssignments))
end)
test('Advisory and paused protection show no red padlock', function(f)
 local texture = f.widgets.fgk_small_lock.init(f.env.CreateFrame('Button'))
 local details = {itemLocation = {bagID = 0, slotIndex = 1}, itemLink = linkFor(13208), itemCount = 1, guid = 'a'}
 for _, pair in ipairs({{'lockmode advisory', 'lockmode automatic'}, {'guard off', 'guard on'}}) do
  f.command(pair[1]);assert(bagLock(f, f.buttons[1]) == nil, pair[1])
  assert(not f.widgets.fgk_small_lock.update(texture, details), pair[1] .. ' in Baganator')
  f.command(pair[2]);assert(bagLock(f, f.buttons[1]) == 'red', pair[2])
 end
end)
test('a saved shortcut choice is kept and the command reports it', function(f)
 assert(f.db().altClick == false and f.command('altclick'):find('is off', 1, true) and f.db().altClick == false)
 assert(f.command('altclick on'):find('Alt+Shift+left-click protection shortcut is on', 1, true) and f.db().altClick == true)
end, {db = {lockMode = 'strict', altClick = false}})

test('only Alt+Shift+left-click toggles protection, and not while a chat box is open', function(f)
 f.command('altclick on');local saved = f.db().lockOverrides.a
 for _, keys in ipairs({{'alt'}, {'shift'}, {'ctrl', 'alt'}, {'ctrl', 'shift'}, {'ctrl', 'alt', 'shift'}, {'alt', 'shift', 'chat'}}) do
  f.state.alt, f.state.shift, f.state.ctrl, f.state.chat = nil, nil, nil, nil
  for _, key in ipairs(keys) do f.state[key] = true end
  f.press(f.buttons[1], f.bag(0, 1));assert(f.db().lockOverrides.a == saved, table.concat(keys, '+'))
 end
 f.state.chat = nil;f.press(f.buttons[1], f.bag(0, 1));assert(f.db().lockOverrides.a == 'unlocked')
end)
test('Alt+Shift-click toggles protection without moving the item', function(f)
 f.command('altclick on');f.state.alt = true;f.state.shift = true
 f.press(f.buttons[1], f.bag(0, 1));assert(f.db().lockOverrides.a == 'unlocked')
 f.press(f.buttons[1], f.bag(0, 1));assert(f.db().lockOverrides.a == 'locked' and not f.heldGUID())
 f.command('altclick off');f.press(f.buttons[1], f.bag(0, 1));assert(f.db().lockOverrides.a == 'locked')
 f.command('altclick on');f.command('lockmode advisory');f.press(f.buttons[1], f.bag(0, 1));assert(f.db().lockOverrides.a == 'locked')
 f.command('lockmode strict');f.state.ah = true;f.press(f.buttons[1], f.bag(0, 1));assert(f.db().lockOverrides.a == 'locked')
end)

local combos = {['alt+shift'] = {'alt', 'shift'}, alt = {'alt'}, ['ctrl+alt'] = {'ctrl', 'alt'}, ['ctrl+shift'] = {'ctrl', 'shift'}, ['ctrl+alt+shift'] = {'ctrl', 'alt', 'shift'}}
local function hold(f, keys)
 f.state.alt, f.state.shift, f.state.ctrl = nil, nil, nil
 for _, key in ipairs(keys) do f.state[key] = true end
end
test('each selectable shortcut works alone and is saved', function(f)
 for chosen in pairs(combos) do
  assert(f.command('shortcut ' .. chosen):lower():find(chosen .. '+left-click protection shortcut is on', 1, true) and f.db().shortcut == chosen)
  for held, keys in pairs(combos) do
   f.addon.setOverride(f.entry('a'), 'locked');hold(f, keys);f.press(f.buttons[1], f.bag(0, 1))
   assert(f.db().lockOverrides.a == (held == chosen and 'unlocked' or 'locked'), chosen .. ' with ' .. held)
  end
 end
 -- Only Shift links into chat, so an open chat box matters only then.
 f.state.chat = true
 for chosen, result in pairs({alt = 'unlocked', ['ctrl+shift'] = 'locked'}) do
  f.command('shortcut ' .. chosen);f.addon.setOverride(f.entry('a'), 'locked');hold(f, combos[chosen]);f.press(f.buttons[1], f.bag(0, 1))
  assert(f.db().lockOverrides.a == result, chosen .. ' with chat open')
 end
end)
test('shortcut commands accept any order, refuse unsafe keys and keep the choice when off', function(f)
 local d = f.db();f.command('shortcut Shift-Control');assert(d.shortcut == 'ctrl+shift' and d.altClick == true)
 for _, bad in ipairs({'shift', 'ctrl', 'x', 'alt x', '+'}) do
  assert(f.command('shortcut ' .. bad):find('Use /fgk shortcut', 1, true) and d.shortcut == 'ctrl+shift' and d.altClick == true, bad)
 end
 f.command('shortcut off');assert(d.altClick == false and d.shortcut == 'ctrl+shift')
 f.command('altclick on');assert(d.altClick == true and d.shortcut == 'ctrl+shift')
end)
test('the Admin window selects one shortcut and follows the command', function(f)
 f.command('admin')
 local function box(text)
  for _, r in ipairs(f.frames) do if r.kind == 'FontString' and r.text and r.text:find(text, 1, true) == 1 and r.parent.name == 'FGKAdminPanel' then return r.point[2] end end
  error('no choice ' .. text)
 end
 local function only(text)
  for _, name in ipairs({'Alt+Shift (', 'Alt (', 'Ctrl+Alt (', 'Ctrl+Shift (', 'Ctrl+Alt+Shift (', 'Off'}) do assert(not not box(name):GetChecked() == (name == text), text .. ' / ' .. name) end
 end
 only('Alt+Shift (')
 box('Ctrl+Alt (').scripts.OnClick(box('Ctrl+Alt ('));only('Ctrl+Alt (');assert(f.db().shortcut == 'ctrl+alt')
 box('Off').scripts.OnClick(box('Off'));only('Off');assert(f.db().altClick == false)
 f.command('shortcut alt');only('Alt (')
end)
test('an unknown saved shortcut uses the default and is not overwritten', function(f)
 assert(f.addon.shortcut().id == 'alt+shift' and f.db().shortcut == 'future')
end, {db = {lockMode = 'strict', shortcut = 'future'}})

test('destroying a protected item is cancelled and leaves it movable', function(f)
 f.press(f.buttons[1], f.bag(0, 1))
 assert(not f.destroy() and not f.heldGUID() and f.messages[#f.messages]:find('Destroy cancelled', 1, true))
 assert(not f.calls.popupHide, 'must not drive the shared dialog from addon code')
 normalInventory(f)
end)
test('exempt items, Advisory, paused protection and combat leave the destroy dialog alone', function(f)
 local function untouched() f.press(f.buttons[1], f.bag(0, 1));assert(f.destroy('DELETE_GOOD_ITEM') and f.heldGUID() == 'a');f.env.ClearCursor() end
 f.command('lockmode advisory');untouched()
 f.command('lockmode strict');f.command('guard off');untouched()
 f.command('guard on');f.state.combat = true;untouched();f.state.combat = false
 f.addon.setOverride(f.entry('a'), 'unlocked');untouched()
end)
test('a gamepad destroy dialog produces a warning rather than a false success', function(f)
 f.state.gamepad = true;f.gamepadGUID = 'a'
 assert(f.destroy() and f.messages[#f.messages]:find('is protected', 1, true) and f.calls.clear == 0)
end)

test('scans, marker updates and Baganator refreshes wait while an item is held', function(f)
 local widget = f.widgets.fgk_small_lock;local drawn = widget.init(f.env.CreateFrame('Button'))
 local details = {itemLocation = {bagID = 0, slotIndex = 1}, itemLink = linkFor(13208), itemCount = 1, guid = 'a'}
 assert(f.press(f.buttons[1], f.bag(0, 1)))
 assert(f.locked.a and widget.update(drawn, details) and drawn.lockColor == 'red', 'a dragged item is not shown as locked')
 local scans, refreshes = f.calls.infoScans, f.calls.refresh
 f.event('BAG_UPDATE_DELAYED');for _ = 1, 5 do f.settle() end
 assert(f.calls.infoScans == scans and f.calls.refresh == refreshes)
 for _, frame in ipairs(f.frames) do assert(not (frame.texture and frame.texture:find('Lock.tga', 1, true) and frame.parent == f.buttons[1] and frame:IsShown() and frame.lockColor ~= 'red'), 'gold padlock on a held item') end
 assert(f.press(f.buttons[3], f.bag(0, 3)));f.settle();f.settle()
 assert(f.calls.infoScans > scans and f.entry('a').slot == '0:3')
end)
test('unchanged automatic scans do not redraw Baganator', function(f)
 f.event('BAG_UPDATE_DELAYED');f.settle();local before = f.calls.refresh
 for _ = 1, 5 do f.event('BAG_UPDATE_DELAYED');f.settle() end
 assert(f.calls.refresh == before)
 f.addon.setOverride(f.entry('a'), 'unlocked');f.settle();assert(f.calls.refresh > before)
end)
test('unrelated and failed item loads do not cause a rescan loop', function(f)
 local before = f.calls.infoScans
 for _ = 1, 5 do f.event('GET_ITEM_INFO_RECEIVED', 12345, true);f.event('GET_ITEM_INFO_RECEIVED', 13208, false);f.settle() end
 assert(f.calls.infoScans == before)
end)
test('an item the inventory is waiting for does cause a rescan', function(f)
 gear[90003].uncached = nil
 assert(not f.entry('helm').quality)
 f.event('GET_ITEM_INFO_RECEIVED', 90003, true);f.settle();assert(f.entry('helm').quality == 3)
end, {before = function() gear[90003].uncached = true end})

local many = {}
for i = 1, 60 do many['0:' .. i] = {guid = 'many' .. i, id = 91000 + i};gear[91000 + i] = {name = 'Bulk Bracers ' .. i, equip = 'INVTYPE_WRIST'} end
test('open bags do not reclassify items on every poll', function(f)
 f.command('markers on');f.tick();local before = f.calls.tooltips
 for _ = 1, 20 do f.tick() end
 assert(f.calls.tooltips - before <= 10, (f.calls.tooltips - before) .. ' tooltip reads during 20 idle polls')
end, {slots = many, size = 60})
test('one scan of 60 comparable items reads each tooltip a bounded number of times', function(f)
 f.command('markers on');f.command('protection');f.calls.tooltips = 0
 f.command('scan');assert(f.calls.tooltips <= 200, f.calls.tooltips .. ' tooltip reads')
end, {slots = many, size = 60})

test('actual locks from another source are displayed, counted and never released', function(f)
 local icon
 f.locked.b = true;f.command('scan')
 for _, frame in ipairs(f.frames) do if frame.texture and frame.texture:find('Lock.tga', 1, true) and frame.parent == f.buttons[2] then icon = frame end end
 assert(icon and icon:IsShown() and icon.point[1] == 'BOTTOMLEFT' and icon.lockColor == 'gold')
 assert(f.addon.nativeStatus(f.entry('b')):find('^Yes') and f.addon.nativeStatus(f.entry('a')) == 'No')
 assert(f.command('lockstatus'):find('Items the client reports as locked: 1', 1, true))
 f.addon.setOverride(f.entry('b'), 'unlocked');f.command('lockmode advisory');assert(f.locked.b)
 assert(icon:IsShown() and icon.lockColor == 'gold', 'FGK cannot clear a client lock')
end)

test('Baganator plain-table locations resolve to the exact copy', function(f)
 local button = f.env.CreateFrame('Button');local widget = f.widgets.fgk_small_lock;local texture = widget.init(button)
 local details = {itemLocation = {bagID = 0, slotIndex = 2}, itemLink = linkFor(90002), itemCount = 1, guid = 'b'}
 local ordinary = f.addon.lockPolicy(f.entry('b'))
 assert(widget.update(texture, details) == ordinary and f.addon.baganatorEntry(button).guid == 'b')
 f.locked.b = true;assert(widget.update(texture, details) == true and texture.lockColor == 'gold');f.locked.b = nil
 f.addon.setOverride(f.entry('b'), 'unlocked');f.addon.inventoryAPI.toggleVendor(f.entry('b'))
 assert(f.widgets.vendor({bagID = 0, slotIndex = 2}, 'b', linkFor(90002))[1].name == 'To Vendor')
 for _, frame in ipairs(f.frames) do assert(frame.parent ~= button or frame.kind == 'Texture') end
end)

test('native equipment sets resolve through the Forever location API', function(f)
 assert(f.addon.sets.saved(f.entry('a'))[1] == 'Raid' and #f.addon.sets.possible(f.entry('a')) == 0)
 assert(not next(f.db().gearAssignments), 'recommendations and saved sets must not assign gear')
end)

test('existing decisions survive, and Advisory is never switched on the player', function(f)
 local d = f.db()
 assert(d.lockMode == 'preview' and d.lockOverrides.a == 'locked' and d.gearAssignments.b.Test and d.reviewDecisions.a == 'Keep' and d.keep['synthetic bracers'])
 f.command('guard on');assert(d.lockMode == 'preview')
end, {db = {lockMode = 'preview', guardEnabled = true, lockOverrides = {a = 'locked'}, gearCategories = {Test = true},
 gearAssignments = {b = {Test = true}}, reviewDecisions = {a = 'Keep'}, keep = {['synthetic bracers'] = true}}})

-- The client isolates handler errors, so a failure during window construction leaves
-- whatever was created so far. A shown 850x570 mouse-enabled frame would cover the bags.
test('a window that fails to build cannot stay over the screen', function(f)
 for _, frame in ipairs(f.frames) do assert(frame.name ~= 'ForeverGearKeeperFrame' or not frame:IsShown()) end
end, {before = function(env)
 local create = env.CreateFrame
 env.CreateFrame = function(kind, name, parent, template)
  if template == 'UIPanelScrollFrameTemplate' then error('synthetic missing template') end
  local frame = create(kind, name, parent, template)
  frame.SetScript = function(self, script, handler)
   self.scripts[script] = script == 'OnEvent' and function(...) pcall(handler, ...) end or handler
  end
  return frame
 end
end})

-- Sale and disenchant guard. 'a' is protected; 'b' is exempted.
local function guarded(f) f.addon.setOverride(f.entry('a'), 'locked');f.addon.setOverride(f.entry('b'), 'unlocked') end
test('a right-click cannot sell a protected item, and exempt items still sell', function(f)
 guarded(f);f.merchant(true)
 assert(f.click(f.buttons[1], f.bag(0, 1), 'RightButton') == 'blocked' and f.slots['0:1'].guid == 'a')
 assert(f.messages[#f.messages]:find('Sale blocked', 1, true))
 assert(f.click(f.buttons[2], f.bag(0, 2), 'RightButton') == 'sold')
 assert(not f.offer(), 'an exempt sale needs no buyback offer')
end)
test('protected items can be moved and swapped while a merchant is open', function(f)
 guarded(f);f.merchant(true);normalInventory(f)
end)
test('the shield is gone as soon as the merchant closes, even without a close event', function(f)
 guarded(f);f.merchant(true);f.click(f.buttons[1], f.bag(0, 1), 'RightButton')
 f.state.merchant = false;assert(f.click(f.buttons[1], f.bag(0, 1), 'RightButton') == 'used')
 f.merchant(true);f.merchant(false);assert(f.click(f.buttons[1], f.bag(0, 1), 'RightButton') == 'used')
end)
test('the shield follows the item when a button is reused under a still mouse', function(f)
 guarded(f);f.merchant(true);assert(f.click(f.buttons[1], f.bag(0, 1), 'RightButton') == 'blocked')
 f.slots['0:1'], f.slots['0:2'] = f.slots['0:2'], f.slots['0:1']
 assert(f.click(f.buttons[1], f.bag(0, 1), 'RightButton') == 'sold')
end)
test('Advisory, paused protection and combat never block a sale', function(f)
 guarded(f);f.merchant(true)
 local function sells() local item = f.slots['0:1'];assert(f.click(f.buttons[1], f.bag(0, 1), 'RightButton') == 'sold');f.slots['0:1'] = item end
 f.command('lockmode advisory');sells();f.command('lockmode strict');f.command('guard off');sells()
 f.command('guard on');f.state.combat = true;sells()
end)
test('without left-button pass-through no sale shield is created', function(f)
 guarded(f);f.merchant(true);normalInventory(f)
 assert(f.click(f.buttons[1], f.bag(0, 1), 'RightButton') == 'sold')
 assert(f.command('lockstatus'):find('Sale blocking: unavailable', 1, true))
end, {noPassThrough = true})
test('Disenchant cannot target a protected item with either button', function(f)
 guarded(f);f.target(13262)
 for _, b in ipairs({'LeftButton', 'RightButton'}) do assert(f.click(f.buttons[1], f.bag(0, 1), b) == 'blocked') end
 assert(f.slots['0:1'].guid == 'a' and f.click(f.buttons[2], f.bag(0, 2), 'LeftButton') == 'cast')
 f.target(nil)
 assert(f.press(f.buttons[1], f.bag(0, 1)), 'normal clicks return once the spell ends')
end)
test('enchants and armor kits can still target a protected item', function(f)
 guarded(f);f.target(7418);assert(f.click(f.buttons[1], f.bag(0, 1), 'LeftButton') == 'cast')
end)
test('a sale the shield cannot see is offered back but never bought automatically', function(f)
 guarded(f);f.merchant(true);f.sell(f.bag(0, 1))
 local offer = f.offer();assert(offer and offer:IsShown() and not f.calls.buyback)
 for _ = 1, 5 do f.event('MERCHANT_UPDATE');f.settle() end;assert(#f.addon.guardTest.offers() == 1 and not f.calls.buyback)
 offer.buy.scripts.OnClick();assert(f.calls.buyback == 1 and f.slots['0:3'].guid == 'a' and not offer:IsShown())
end)
test('closing the merchant withdraws the buyback offer', function(f)
 guarded(f);f.merchant(true);f.sell(f.bag(0, 1));f.merchant(false);assert(not f.offer():IsShown())
end)

test('window lists show item icons, a placeholder when unknown, and none on headings', function(f)
 local window
 for _, frame in ipairs(f.frames) do if frame.name == 'ForeverGearKeeperFrame' then window = frame end end
 f.command('protection')
 assert(not window.rows[1].icon:IsShown(), 'heading')
 local seen = {};for i = 2, #window.rows do local row = window.rows[i];if row:IsShown() then assert(row.icon:IsShown());seen[row.icon.texture] = true end end
 assert(seen[513208] and seen[590002])
 f.command('favorites');assert(window.rows[2].icon.texture:find('QuestionMark', 1, true))
 assert(not window.rows[1].icon:IsShown(), 'a reused row must clear its icon')
 for _, row in ipairs(f.addon.test.buildRows(true)) do assert(not row.icon) end
end)

-- Specialization view.
local both = {slots = {['0:1'] = {guid = 'cowl', id = 226773}, ['0:2'] = {guid = 'crown', id = 252561}, ['0:3'] = {guid = 'b', id = 90002}}}
local specNames = {'Bear', 'Cat', 'Resto', 'Balance', 'All'}
local function window(f) for _, frame in ipairs(f.frames) do if frame.name == 'ForeverGearKeeperFrame' then return frame end end end
local function pick(f, name) window(f).specs[name].scripts.OnClick() end
local function texts(f) local out = {};for _, row in ipairs(window(f).rows) do if row:IsShown() then out[#out + 1] = row.head.text end end;return out end
local function selected(f) local out = {};for name, b in pairs(window(f).specs) do assert(b.mark:IsShown() == b.highlighted);if b.highlighted then out[#out + 1] = name end end;assert(#out == 1);return out[1] end
local function dump(value)
 if type(value) ~= 'table' then return tostring(value) end
 local keys = {};for k in pairs(value) do keys[#keys + 1] = tostring(k) .. '=' .. dump(value[k]) end
 table.sort(keys);return '{' .. table.concat(keys, ',') .. '}'
end

test('each specialization button immediately reorders and annotates the inventory list', function(f)
 window(f):Show()
 pick(f, 'Balance');assert(texts(f)[1]:find('Feralheart Cowl', 1, true) and texts(f)[1]:find('Balance: pre-raid #1 Head', 1, true), texts(f)[1])
 pick(f, 'Resto');assert(texts(f)[1]:find('Living Crown', 1, true) and texts(f)[1]:find('Resto: pre-raid #1 Head', 1, true), texts(f)[1])
 assert(not table.concat(texts(f)):find('Balance:', 1, true))
 pick(f, 'All');assert(table.concat(texts(f)):find('Balance:', 1, true) and table.concat(texts(f)):find('Resto:', 1, true))
end, both)
test('the Gear list shows only the selected specialization', function(f)
 for _, b in ipairs(f.frames) do if b.text == 'Gear' and b.scripts.OnClick then window(f):Show();b.scripts.OnClick() end end
 for _, name in ipairs({'Bear', 'Cat', 'Resto', 'Balance'}) do
  pick(f, name);local rows = texts(f);assert(#rows == #f.addon.gear[name])
  for _, row in ipairs(rows) do assert(row:find(name .. ' #', 1, true), row) end
 end
end, both)
test('exactly one specialization is highlighted, and it survives a reload', function(f)
 for _, name in ipairs(specNames) do
  pick(f, name);assert(selected(f) == name)
  local again = setup({db = f.db()});assert(selected(again) == name)
 end
 f.db().selectedSpec = 'Removed';assert(selected(setup({db = f.db()})) == 'Bear')
 assert(selected(setup()) == 'Bear')
end, both)
test('switching specialization changes no assignment, protection or other saved data', function(f)
 f.addon.setOverride(f.entry('cowl'), 'locked');f.addon.setOverride(f.entry('b'), 'unlocked')
 f.addon.sets.setAssignment(f.entry('crown'), 'Resto - Healing', true)
 local function state()
  local saved = f.db().selectedSpec;f.db().selectedSpec = nil;local out = dump(f.db());f.db().selectedSpec = saved
  for _, e in ipairs(f.addon.inventoryAPI.live()) do
   local locked, why = f.addon.lockPolicy(e);local class, reason = f.addon.inventoryAPI.classification(e)
   out = out .. table.concat({e.guid, tostring(locked), why, class, reason}, '|')
  end
  return out
 end
 window(f):Show();local before = state()
 for _, view in ipairs({'protection', 'vendor', 'mail', 'favorites', 'set Resto - Healing'}) do
  f.command(view);for _, name in ipairs(specNames) do pick(f, name);assert(state() == before, view .. ' / ' .. name) end
 end
end, both)
test('physical hit and crit gear is not rated as Balance gear', function(f)
 local function rated(guid) for _, r in ipairs(f.addon.inventoryAPI.ownedRanks(f.entry(guid))) do if r.role == 'Balance' then return true end end end
 assert(rated('a') and not rated('b'))
end, {before = function(env)
 env.C_Item.GetItemStats = function(link)
  if link:find('13208', 1, true) then return {ITEM_MOD_SPELL_POWER_SHORT = 10} end
  return {ITEM_MOD_HIT_RATING_SHORT = 5, ITEM_MOD_AGILITY_SHORT = 20}
 end
end})
test('gear lists hold at most five sourced, identified, pre-raid items per slot', function(f)
 for _, name in ipairs({'Bear', 'Cat', 'Resto', 'Balance'}) do
  local list, count, seen = f.addon.gear[name], {}, {}
  for _, r in ipairs(list) do
   local label = name .. ' ' .. r.slot .. ' ' .. tostring(r.name)
   assert(r.name ~= '' and r.source ~= '' and r.why ~= '' and r.note and r.method ~= '', label)
   assert(math.type(r.id) == 'integer' and r.id > 0, label);assert(r.guides:find('#%d'), label)
   count[r.slot] = (count[r.slot] or 0) + 1;assert(r.rank == count[r.slot] and r.rank <= 5, label)
   assert(not seen[r.slot .. r.name]);seen[r.slot .. r.name] = true
   for _, raid in ipairs({'Hyjal Summit', 'Barrow Deeps', 'Onyxia'}) do assert(not r.source:find(raid, 1, true), label) end
  end
  for _, slot in ipairs({'Head', 'Neck', 'Shoulders', 'Back', 'Chest', 'Wrists', 'Hands', 'Waist', 'Legs', 'Feet', 'Ring 1', 'Ring 2', 'Trinket 1', 'Trinket 2', 'Weapon (2H)'}) do
   assert((count[slot] or 0) >= 4, name .. ' ' .. slot)
  end
  assert(count.Idol >= 3)
 for _, r in ipairs(list) do if r.rank == 1 and r.slot:find(' 1$') then assert(not seen[r.slot:gsub('1$', '2') .. r.name], r.name) end end
 end
 assert(#f.addon.consumables.Balance > 0)
end)

local function listed(f, id, name)
 local out = {};for _, r in ipairs(f.addon.inventoryAPI.ranks({id = id, link = 'item:' .. id .. ' [' .. name .. ']', name = name})) do out[#out + 1] = r.role .. ' #' .. r.rank .. ' ' .. r.slot end
 return table.concat(out, ', ')
end
test('an item is ranked by its ID, not by a name shared across versions', function(f)
 assert(listed(f, 19595, "Dryad's Wrist Bindings"):find('Balance #2 Wrists', 1, true))
 assert(listed(f, 19597, "Dryad's Wrist Bindings") == '')
 assert(listed(f, 12543, 'Songstone of Ironforge') ~= '' and listed(f, 12543, 'Songstone of Ironforge') == listed(f, 12545, 'Eye of Orgrimmar'))
 assert(listed(f, 13258, 'Slaghide Gauntlets of the Champion') == 'Bear #2 Hands' and listed(f, 13258, 'Slaghide Gauntlets of the Whale') == '')
 assert(listed(f, 13258, 'Slaghide Gauntlets of Magic'):find('^Balance #%d Hands$'))
end)
local function weapons(link)
 local id = tonumber(link:match('item:(%d+)'))
 return id == 13208 and {'Speed 3.60', '(50.00 damage per second)'} or {'Speed 2.00', '(56.00 damage per second)'}
end
test('feral weapons are rated by weapon DPS and not by speed', function(f)
 local function rank(guid, role) for _, r in ipairs(f.addon.inventoryAPI.ownedRanks(f.entry(guid))) do if r.role == role then return r.rank end end end
 for _, role in ipairs({'Bear', 'Cat'}) do assert(rank('b', role) == 1 and rank('a', role) == 2, role) end
end, {before = function(env)
 env.C_Item.GetItemStats = function(link) return {ITEM_MOD_ATTACK_POWER_SHORT = link:find('13208', 1, true) and 80 or 0, ITEM_MOD_STAMINA_SHORT = 5} end
 env.C_TooltipInfo.GetHyperlink = function(link) local l = weapons(link);return {lines = {{leftText = 'Weapon'}, {leftText = l[1]}, {leftText = l[2]}}} end
end})
test('a listed item stays only a suggestion, separate from the owned estimate', function(f)
 local e = f.entry('cowl');local api, sets = f.addon.inventoryAPI, f.addon.sets
 assert(#api.ranks(e) > 0 and #sets.recommend(e) > 0 and #sets.assigned(e) == 0)
 for _, r in ipairs(api.ranks(e)) do assert(r.guides) end
 for _, r in ipairs(api.ownedRanks(e)) do assert(not r.slot and not r.guides) end
end, both)
test('the Gear list names the guides and counts only the listed version as owned', function(f)
 for _, b in ipairs(f.frames) do if b.text == 'Gear' and b.scripts.OnClick then window(f):Show();b.scripts.OnClick() end end
 pick(f, 'Resto');local found
 for _, row in ipairs(window(f).rows) do if row:IsShown() and row.head.text:find('Bleak Howler Armguards', 1, true) then found = row.head.text end end
 assert(found and found:find('MISSING', 1, true), found)
end, {slots = {['0:1'] = {guid = 'low', id = 90020}}})

print(string.format('%d passed, %d failed', passed, failed))
if failed > 0 then os.exit(1) end
