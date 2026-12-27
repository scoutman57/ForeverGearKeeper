local _, A = ...
local api=A.inventoryAPI
local owned={};local merchant,auction=false,false;local busy=false
local function safe(fn,...) if type(fn)~='function' then return end;local ok,a,b=pcall(fn,...);if ok then return a,b end end
local function db() return api.db() end
-- Keep the legacy saved value; Advisory is the user-facing name.
local function modeLabel(mode)
 if mode=='preview' then return 'Advisory' end
 if mode=='strict' then return 'Automatic' end
 return mode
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
 if override=='unlocked' then return false,'Manual unlock' end
 if override=='locked' then return true,'Manual lock' end
 if api.ineligible(e) then return false,'Automatic' end
 local state=api.classification(e)
 -- Only protect actual equipment, explicitly manual items, tools/quest/unique items; no auto lock ordinary supplies.
 local eligible=api.isEquipment(e) or e.classID==12 or api.utility(e) or d.keep[api.key(e.name)] or api.key(e.name)=='fiery blaze enchantment' or api.key(e.name)=='attuned dampener'
 return not not (eligible and (state=='KEEP' or (state=='REVIEW' and d.reviewLock))), 'Automatic'
end
-- Native lock ownership is not exposed by the client. Never infer it from loaded addons.
function A.lockStatus(e)
 local loc=liveLocation(e);if not loc then return nil end
 local locked=safe(C_Item.IsLocked,loc)
 if locked==true then return true,owned[e.guid] and 'FGK' or 'Unknown' end
 -- A later lock is unattributed once this copy is observed unlocked.
 if locked==false then owned[e.guid]=nil;return false end
end
function A.nativeStatus(e)
 local locked,source=A.lockStatus(e)
 if locked==true then return 'Yes ('..source..')' end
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
local function release(g,loc)
 if not owned[g] then return end
 if not C_Item or type(C_Item.UnlockItem)~='function' or type(C_Item.IsLocked)~='function' then return end
 loc=loc or safe(C_Item.GetItemLocation,g)
 if loc and safe(C_Item.GetItemGUID,loc)==g and safe(C_Item.IsLocked,loc)==true then
  -- Never unlock a lock we did not acquire. Native API exposes no independent owners.
  safe(C_Item.UnlockItem,loc)
 end
 owned[g]=nil
end
function A.releaseLocks()
 if InCombatLockdown and InCombatLockdown() then return end
 local locations={};for _,e in ipairs(api.live()) do if owned[e.guid] then locations[e.guid]=liveLocation(e) end end
 for g in pairs(owned) do release(g,locations[g]) end
end
local function targetingDE()
 if not SpellIsTargeting or not SpellIsTargeting() then return false end
 local kind,id,book,spellID;if GetCursorInfo then kind,id,book,spellID=GetCursorInfo() end;if kind=='spell' and (id==13262 or spellID==13262) then return true end
 -- Some clients expose the current targeted spell through this API.
 if C_Spell and C_Spell.IsCurrentSpell and safe(C_Spell.IsCurrentSpell,13262) then return true end
 return false
end
local function ahVisible() return auction or (AuctionHouseFrame and AuctionHouseFrame:IsShown()) end
A.auctionVisible=ahVisible
function A.syncLocks()
 if busy or not db() then return end;busy=true
 local d=db();local mode=d.lockMode;local enabled=d.guardEnabled~=false and mode~='preview'
 if not C_Item or not C_Item.LockItem or not C_Item.UnlockItem or not C_Item.IsLocked then enabled=false end
 -- Defer changes in combat to avoid interference with the secure inventory UI.
 if InCombatLockdown and InCombatLockdown() then busy=false;return end
 local active=enabled and (mode=='strict' or merchant or ahVisible() or targetingDE())
 local desired,locations={},{}
 for _,e in ipairs(api.live()) do
  if e.guid and (e.where=='Bag' or (mode=='strict' and e.where=='Bank' and api.bankOpen())) then
   local loc=liveLocation(e)
   if loc then locations[e.guid]=loc;if active and A.lockPolicy(e) then desired[e.guid]=true end end
  end
 end
 for g in pairs(owned) do if not desired[g] then release(g,locations[g]) end end
 if active then for g in pairs(desired) do
  local loc=locations[g];if safe(C_Item.IsLocked,loc)==false then
   owned[g]=nil
   local ok=pcall(C_Item.LockItem,loc);if ok and safe(C_Item.IsLocked,loc)==true then owned[g]=true end
  end
 end end
 busy=false
end
function A.refreshProtection()
 A.syncLocks();if A.updateMarkers then A.updateMarkers() end;if A.refreshBaganator then A.refreshBaganator() end;if A.refreshMain then A.refreshMain() end
end
local function reportOverride(e,value)
 local item=e.link or e.name
 if value=='automatic' then
  api.say('Automatic protection restored for '..item..'. Locked: '..A.nativeStatus(e)..'.')
  return
 end
 local locked,source=A.lockStatus(e)
 if value=='locked' and locked==true then
  if source=='FGK' then api.say('Locked '..item..'.')
  else api.say(item..' is already locked. Lock source unknown.') end
 elseif value=='unlocked' and locked==false then
  api.say('Unlocked '..item..'. It will stay exempt from automatic protection.')
 else
  local action=value=='locked' and 'Lock' or 'Unlock'
  local result
  if InCombatLockdown and InCombatLockdown() then result='Native lock changes wait until combat ends.'
  elseif locked==nil then result='Native lock status could not be verified.'
  elseif locked then result='The item is still natively locked.'
  else result='The item is still natively unlocked.' end
  api.say(action..' override saved for '..item..'. '..result)
 end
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
-- Modifier-only overlay; no replacement of Blizzard or third-party OnClick handlers.
-- It is never active in Advisory mode, combat or at the AH, and only for a verified item.
local clickers=setmetatable({},{__mode='k'})
function A.attachLockClick(button,resolve)
 if not button or not button.GetFrameLevel then return end
 local c=clickers[button]
 if not c then
  local f=CreateFrame('Button',nil,button);f:SetAllPoints(button);f:SetFrameLevel(button:GetFrameLevel()+10);f:RegisterForClicks('LeftButtonUp');f:EnableMouse(true)
  c={frame=f};clickers[button]=c
  f:SetScript('OnClick',function() if IsAltKeyDown and IsAltKeyDown() and not ahVisible() and db() and db().lockMode~='preview' and not (InCombatLockdown and InCombatLockdown()) then A.toggleLock(c.resolve()) end end)
  f:SetScript('OnEnter',function(self) local e=c.resolve();if e and GameTooltip then GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetHyperlink(e.link);GameTooltip:Show() end end)
  f:SetScript('OnLeave',function()if GameTooltip then GameTooltip:Hide() end end)
  f:Hide()
 end
 c.resolve=resolve
end
local function refreshClickers()
 local enabled=db() and db().lockMode~='preview' and db().altClick~=false and IsAltKeyDown and IsAltKeyDown() and not ahVisible() and not (InCombatLockdown and InCombatLockdown())
 for button,c in pairs(clickers) do
  local show=enabled and button:IsVisible() and liveLocation(c.resolve())~=nil
  c.frame:SetShown(not not show)
 end
end
local f=CreateFrame('Frame');for _,event in ipairs({'MERCHANT_SHOW','MERCHANT_CLOSED','AUCTION_HOUSE_SHOW','AUCTION_HOUSE_CLOSED','PLAYER_REGEN_ENABLED','PLAYER_REGEN_DISABLED','MODIFIER_STATE_CHANGED','CURSOR_CHANGED','BAG_UPDATE_DELAYED','PLAYER_LOGOUT','BANKFRAME_CLOSED'}) do pcall(f.RegisterEvent,f,event) end
f:SetScript('OnEvent',function(_,event)
 if event=='PLAYER_LOGOUT' then A.releaseLocks();return end
 if event=='MERCHANT_SHOW' then merchant=true elseif event=='MERCHANT_CLOSED' then merchant=false elseif event=='AUCTION_HOUSE_SHOW' then auction=true elseif event=='AUCTION_HOUSE_CLOSED' then auction=false end
 if event~='MODIFIER_STATE_CHANGED' then A.syncLocks() end;refreshClickers()
end)
local elapsed,lastTarget=0,false
f:SetScript('OnUpdate',function(_,dt)
 elapsed=elapsed+dt;if elapsed<.2 then return end;elapsed=0;refreshClickers()
 local de=targetingDE();if de~=lastTarget then lastTarget=de;A.syncLocks() end
end)
-- Best-effort cancel of the normal destroy confirmation only when the cursor GUID is verifiable.
-- Never replace DeleteCursorItem or confirm destruction, and never act on a link-only guess.
if hooksecurefunc and StaticPopup_Show then
 hooksecurefunc('StaticPopup_Show',function(which)
  if which~='DELETE_ITEM' and which~='DELETE_GOOD_ITEM' then return end
  local d=db();if not d or d.guardEnabled==false or d.lockMode=='preview' or (InCombatLockdown and InCombatLockdown()) then return end
  local loc=C_Cursor and safe(C_Cursor.GetCursorItem);local guid=loc and C_Item and safe(C_Item.GetItemGUID,loc)
  if not guid then return end
  for _,e in ipairs(api.live()) do if e.guid==guid and A.lockPolicy(e) then
   if StaticPopup_Hide then pcall(StaticPopup_Hide,which) end;if ClearCursor then pcall(ClearCursor) end
   api.say('Destroy blocked: '..e.name..'. Manually unlock first.');return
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
 btn(panel,'Lock',14,-133,90,function()if selected then A.setOverride(selected,'locked');A.openItem(selected) end end)
 btn(panel,'Unlock',109,-133,90,function()if selected then A.setOverride(selected,'unlocked');A.openItem(selected) end end)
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
  if rest=='advisory' then rest='preview' end
  if rest~='preview' and rest~='context' and rest~='strict' then
   api.say('Use advisory (no native locks), context (merchant/AH/detected disenchant) or strict (carried gear locked until unlocked).')
  else
   d.lockMode=rest
   if rest~='preview' then d.guardEnabled=true end
   A.refreshProtection()
   api.say('Lock mode: '..modeLabel(rest)..'. Use /fgk guard off to pause FGK locking.')
  end
 elseif cmd=='lockstatus' then
  local n=0;for _ in pairs(owned) do n=n+1 end
  local widget=A.baganatorLockStatus and A.baganatorLockStatus()
  local mode=d.guardEnabled==false and d.lockMode~='preview' and 'Protection paused' or 'Mode '..modeLabel(d.lockMode)
  local native=C_Item and C_Item.LockItem and C_Item.UnlockItem and C_Item.IsLocked and 'available' or 'unavailable'
  api.say(mode..'; native API '..native..'; FGK acquired '..n..' locks.'..(widget and ' '..widget or ''))
 elseif cmd=='locksize' then local n=tonumber(rest);if n then d.lockSize=math.max(8,math.min(20,n));A.refreshProtection() end
 elseif cmd=='markers' then d.showMarkers=rest=='on';A.refreshProtection()
 elseif cmd=='altclick' then d.altClick=rest~='off';refreshClickers()
 elseif cmd=='setcreate' then api.say(A.sets.create(rest) and 'Category created.' or 'Invalid or duplicate category.');if panel and panel:IsShown() then render(selected) end
 elseif cmd=='setrename' then local a,b=rest:match('^(.-)%s*=%s*(.+)$');api.say(a and A.sets.rename(a,b) and 'Category renamed.' or 'Use setrename OLD = NEW.');A.refreshProtection();if panel and panel:IsShown() then render(selected) end
 elseif cmd=='setdelete' then api.say(A.sets.delete(rest) and 'Category removed; other lock reasons remain.' or 'Category not found.');A.refreshProtection();if panel and panel:IsShown() then render(selected) end
 elseif cmd=='loadout' then local _,msg=A.sets.saveNative(rest);api.say(msg)
 else return false end;return true
end
A.lockTest={liveLocation=liveLocation,targetingDE=targetingDE,owned=owned}
