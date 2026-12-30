local _, A = ...
local api=A.inventoryAPI
-- FGK never calls C_Item.LockItem or C_Item.UnlockItem. The client uses that flag for an
-- item that is already in use: a locked item cannot be picked up, equipped, banked or
-- switched by an equipment set. Protection is a saved preference, not an item lock.
local function safe(fn,...) if type(fn)~='function' then return end;local ok,a,b=pcall(fn,...);if ok then return a,b end end
local function db() return api.db() end
-- Keep the legacy saved value; Advisory is the user-facing name.
local function modeLabel(mode)
 if mode=='preview' then return 'Advisory' end
 return 'Automatic'
end
local function liveLocation(e)
 if not e or not e.guid or not ItemLocation or not C_Item then return end
 local loc
 if e.where=='Equipped' then loc=safe(ItemLocation.CreateFromEquipmentSlot,ItemLocation,e.slot)
 elseif e.where=='Bag' or (e.where=='Bank' and api.bankOpen()) then local b,s=tostring(e.slot):match('^(%-?%d+):(%d+)$');if b then loc=safe(ItemLocation.CreateFromBagAndSlot,ItemLocation,tonumber(b),tonumber(s)) end end
 if loc and safe(C_Item.GetItemGUID,loc)==e.guid then return loc end
end
A.liveLocation=liveLocation
function A.lockPolicy(e)
 local d=db();if not d then return false,'Unavailable' end
 local override=e.guid and d.lockOverrides[e.guid]
 if override=='unlocked' then return false,'Manual exemption' end
 if override=='locked' then return true,'Manual protection' end
 if api.ineligible(e) then return false,'Automatic' end
 local state=api.classification(e)
 -- Only protect actual equipment, explicitly manual items, tools/quest/unique items; no auto lock ordinary supplies.
 local eligible=api.isEquipment(e) or e.classID==12 or api.utility(e) or d.keep[api.key(e.name)] or api.key(e.name)=='fiery blaze enchantment' or api.key(e.name)=='attuned dampener'
 return not not (eligible and (state=='KEEP' or (state=='REVIEW' and d.reviewLock))), 'Automatic'
end
-- Reports what the client says. The lock always belongs to the client or another addon.
function A.lockStatus(e)
 local loc=liveLocation(e);if not loc then return nil end
 local locked=safe(C_Item.IsLocked,loc)
 if locked==true or locked==false then return locked end
end
function A.nativeStatus(e)
 local locked=A.lockStatus(e)
 if locked==true then return 'Yes (client or another addon)' end
 if locked==false then return 'No' end
 return 'Unknown (exact live copy or API unavailable)'
end
function A.reviewStatus(e)
 local d=db();if not e.guid then return 'Unknown (exact copy unresolved)' end
 if d.reviewDecisions[e.guid] then return 'Reviewed - '..d.reviewDecisions[e.guid] end
 if d.vendorApproved[e.guid]==e.link then return 'Reviewed - Sell (vendor approved)' end
 if #A.sets.assigned(e)>0 then return 'Reviewed - Keep (assigned set)' end
 return 'Needs Review'
end
function A.setReview(e,decision)
 if not liveLocation(e) then api.say('A verified live item copy is required.');return end
 -- Review is advisory, independent of lock mode and vendor approval.
 db().reviewDecisions[e.guid]=decision~='Review' and decision or nil
 A.refreshProtection();A.openItem(e)
end
local function enforcing() local d=db();return d and d.guardEnabled~=false and d.lockMode~='preview' end
A.enforcing=enforcing
-- The client also reports the item on the cursor as locked; that is only a drag.
local function held(e)
 local loc=C_Cursor and safe(C_Cursor.GetCursorItem);return loc and C_Item and safe(C_Item.GetItemGUID,loc)==e.guid
end
-- The padlock is red for an item FGK protects and gold for a lock the client reports.
-- Advisory and paused modes protect nothing, so they show no red padlock.
function A.lockIcon(e,protected)
 if A.lockStatus(e)==true and not held(e) then return 'client' end
 if not e.guid or not enforcing() then return nil end
 if protected==nil then protected=A.lockPolicy(e) end
 return protected and 'fgk' or nil
end
function A.colorLock(t,kind)
 if kind=='fgk' then t:SetVertexColor(1,.25,.25) else t:SetVertexColor(1,1,1) end
end
function A.refreshProtection()
 if A.updateMarkers then A.updateMarkers() end;if A.refreshBaganator then A.refreshBaganator() end;if A.refreshMain then A.refreshMain() end
end
local function reportOverride(e,value)
 local item=e.link or e.name;local text
 if value=='locked' then text='Protected '..item..'. You can still move, equip and bank it.'
 elseif value=='unlocked' then text='Unprotected '..item..'. It stays exempt from automatic protection.'
 else text='Automatic protection restored for '..item..'.' end
 if not enforcing() then text=text..' Protection is currently advisory or paused.' end
 api.say(text)
end
function A.setOverride(e,value)
 if not liveLocation(e) then api.say('A verified live item copy is required. Open bank or collect mail first.');return false end
 if value~='locked' and value~='unlocked' and value~='automatic' then return false end
 db().lockOverrides[e.guid]=value~='automatic' and value or nil
 if value=='locked' then db().vendorApproved[e.guid]=nil end
 A.refreshProtection();reportOverride(e,value);return true
end
function A.toggleLock(e)
 if not e then return end;A.setOverride(e,A.lockPolicy(e) and 'unlocked' or 'locked')
end
-- Left-click shortcut that toggles protection. The default avoids Polestar, which uses Alt and Ctrl+Alt on bag items.
-- Shift or Ctrl alone is not offered: the client links, splits or previews items with those.
local shortcuts={
 {id='alt+shift',name='Alt+Shift',alt=true,shift=true,note='default'},
 {id='alt',name='Alt',alt=true,note='also opens a Polestar guide'},
 {id='ctrl+alt',name='Ctrl+Alt',alt=true,ctrl=true,note='also marks junk in Polestar'},
 {id='ctrl+shift',name='Ctrl+Shift',ctrl=true,shift=true,note='may also open the dressing room'},
 {id='ctrl+alt+shift',name='Ctrl+Alt+Shift',alt=true,ctrl=true,shift=true,note='may also open the dressing room'},
}
A.shortcuts=shortcuts
-- An unknown saved value falls back to the default without being overwritten.
function A.shortcut()
 local d=db();for _,s in ipairs(shortcuts) do if d and d.shortcut==s.id then return s end end;return shortcuts[1]
end
function A.setShortcut(value)
 local d=db();if not d then return false end
 value=tostring(value or ''):lower()
 if value=='on' or value=='off' then d.altClick=value=='on'
 else
  local want,n={},0
  for word in value:gmatch('%a+') do if word=='control' then word='ctrl' end;if not want[word] then want[word]=true;n=n+1 end end
  local found
  for _,s in ipairs(shortcuts) do
   local size=(s.alt and 1 or 0)+(s.ctrl and 1 or 0)+(s.shift and 1 or 0)
   if n==size and not not want.alt==not not s.alt and not not want.ctrl==not not s.ctrl and not not want.shift==not not s.shift then found=s end
  end
  if not found then return false end
  d.shortcut=found.id;d.altClick=true
 end
 if A.updateShortcut then A.updateShortcut() end
 return true
end
local function down(fn) return not not (fn and fn()) end
-- This observes the client's own modified-click handler,
-- so no frame sits over an item button and ordinary clicks and drags never reach FGK.
if hooksecurefunc and HandleModifiedItemClick then
 hooksecurefunc('HandleModifiedItemClick',function(link,loc)
  local d=db();if not d or d.altClick==false or not enforcing() or type(loc)~='table' then return end
  local s=A.shortcut()
  if down(IsAltKeyDown)~=not not s.alt or down(IsShiftKeyDown)~=not not s.shift or down(IsControlKeyDown)~=not not s.ctrl then return end
  -- Shift-click links an item into an open chat box.
  if s.shift and ChatFrameUtil and safe(ChatFrameUtil.GetActiveWindow) then return end
  if InCombatLockdown and InCombatLockdown() or AuctionHouseFrame and AuctionHouseFrame:IsShown() then return end
  local mouse=GetMouseButtonClicked and GetMouseButtonClicked();if mouse and mouse~='' and mouse~='LeftButton' then return end
  local guid=C_Item and safe(C_Item.GetItemGUID,loc);if not guid then return end
  for _,e in ipairs(api.live()) do if e.guid==guid and e.link==link then A.toggleLock(e);return end end
 end)
end
-- Cancel only the client's destroy confirmation, and only for a verified protected copy.
-- Emptying the cursor makes the dialog close itself; driving the shared dialog from addon
-- code could taint it. Gamepad deletion does not use the cursor, so FGK can only warn.
local function gamepad() return InputUtil and InputUtil.IsGamepadUIEnabled and safe(InputUtil.IsGamepadUIEnabled)==true end
if hooksecurefunc and StaticPopup_Show then
 hooksecurefunc('StaticPopup_Show',function(which,_,_,data)
  if which~='DELETE_ITEM' and which~='DELETE_GOOD_ITEM' and which~='DELETE_GOOD_ITEM_GAMEPAD' then return end
  if not enforcing() or InCombatLockdown and InCombatLockdown() then return end
  local loc=C_Cursor and safe(C_Cursor.GetCursorItem);local held=loc and C_Item and safe(C_Item.GetItemGUID,loc)
  local guid=type(data)=='table' and data.itemGUID or held
  if not guid then return end
  for _,e in ipairs(api.live()) do if e.guid==guid and A.lockPolicy(e) then
   if held==guid and ClearCursor and not gamepad() then
    pcall(ClearCursor);api.say('Destroy cancelled: '..e.name..' is protected. Unprotect it in /fgk protection first.')
   else api.say('Warning: '..e.name..' is protected. Cancel this dialog to keep it.') end
   return
  end end
 end)
end
-- Simple item manager and category list, using native UI controls.
local panel,body,selected,categoryRows
local function btn(parent,label,x,y,w,fn) local b=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate');b:SetSize(w,23);b:SetPoint('TOPLEFT',x,y);b:SetText(label);b:SetScript('OnClick',fn);return b end
local function label(parent,x,y,w,text) local l=parent:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');l:SetPoint('TOPLEFT',x,y);l:SetWidth(w);l:SetJustifyH('LEFT');l:SetWordWrap(true);l:SetText(text);return l end
local function makePanel()
 panel=CreateFrame('Frame','FGKSetManager',UIParent,'BackdropTemplate');panel:SetSize(510,570);panel:SetPoint('CENTER');panel:SetFrameStrata('FULLSCREEN_DIALOG');panel:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=14});panel:SetBackdropColor(.045,.055,.075,.98);panel:EnableMouse(true);panel:SetMovable(true);panel:RegisterForDrag('LeftButton');panel:SetScript('OnDragStart',panel.StartMoving);panel:SetScript('OnDragStop',panel.StopMovingOrSizing);panel:SetClampedToScreen(true)
 local close=CreateFrame('Button',nil,panel,'UIPanelCloseButton');close:SetPoint('TOPRIGHT',-3,-3)
 panel.head=label(panel,14,-12,455,'FGK Gear Sets');panel.summary=label(panel,14,-34,470,'');panel.summary:SetHeight(94)
 btn(panel,'Protect',14,-133,90,function()if selected then A.setOverride(selected,'locked');A.openItem(selected) end end)
 btn(panel,'Unprotect',109,-133,90,function()if selected then A.setOverride(selected,'unlocked');A.openItem(selected) end end)
 btn(panel,'Automatic',204,-133,100,function()if selected then A.setOverride(selected,'automatic');A.openItem(selected) end end)
 btn(panel,'All sets',309,-133,90,function()A.openSets()end)
 for i,decision in ipairs({'Keep','Sell','Disenchant','Ignore','Review'}) do local value=decision;btn(panel,value,14+(i-1)*95,-163,90,function()if selected then A.setReview(selected,value) end end) end
 local scroll=CreateFrame('ScrollFrame',nil,panel,'UIPanelScrollFrameTemplate');scroll:SetPoint('TOPLEFT',12,-192);scroll:SetPoint('BOTTOMRIGHT',-32,72);body=CreateFrame('Frame',nil,scroll);body:SetSize(460,1);scroll:SetScrollChild(body);categoryRows={}
 panel.input=CreateFrame('EditBox',nil,panel,'InputBoxTemplate');panel.input:SetSize(270,24);panel.input:SetPoint('BOTTOMLEFT',17,38);panel.input:SetAutoFocus(false)
 btn(panel,'Create category',300,-508,170,function()local n=panel.input:GetText():gsub('^%s+',''):gsub('%s+$','');if A.sets.create(n) then panel.input:SetText('');if selected then A.openItem(selected) else A.openSets() end else api.say('Invalid or duplicate category.') end end)
 label(panel,14,-537,470,'Rename/delete via /fgk setrename OLD = NEW, /fgk setdelete NAME.');table.insert(UISpecialFrames,'FGKSetManager')
end
local function current(e) if e and e.guid then for _,x in ipairs(api.live()) do if x.guid==e.guid then return x end end end;return e end
local function render(e)
 if not panel then makePanel() end;selected=current(e);e=selected
 panel.head:SetText(e and ('FGK | '..e.name) or 'FGK | Gear categories')
 local rec,assigned={},{};local live=e and liveLocation(e)
 if e then
  for _,n in ipairs(A.sets.recommend(e)) do rec[n]=true end;for _,n in ipairs(A.sets.assigned(e)) do assigned[n]=true end
  local state,reason=api.recommendation(e);local locked,mode=A.lockPolicy(e)
  panel.summary:SetText(state..' | '..reason..'\nLocked: '..A.nativeStatus(e)..' | Policy: '..(locked and 'Protect' or 'Do not protect')..'\nStatus: '..A.reviewStatus(e)..'\nSaved sets: '..table.concat(A.sets.saved(e),', ')..(live and '' or '\nRead only: open bank or collect mail / rescan.'))
 else panel.summary:SetText('Default class categories are created automatically. No items are auto-assigned. Click an inventory row to manage its individual copy.\nNative saved sets: '..table.concat(A.sets.nativeNames(),', ')) end
 local cats=A.sets.categories();for i,n in ipairs(cats) do
  local row=categoryRows[i];if not row then row=CreateFrame('CheckButton',nil,body,'UICheckButtonTemplate');row:SetSize(25,25);row.title=label(row,30,-6,420,'');categoryRows[i]=row end
  row:ClearAllPoints();row:SetPoint('TOPLEFT',body,'TOPLEFT',3,-(i-1)*27);local count=0;for _,t in pairs(db().gearAssignments) do if t[n] then count=count+1 end end;row.title:SetText(n..(e and (rec[n] and '  |cff7dd69b(recommended)|r' or '') or '  ('..count..' assigned; click to view)'));row:SetChecked(assigned[n] or false);row:SetEnabled(not e or not not live);local category=n
  row:SetScript('OnClick',function(self)if not selected then panel:Hide();if A.openCategory then A.openCategory(category) end;return end;local x=current(selected);if liveLocation(x) and A.sets.setAssignment(x,category,self:GetChecked()) then A.refreshProtection();render(x) end end);row:Show()
 end
 for i=#cats+1,#categoryRows do categoryRows[i]:Hide() end;body:SetHeight(math.max(1,#cats*27));panel:Show()
end
function A.openItem(e)render(e)end
function A.openSets()render(nil)end
function A.managementCommand(cmd,rest)
 local d=db();if cmd=='sets' then A.openSets()
 elseif cmd=='admin' then if A.openAdmin then A.openAdmin() end
 elseif cmd=='minimap' then if rest=='on' or rest=='off' then d.showMinimap=rest=='on';if A.updateMinimap then A.updateMinimap() end else api.say('Use /fgk minimap on or off') end
 elseif cmd=='lockmode' then
  if rest=='advisory' then rest='preview' elseif rest=='automatic' or rest=='context' then rest='strict' end
  if rest~='preview' and rest~='strict' then
   api.say('Use advisory (recommendations only) or automatic (also blocks destroying, vendoring and disenchanting protected items). Neither mode locks items.')
  else
   d.lockMode=rest
   if rest~='preview' then d.guardEnabled=true end
   A.refreshProtection()
   api.say('Protection mode: '..modeLabel(rest)..'. FGK does not lock items in any mode.')
  end
 elseif cmd=='lockstatus' then
  -- Read-only diagnostic: a nonzero count while no item is held points to another source.
  local n=0
  for b=0,4 do for i=1,safe(C_Container.GetContainerNumSlots,b) or 0 do local x=safe(C_Container.GetContainerItemInfo,b,i);if x and x.isLocked==true then n=n+1 end end end
  local widget=A.baganatorLockStatus and A.baganatorLockStatus()
  local mode=d.guardEnabled==false and d.lockMode~='preview' and 'Protection paused' or 'Mode '..modeLabel(d.lockMode)
  api.say(mode..'; FGK does not lock items. Items the client reports as locked: '..n..' in bags.'..(A.guardStatus and ' '..A.guardStatus() or '')..(widget and ' '..widget or ''))
 elseif cmd=='locksize' then local n=tonumber(rest);if n then d.lockSize=math.max(8,math.min(20,n));A.refreshProtection() end
 elseif cmd=='markers' then d.showMarkers=rest=='on';A.refreshProtection()
 elseif cmd=='shortcut' or cmd=='altclick' then
  if rest and rest~='' and not A.setShortcut(rest) then
   api.say('Use /fgk shortcut on, off, alt+shift, alt, ctrl+alt, ctrl+shift or ctrl+alt+shift. Always with a left-click.');return true
  end
  api.say(A.shortcut().name..'+left-click protection shortcut is '..(d.altClick==false and 'off.' or 'on.')..(d.altClick~=false and not enforcing() and ' It does nothing while protection is advisory or paused.' or ''))
 elseif cmd=='setcreate' then api.say(A.sets.create(rest) and 'Category created.' or 'Invalid or duplicate category.');if panel and panel:IsShown() then render(selected) end
 elseif cmd=='setrename' then local a,b=rest:match('^(.-)%s*=%s*(.+)$');api.say(a and A.sets.rename(a,b) and 'Category renamed.' or 'Use setrename OLD = NEW.');A.refreshProtection();if panel and panel:IsShown() then render(selected) end
 elseif cmd=='setdelete' then api.say(A.sets.delete(rest) and 'Category removed; other protection reasons remain.' or 'Category not found.');A.refreshProtection();if panel and panel:IsShown() then render(selected) end
 elseif cmd=='loadout' then local _,msg=A.sets.saveNative(rest);api.say(msg)
 else return false end;return true
end
A.lockTest={liveLocation=liveLocation}
