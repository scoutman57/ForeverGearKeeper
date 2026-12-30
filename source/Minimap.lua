local _, A = ...
local api=A.inventoryAPI
local button,admin,check,keys
local function position()
 local d=api.db();if not d or not button then return end
 local angle=d.minimapAngle or 45;local rad=math.rad(angle)
 button:ClearAllPoints();button:SetPoint('CENTER',Minimap,'CENTER',math.cos(rad)*(Minimap:GetWidth()/2+5),math.sin(rad)*(Minimap:GetHeight()/2+5))
end
function A.updateMinimap()
 local d=api.db();if not d then return end
 if button then position();button:SetShown(d.showMinimap~=false) end
 if check then check:SetChecked(d.showMinimap~=false) end
end
function A.updateShortcut()
 local d=api.db();if not d or not keys then return end
 local current=d.altClick==false and 'off' or A.shortcut().id
 for id,box in pairs(keys) do box:SetChecked(id==current) end
end
function A.openAdmin()
 if not api.db() then return end
 if not admin then
  admin=CreateFrame('Frame','FGKAdminPanel',UIParent,'BackdropTemplate');admin:SetSize(370,322);admin:SetPoint('CENTER');admin:SetFrameStrata('DIALOG');admin:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=14});admin:SetBackdropColor(.045,.055,.075,.98);admin:EnableMouse(true)
  local close=CreateFrame('Button',nil,admin,'UIPanelCloseButton');close:SetPoint('TOPRIGHT',-3,-3)
  local title=admin:CreateFontString(nil,'OVERLAY','GameFontNormalLarge');title:SetPoint('TOPLEFT',15,-15);title:SetText('FGK Admin')
  check=CreateFrame('CheckButton',nil,admin,'UICheckButtonTemplate');check:SetPoint('TOPLEFT',15,-48);check:SetSize(26,26)
  local label=admin:CreateFontString(nil,'OVERLAY','GameFontHighlight');label:SetPoint('LEFT',check,'RIGHT',4,0);label:SetText('Show minimap button')
  check:SetScript('OnClick',function(self)api.db().showMinimap=not not self:GetChecked();A.updateMinimap()end)
  local head=admin:CreateFontString(nil,'OVERLAY','GameFontNormal');head:SetPoint('TOPLEFT',15,-84);head:SetText('Protect or unprotect an item: left-click with')
  keys={}
  local function choice(index,id,text)
   local box=CreateFrame('CheckButton',nil,admin,'UICheckButtonTemplate');box:SetPoint('TOPLEFT',15,-100-(index-1)*26);box:SetSize(24,24)
   local caption=admin:CreateFontString(nil,'OVERLAY','GameFontHighlight');caption:SetPoint('LEFT',box,'RIGHT',4,0);caption:SetText(text)
   box:SetScript('OnClick',function()A.setShortcut(id);A.updateShortcut()end);keys[id]=box
  end
  for i,s in ipairs(A.shortcuts) do choice(i,s.id,s.name..' ('..s.note..')') end
  choice(#A.shortcuts+1,'off','Off')
  local help=admin:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');help:SetPoint('TOPLEFT',15,-270);help:SetWidth(340);help:SetJustifyH('LEFT');help:SetText('Minimap button: Left-click: FGK | Right-click: Admin | Drag: reposition\nRestore hidden button with /fgk minimap on.')
  table.insert(UISpecialFrames,'FGKAdminPanel')
 end
 A.updateMinimap();A.updateShortcut();admin:Show()
end
local function create()
 if button or not Minimap then return end
 button=CreateFrame('Button','FGKMinimapButton',Minimap);button:SetSize(32,32);button:SetFrameStrata('MEDIUM');button:SetFrameLevel(Minimap:GetFrameLevel()+8)
 local bg=button:CreateTexture(nil,'BACKGROUND');bg:SetTexture('Interface\\Minimap\\UI-Minimap-Background');bg:SetAllPoints()
 local icon=button:CreateTexture(nil,'ARTWORK');icon:SetTexture('Interface\\AddOns\\ForeverGearKeeper\\Media\\Lock.tga');icon:SetSize(19,19);icon:SetPoint('CENTER')
 local border=button:CreateTexture(nil,'OVERLAY');border:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder');border:SetSize(54,54);border:SetPoint('TOPLEFT')
 button:RegisterForClicks('LeftButtonUp','RightButtonUp');button:RegisterForDrag('LeftButton')
 button:SetScript('OnClick',function(_,key)if key=='RightButton' then A.openAdmin() else SlashCmdList.FOREVERGEARKEEPER('') end end)
 button:SetScript('OnDragStart',function(self) self:SetScript('OnUpdate',function()
  local x,y=GetCursorPosition();local scale=Minimap:GetEffectiveScale();local cx,cy=Minimap:GetCenter();if not cx or not cy then return end
  local dx,dy=x/scale-cx,y/scale-cy
  local angle=math.atan2 and math.atan2(dy,dx) or (dx==0 and (dy>=0 and math.pi/2 or -math.pi/2) or math.atan(dy/dx)+(dx<0 and math.pi or 0))
  api.db().minimapAngle=math.deg(angle);position()
 end)end)
 button:SetScript('OnDragStop',function(self)self:SetScript('OnUpdate',nil)end)
 button:SetScript('OnEnter',function(self)
  GameTooltip:SetOwner(self,'ANCHOR_LEFT');GameTooltip:AddLine('Forever Gear Keeper')
  local count=0;for _,e in ipairs(api.live()) do if e.where=='Bag' and api.isEquipment(e) and A.reviewStatus(e)=='Needs Review' then count=count+1 end end
  GameTooltip:AddLine('Bag gear needing review: '..count,1,.82,.2);GameTooltip:AddLine('Left-click: open | Right-click: admin | Drag: move',.8,.8,.8);GameTooltip:Show()
 end)
 button:SetScript('OnLeave',function()GameTooltip:Hide()end)
 A.updateMinimap()
end
local f=CreateFrame('Frame');f:RegisterEvent('PLAYER_LOGIN');f:SetScript('OnEvent',create)
