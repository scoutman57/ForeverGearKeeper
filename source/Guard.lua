local _, A = ...
local api=A.inventoryAPI
-- Stops one accidental click from selling or disenchanting a protected item, without
-- locking it. The client sells on right-click with no confirmation, and a hook runs too
-- late to stop it, so a shield has to take the click. The shield:
--  * exists only while a merchant is open or the Disenchant cursor is active;
--  * covers only the item under the mouse, and is checked again on every frame;
--  * lets left clicks and drags through at a merchant;
--  * belongs to UIParent, never to an item button.
local DISENCHANT=13262
local function safe(fn,...) if type(fn)~='function' then return end;local ok,a,b=pcall(fn,...);if ok then return a,b end end
local function combat() return InCombatLockdown and InCombatLockdown() end
local merchant=false
-- Requiring the visible window means a missed close event cannot leave the shield active.
local function selling() return merchant and MerchantFrame and MerchantFrame:IsShown() end
local function disenchanting()
 if not SpellCanTargetItem or not safe(SpellCanTargetItem) then return false end
 return C_Spell~=nil and safe(C_Spell.GetTargetSpellID)==DISENCHANT
end
local function context()
 if not api.db() or not A.enforcing() or combat() then return end
 if CursorHasItem and CursorHasItem() then return end
 return disenchanting() and 'disenchant' or selling() and 'sell' or nil
end
local shields,target,blocked={},nil,nil
local function tell(text)
 api.say(text);if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(text,1,.3,.3) end
end
-- Only the sale shield passes the left button through. Without that ability it is not
-- created at all: an unprotected sale is better than a bag that cannot be used.
local function makeShield(kind)
 if shields[kind]~=nil or combat() then return shields[kind] end
 local s=CreateFrame('Frame',nil,UIParent);s:Hide()
 local ok=pcall(function()
  s:EnableMouse(true)
  -- Hover stays with the item button, so its tooltip and highlight still work.
  s:SetMouseMotionEnabled(false)
  if kind=='sell' then s:SetPassThroughButtons('LeftButton','MiddleButton','Button4','Button5') end
 end)
 if not ok then pcall(s.EnableMouse,s,false);shields[kind]=false;return false end
 s:SetScript('OnMouseUp',function()
  if not blocked then return end
  if kind=='sell' then tell('Sale blocked: '..blocked.name..' is protected. Unprotect it in /fgk protection to sell it.')
  else tell('Disenchant blocked: '..blocked.name..' is protected. Press Escape to cancel the spell.') end
 end)
 shields[kind]=s;return s
end
local function hide() for _,s in pairs(shields) do if s then s:Hide() end end;target,blocked=nil,nil end
local function isButton(b)
 if not b or b.IsForbidden and b:IsForbidden() then return false end
 -- Bag bar buttons also report a bag and an ID, but they are bags, not items.
 if (b.GetName and safe(b.GetName,b) or ''):find('^CharacterBag%d') then return false end
 return safe(b.IsObjectType,b,'Button')==true
end
local function hovered()
 local foci=safe(GetMouseFoci);local b=type(foci)=='table' and foci[1]
 -- Some client builds may report the shield itself; keep its button while the mouse stays on it.
 for _,s in pairs(shields) do if s and b==s then b=target end end
 if isButton(b) and b:IsVisible() then return b end
end
local function entryFor(b)
 return A.protectionTest.getEntry(b) or A.baganatorEntry and A.baganatorEntry(b)
end
-- Classification compares gear, so keep a verdict briefly instead of repeating it each frame.
local verdict={}
local function protected(e)
 local now=GetTime and GetTime() or 0
 if verdict.guid~=e.guid or verdict.link~=e.link or now-verdict.at>.25 or now<verdict.at then
  verdict={guid=e.guid,link=e.link,at=now,locked=A.lockPolicy(e)}
 end
 return verdict.locked
end
local function update()
 local kind=context();if not kind then hide();return false end
 local b=hovered();local e=b and entryFor(b)
 if not e or not e.guid or kind=='sell' and e.where~='Bag' or not protected(e) then hide();return true end
 local s=makeShield(kind);if not s then hide();return true end
 for other,frame in pairs(shields) do if frame and other~=kind then frame:Hide() end end
 if target~=b or not s:IsShown() then
  s:ClearAllPoints();s:SetAllPoints(b);s:SetFrameStrata(b:GetFrameStrata());s:SetFrameLevel(math.min(b:GetFrameLevel()+20,9999))
 end
 target,blocked=b,e;s:Show();return true
end
-- A sale the shield cannot see (dragging onto the merchant, another addon) is offered back.
-- Nothing is bought until the player clicks the button.
local carried,offers,offer={},{},nil
local function snapshot()
 local now={}
 for _,e in ipairs(api.live()) do if e.guid and (e.where=='Bag' or e.where=='Equipped') then now[e.guid]={name=e.name,link=e.link,locked=A.lockPolicy(e)} end end
 return now
end
-- Newest first. The client may rewrite a sold item's link, so fall back to its item ID.
local function buybackIndex(link)
 local id=link and link:match('item:(%d+)');local same
 for i=safe(GetNumBuybackItems) or 0,1,-1 do
  local sold=safe(GetBuybackItemLink,i)
  if sold and sold==link then return i end
  if sold and id and not same and sold:match('item:(%d+)')==id then same=i end
 end
 return same
end
local showOffer
local function makeOffer()
 offer=CreateFrame('Frame','FGKBuybackOffer',UIParent,'BackdropTemplate');offer:Hide();offer:SetSize(380,84);offer:SetPoint('TOP',0,-120);offer:SetFrameStrata('DIALOG');offer:EnableMouse(true)
 offer:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=14});offer:SetBackdropColor(.045,.055,.075,.98)
 offer.text=offer:CreateFontString(nil,'OVERLAY','GameFontHighlight');offer.text:SetPoint('TOP',0,-14);offer.text:SetWidth(350)
 local function button(label,x,fn) local b=CreateFrame('Button',nil,offer,'UIPanelButtonTemplate');b:SetSize(110,24);b:SetPoint('BOTTOM',x,12);b:SetText(label);b:SetScript('OnClick',fn);return b end
 offer.buy=button('Buy back',-60,function()
  local o=table.remove(offers);local i=o and buybackIndex(o.link)
  if i and selling() then BuybackItem(i) elseif o then api.say(o.name..' is no longer in the buyback list.') end
  showOffer()
 end)
 offer.dismiss=button('Dismiss',60,function() table.remove(offers);showOffer() end)
end
showOffer=function()
 local o=offers[#offers];if not o then if offer then offer:Hide() end;return end
 if not offer then makeOffer() end
 offer.text:SetText('Protected item sold: '..(o.link or o.name));offer:Show()
end
local function checkSales()
 if not selling() then return end
 local now=snapshot()
 if A.enforcing() then
  for guid,old in pairs(carried) do if old.locked and not now[guid] then
   if buybackIndex(old.link) then offers[#offers+1]=old;tell('Protected item sold: '..old.name..'. Buy it back before you log out.')
   else now[guid]=old end -- the buyback list can update after the bags do
  end end
 end
 carried=now;showOffer()
end
-- Called after each inventory scan, when the live list is current.
A.afterScan=checkSales
local watcher=CreateFrame('Frame');watcher:Hide()
watcher:SetScript('OnUpdate',function(self) if not update() and not selling() then self:Hide() end end)
local f=CreateFrame('Frame')
for _,event in ipairs({'MERCHANT_SHOW','MERCHANT_CLOSED','MERCHANT_UPDATE','CURRENT_SPELL_CAST_CHANGED','PLAYER_REGEN_DISABLED'}) do pcall(f.RegisterEvent,f,event) end
f:SetScript('OnEvent',function(_,event)
 if not api.db() then return end
 if event=='MERCHANT_SHOW' then merchant=true;offers={};carried=snapshot();watcher:Show()
 elseif event=='MERCHANT_CLOSED' then merchant=false;offers={};carried={};hide();showOffer()
 elseif event=='MERCHANT_UPDATE' then checkSales()
 elseif event=='PLAYER_REGEN_DISABLED' then hide()
 elseif disenchanting() then watcher:Show() end
end)
function A.guardStatus()
 if not A.enforcing() then return 'Sale and disenchant blocking is off.' end
 local sell,spell=makeShield('sell'),makeShield('disenchant')
 local able=GetMouseFoci~=nil
 return 'Sale blocking: '..(able and sell and 'ready' or 'unavailable')..'; disenchant blocking: '..(able and spell and SpellCanTargetItem and C_Spell and C_Spell.GetTargetSpellID and 'ready' or 'unavailable')..'.'
end
A.guardTest={update=update,shields=shields,offers=function() return offers end}
