local _, A = ...
local api=A.inventoryAPI
local installedSet,installedWidget,installedMarkers=false,false,false
local buttonResolvers=setmetatable({},{__mode='k'})
local function fromLocation(loc,guid,link)
 if not api.db() or type(loc)~='table' then return end
 -- Baganator passes a plain {bagID,slotIndex} table rather than an ItemLocation object.
 local bag,slot=loc.bagID,loc.slotIndex
 if type(loc.GetBagAndSlot)=='function' then bag,slot=loc:GetBagAndSlot() end
 if type(bag)~='number' or type(slot)~='number' then return end
 local E=Enum and Enum.BagIndex or {};local where
 if bag>=0 and bag<=4 then where='Bag' elseif api.bankOpen() and bag>=(E.CharacterBankTab_1 or 6) and bag<=(E.CharacterBankTab_9 or 14) then where='Bank' else return end
 local x=C_Container.GetContainerItemInfo(bag,slot);if not x or not x.hyperlink or (link and x.hyperlink~=link) then return end
 local e=api.entry(x.hyperlink,x.stackCount,where,bag..':'..slot)
 if not e or not e.guid or (guid and e.guid~=guid) then return end
 return e
end
local function vendorSet(loc,guid,link)
 local e=guid and fromLocation(loc,guid,link)
 if e and api.classification(e)=='VENDOR' and not A.lockPolicy(e) and A.lockStatus(e)==false then
  return {{name='To Vendor',iconTexture=133784}}
 end
end
local widgetParents=setmetatable({},{__mode='k'})
local function iconInit(button)
 local t=button:CreateTexture(nil,'OVERLAY');t:SetTexture('Interface\\AddOns\\ForeverGearKeeper\\Media\\Lock.tga');t:SetSize(12,12);widgetParents[t]=button;return t
end
local function iconUpdate(t,details)
 if not api.db() then return false end
 local parent=widgetParents[t];if parent then buttonResolvers[parent]=nil end
 if not details or not details.itemLink then return false end
 local loc,guid,link=details.itemLocation,details.itemGUID or details.guid,details.itemLink
 local e=fromLocation(loc,guid,link)
 -- Aggregate and cached widgets never receive an exact-copy lock.
 if not e or (details.itemCount and details.itemCount>e.qty) then return false end
 guid=e.guid
 if parent then
  buttonResolvers[parent]=function()return fromLocation(loc,guid,link)end
 end
 t:SetSize(api.db().lockSize or 12,api.db().lockSize or 12)
 local kind=A.lockIcon(e);A.colorLock(t,kind)
 return kind~=nil
end
function A.baganatorEntry(button) local f=buttonResolvers[button];if f then return f() end end
local function markerInit(button)local t=button:CreateFontString(nil,'OVERLAY','NumberFontNormal');t.sizeFont=true;return t end
local function markerUpdate(t,d)
 if not api.db() or api.db().showMarkers~=true or not d or not d.itemLink then return false end
 local e=fromLocation(d.itemLocation,d.itemGUID or d.guid,d.itemLink);if not e then return false end
 local st=api.classification(e);if st=='OTHER' then return false end
 t:SetText(st=='KEEP' and 'K' or st=='VENDOR' and 'V' or st=='UNUSABLE' and 'X' or st=='SELL?' and 'S?' or '?');t:SetTextColor(st=='KEEP' and .25 or 1,st=='KEEP' and 1 or .75,.4);return true
end
local function getAPI()
 local b=type(Baganator)=='table' and Baganator.API
 if type(b)=='table' then return b end
end
local function register()
 local b=getAPI();if not b then return end
 if not installedSet and type(b.RegisterItemSetSource)=='function' then
  installedSet=pcall(b.RegisterItemSetSource,'Forever Gear Keeper','fgk_vendor',vendorSet,function()return {'To Vendor'}end)
 end
 if not installedWidget and type(b.RegisterCornerWidget)=='function' then
  installedWidget=pcall(b.RegisterCornerWidget,'FGK Small Lock','fgk_small_lock',iconUpdate,iconInit,{corner='bottom_left',priority=1})
 end
 if not installedMarkers and type(b.RegisterCornerWidget)=='function' then installedMarkers=pcall(b.RegisterCornerWidget,'FGK Classification','fgk_protection',markerUpdate,markerInit,{corner='top_left',priority=1}) end
end
-- Baganator draws new and moved items itself. A widget refresh re-lays its buttons, so
-- automatic scans request one only when something FGK contributes has changed.
local drawn
local function signature()
 local d=api.db();local parts={tostring(d.showMarkers),tostring(d.lockSize)}
 for _,e in ipairs(api.live()) do if e.guid and (e.where=='Bag' or e.where=='Bank') then
  parts[#parts+1]=table.concat({e.guid,tostring(A.lockStatus(e)),tostring(A.lockIcon(e)),tostring(d.lockOverrides[e.guid]),tostring(d.vendorApproved[e.guid]),d.showMarkers and api.classification(e) or ''},':')
 end end
 table.sort(parts);return table.concat(parts,'\n')
end
function A.refreshBaganator(automatic)
 register()
 if not getAPI() or not api.db() then return end
 local now=signature();if automatic and now==drawn then return end;drawn=now
 local b=getAPI()
 if not b or type(b.RequestItemButtonsRefresh)~='function' or not (installedSet or installedWidget) then return end
 local constants=Baganator.Constants
 local reasons=type(constants)=='table' and constants.RefreshReason
 local itemWidgets=type(reasons)=='table' and reasons.ItemWidgets
 if itemWidgets~=nil and itemWidgets~=false then
  pcall(b.RequestItemButtonsRefresh,{itemWidgets})
 else
  pcall(b.RequestItemButtonsRefresh)
 end
end
function A.baganatorLockStatus()
 if type(Baganator)~='table' then return end
 local b=getAPI()
 if not b or type(b.RegisterCornerWidget)~='function' then return 'Baganator lock widget API unavailable.' end
 if not installedWidget then return 'FGK Small Lock could not register with Baganator.' end
 if type(b.IsCornerWidgetActive)=='function' then
  local ok,active=pcall(b.IsCornerWidgetActive,'fgk_small_lock')
  if ok and active==true then return 'FGK Small Lock is active in Baganator.' end
  if ok and active==false then return 'FGK Small Lock is not active in Baganator. Check the bottom-left icon corner in Baganator settings.' end
 end
 return 'FGK Small Lock registered with Baganator. Visibility is unverified.'
end
local frame=CreateFrame('Frame');frame:RegisterEvent('ADDON_LOADED');frame:RegisterEvent('PLAYER_LOGIN');frame:SetScript('OnEvent',function(_,event,name)if event=='PLAYER_LOGIN' or name=='Baganator' or name=='ForeverGearKeeper' then register() end end)
A.baganatorTest={vendorSet=vendorSet,iconUpdate=iconUpdate,register=register}
