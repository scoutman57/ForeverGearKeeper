local _, A = ...
local api=A.inventoryAPI
local merchant=false
local marked=setmetatable({}, {__mode="k"})
local states={UNUSABLE={"X",1,.45,.3},VENDOR={"V",1,.45,.3},KEEP={"K",.25,1,.4},REVIEW={"?",1,.82,.2},["SELL?"]={"S?",1,.45,.3},OTHER={"",1,1,1}}
local function safe(fn,...)
 if type(fn)~="function" then return end
 local ok,a,b=pcall(fn,...);if ok then return a,b end
end
local function location(b)
 local bag,slot
 if b.GetBankTabID and b.GetContainerSlotID then bag=safe(b.GetBankTabID,b);slot=safe(b.GetContainerSlotID,b) end
 if bag==nil and b.GetBagID and b.GetID then bag=safe(b.GetBagID,b);slot=safe(b.GetID,b) end
 if type(bag)~="number" or type(slot)~="number" or slot<1 then return end
 local E=Enum and Enum.BagIndex or {};local first,last=E.CharacterBankTab_1 or 6,E.CharacterBankTab_9 or 14
 if bag>=0 and bag<=4 then return bag,slot,"Bag" end
 if bag>=first and bag<=last then return bag,slot,"Bank" end
end
local equipmentSlots={CharacterHeadSlot=1,CharacterNeckSlot=2,CharacterShoulderSlot=3,CharacterShirtSlot=4,CharacterChestSlot=5,CharacterWaistSlot=6,CharacterLegsSlot=7,CharacterFeetSlot=8,CharacterWristSlot=9,CharacterHandsSlot=10,CharacterFinger0Slot=11,CharacterFinger1Slot=12,CharacterTrinket0Slot=13,CharacterTrinket1Slot=14,CharacterBackSlot=15,CharacterMainHandSlot=16,CharacterSecondaryHandSlot=17,CharacterRangedSlot=18,CharacterTabardSlot=19}
local function getEntry(b)
 local id=b and b.GetName and equipmentSlots[b:GetName() or ""];if id then local link=GetInventoryItemLink("player",id);if link then return api.entry(link,1,"Equipped",id) end;return end
 local bag,slot,where=location(b);if not bag then return end
 local x=safe(C_Container.GetContainerItemInfo,bag,slot)
 if not x or not x.hyperlink then return end
 return api.entry(x.hyperlink,x.stackCount,where,bag..":"..slot)
end
local function clear(b)
 local m=marked[b];if m then m.tag:Hide();m.count:Hide();m.lock:Hide() end
end
-- Regions belong to the item button itself. Never parent a frame to an item button: it can
-- take the mouse and block the client's click and drag handling.
local function create(b)
 local tag=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");tag:SetPoint("TOPLEFT",1,-1);tag:SetShadowOffset(1,-1)
 local count=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");count:SetPoint("TOPRIGHT",-1,-1);count:SetTextColor(.65,.9,1);count:SetShadowOffset(1,-1)
 local lock=b:CreateTexture(nil,"OVERLAY");lock:SetPoint("BOTTOMLEFT",1,1);lock:SetTexture("Interface\\AddOns\\ForeverGearKeeper\\Media\\Lock.tga");lock:SetSize(12,12)
 marked[b]={tag=tag,count=count,lock=lock};return marked[b]
end
-- Classification reads tooltips and compares gear, so polls reuse it until inventory or
-- a protection decision changes.
local classified,policies,classifiedFor={},{},nil
local function classify(e)
 if not e.guid then return api.classification(e) end
 local state=classified[e.guid];if not state then state=api.classification(e);classified[e.guid]=state end
 return state
end
local function lockIcon(e)
 if not e.guid or not A.enforcing() then return A.lockIcon(e,false) end
 local value=policies[e.guid];if value==nil then value=A.lockPolicy(e) and true or false;policies[e.guid]=value end
 return A.lockIcon(e,value)
end
local function update(b)
 if not b or not b.IsShown or not b:IsShown() then return end
 local db=api.db();local e=getEntry(b);if not e then clear(b);return end
 local locked=lockIcon(e)
 if not locked and db.showMarkers~=true then clear(b);return true end
 local m=marked[b] or create(b)
 m.lock:SetSize(db.lockSize or 12,db.lockSize or 12);A.colorLock(m.lock,locked);m.lock:SetShown(locked~=nil)
 if db.showMarkers~=true then m.tag:Hide();m.count:Hide();return true end
 local state=classify(e);local d=states[state] or states.REVIEW
 m.tag:SetText(d[1]);m.tag:SetTextColor(d[2],d[3],d[4]);m.tag:SetShown(db.showMarkers==true and state~="OTHER")
 local bags,bank,equip,mail=api.counts(api.key(e.name));local total=bags+bank+equip+(mail or 0)
 m.count:SetText("x"..math.max(total,e.qty));m.count:SetShown(db.showMarkers==true and state~="OTHER")
 return true
end
local function isFrame(value)
 return (type(value)=="table" or type(value)=="userdata") and type(value.IsShown)=="function"
end
local function eachFrame(f)
 if not f or not f.IsShown or not f:IsShown() or not f.EnumerateValidItems then return end
 local updated=false
 -- Container iterators can yield a button directly or an index and a button.
 local ok=pcall(function()
  for first,second in f:EnumerateValidItems() do
   local button=isFrame(first) and first or second
   if isFrame(button) and update(button) then updated=true end
  end
 end)
 return ok and updated
end
local function walkBagButtons(frame,depth)
 if depth>5 or not frame.GetChildren then return end
 for _,child in ipairs({frame:GetChildren()}) do
  if isFrame(child) and child:IsShown() then
   if location(child) then update(child) else walkBagButtons(child,depth+1) end
  end
 end
end
local function bankPanel(panel)
 if not panel or not panel.IsShown or not panel:IsShown() then return end
 for _,name in ipairs({"itemButtonPool","ItemButtonPool","itemSlotPool","ItemSlotPool"}) do
  local pool=panel[name];if pool and pool.EnumerateActive then pcall(function()for button in pool:EnumerateActive() do update(button) end end) end
 end
 -- Bank pool names vary by build: traverse visible children with explicit bank slot accessors.
 local function walk(node,depth)
  if depth>5 or not node.GetChildren then return end
  for _,b in ipairs({node:GetChildren()}) do if b:IsShown() then if b.GetBankTabID and b.GetContainerSlotID then update(b) else walk(b,depth+1) end end end
 end
 pcall(walk,panel,0)
end
function A.updateMarkers(poll)
 if not api.db() then return end
 -- A held item is locked by the client itself; leave the icons alone until it is dropped.
 if CursorHasItem and CursorHasItem() then return end
 if not poll or classifiedFor~=api.live() then classified,policies={},{};classifiedFor=api.live() end
 for b in pairs(marked) do clear(b) end
 for n in pairs(equipmentSlots) do local b=_G[n];if b and b:IsVisible() then update(b) end end
 local combined=ContainerFrameCombinedBags
 if isFrame(combined) and combined:IsShown() and not eachFrame(combined) then pcall(walkBagButtons,combined,0) end
 if ContainerFrameContainer and ContainerFrameContainer.ContainerFrames then for _,f in pairs(ContainerFrameContainer.ContainerFrames) do eachFrame(f) end end
 for i=1,13 do local f=_G["ContainerFrame"..i];eachFrame(f);if f and f:IsShown() and not f.EnumerateValidItems then for j=1,40 do local b=_G["ContainerFrame"..i.."Item"..j];if b then update(b) end end end end
 if api.bankOpen() then local panel=_G.BankPanel or (BankFrame and (BankFrame.BankPanel or BankFrame));eachFrame(panel);bankPanel(panel) end
end
local function tooltipEntry(owner,link,guid)
 if not owner then return end
 local e=getEntry(owner) or (A.baganatorEntry and A.baganatorEntry(owner))
 -- Identical copies can share a link when a pooled button changes slots.
 if e and e.link==link and (not guid or e.guid==guid) then return e end
end
local compactDivider="|TInterface\\Buttons\\WHITE8X8:1:180:0:0:8:8:0:8:0:8:120:98:63|t"
local tooltipDividers=setmetatable({}, {__mode="k"})
local function resizeDividers(tip,width)
 if type(width)~="number" or width<=0 then return end
 local left=safe(tip.GetLeft,tip)
 for _,rule in pairs(tooltipDividers[tip] or {}) do
  if rule.line then
   local lineLeft=safe(rule.line.GetLeft,rule.line)
   local inset=left and lineLeft and math.max(0,lineLeft-left) or 10
   rule.texture:SetWidth(math.max(1,width-inset-10))
  end
 end
end
local function clearDividers(tip)
 for _,rule in pairs(tooltipDividers[tip] or {}) do
  rule.line=nil;rule.texture:Hide()
 end
end
local function addDivider(tip,index)
 local rules=tooltipDividers[tip]
 if rules==nil then
  rules=false
  if tip.HookScript and tip.CreateTexture and tip.NumLines and tip.GetWidth then
   if pcall(tip.HookScript,tip,"OnTooltipCleared",clearDividers)
    and pcall(tip.HookScript,tip,"OnSizeChanged",resizeDividers) then
    rules={}
   end
  end
  tooltipDividers[tip]=rules
 end
 if not rules then tip:AddLine(compactDivider);return end
 tip:AddLine(" ")
 local number=tip:NumLines()
 local line=safe(tip.GetLeftLine,tip,number)
 local name=safe(tip.GetName,tip)
 line=line or (name and _G[name.."TextLeft"..number])
 if not line then return end
 local rule=rules[index]
 if not rule then
  local texture=tip:CreateTexture(nil,"OVERLAY")
  texture:SetColorTexture(.47,.38,.25,1)
  texture:SetHeight(1)
  rule={texture=texture};rules[index]=rule
 end
 -- Keep the row's height independent of its texture so the rule cannot widen the tooltip.
 rule.line=line
 rule.texture:ClearAllPoints()
 rule.texture:SetPoint("LEFT",line,"LEFT")
 resizeDividers(tip,tip:GetWidth())
 rule.texture:Show()
end
local function tooltip(tip,data)
 local db=api.db();if not db or not tip or not tip.AddLine then return end
 local link=data and data.hyperlink
 if not link and tip.GetItem then local _,l=safe(tip.GetItem,tip);link=l end
 if not link and data and data.id then local _,l=safe(C_Item.GetItemInfo,data.id);link=l end
 if not link then return end
 local guid=data and data.guid
 local owner=tip.GetOwner and tip:GetOwner();local e=tooltipEntry(owner,link,guid)
 if not e and owner and owner.GetParent then e=tooltipEntry(owner:GetParent(),link,guid) end
 if not e and guid then for _,x in ipairs(api.live()) do if x.guid==guid and x.link==link then e=x;break end end end
 e=e or api.entry(link,1,"Tooltip",0);if not e then return end
 local state,reason=api.recommendation(e);local c=states[state] or states.OTHER
 addDivider(tip,1)
 tip:AddLine("Forever Gear Keeper",.9,.76,.44)
 for _,r in ipairs(api.ranks(e)) do tip:AddLine("Pre-Raid BiS: #"..r.rank.." "..r.role.." - "..r.slot.." (FGK list)",.45,1,.55,true) end
 if api.ownedRanks and state~="OTHER" then local parts={};for _,r in ipairs(api.ownedRanks(e)) do parts[#parts+1]=r.role.." #"..r.rank end;if #parts>0 then tip:AddLine("Owned estimate: "..table.concat(parts,", "),.65,.75,.85,true) end end
 if state~="OTHER" then tip:AddLine("Recommendation: "..state,c[2],c[3],c[4]);tip:AddLine("Reason: "..reason,.8,.8,.8,true) end
 local assigned,saved,possible=A.sets.assigned(e),A.sets.saved(e),A.sets.possible(e)
 local recommended=A.sets.recommend(e)
 if #recommended>0 then tip:AddLine("Recommended sets: "..table.concat(recommended,", "),.6,.8,1,true) end
 if #assigned>0 then tip:AddLine("Assigned sets: "..table.concat(assigned,", "),.45,1,.55,true) end
 if #saved>0 then tip:AddLine("Saved sets: "..table.concat(saved,", "),.45,1,.55,true) end
 if #possible>0 then tip:AddLine("Unresolved saved sets: "..table.concat(possible,", "),1,.72,.3,true) end
 local resistance=api.resistance(e);if resistance and not reason:find(resistance,1,true) then tip:AddLine(resistance,.65,.9,.65,true) end
 if db.keep[api.key(e.name)] then tip:AddLine("Manual protection: legacy item name",.65,.9,.65,true) end
 local locked,mode=A.lockPolicy(e)
 local actual=A.lockStatus(e)
 if state~="OTHER" or locked or actual~=nil or e.guid and db.lockOverrides[e.guid] then
  -- Colors match the padlocks. A linked item is not a copy FGK can protect, so it gets no line.
  if e.guid then
   if not locked then tip:AddLine("Protected: No",.55,.55,.55)
   elseif A.enforcing() then tip:AddLine("Protected: Yes (FGK)",1,.25,.25)
   else tip:AddLine("Protected: No (FGK is advisory or paused)",.55,.55,.55) end
  end
  if actual==true then tip:AddLine("Locked: Yes (client or another addon)",.94,.75,.3)
  elseif actual==false then tip:AddLine("Locked: No",.55,.55,.55)
  else tip:AddLine("Locked: Unknown",.55,.55,.55) end
  tip:AddLine("Status: "..A.reviewStatus(e),1,.82,.2,true)
  if mode~="Automatic" then tip:AddLine("Override: "..mode,.8,.8,.8) end
 end
 local bags,bank,equip,mail=api.counts(api.key(e.name));mail=mail or 0
 tip:AddLine(string.format("FGK owned: %d (Bag %d | Bank %d | Mail %d)",bags+bank+equip+mail,bags+equip,bank,mail),.55,.85,1,true)
 local seen=e.id and db.seen[e.id];local loot=e.id and db.looted[e.id]
 local mh=e.id and db.mailHistory[e.id]
 if loot and loot.at then tip:AddLine("First looted: "..date("%Y-%m-%d %H:%M",loot.at),.65,.9,.65) end
 -- Inventory sightings and mail are evidence of acquisition/possession, not proof of a loot event.
 -- Never show a negative loot label for an item already seen or currently held.
 local firstAt=seen and seen.at
 if mh and mh.firstAt and (not firstAt or mh.firstAt<firstAt) then firstAt=mh.firstAt end
 if firstAt then tip:AddLine("First seen: "..date("%Y-%m-%d %H:%M",firstAt),.65,.75,.85,true)
 elseif not loot and not seen and not mh and bags+bank+equip+mail==0 and e.where~="Bag" and e.where~="Bank" and e.where~="Equipped" and e.where~="Mail" then
  tip:AddLine("Never looted",.8,.8,.65,true)
 end
 addDivider(tip,2)
end
if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
 TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,function(tip,data)if tip==GameTooltip or tip==ItemRefTooltip then pcall(tooltip,tip,data) end end)
end
local f=CreateFrame("Frame")
for _,e in ipairs({"MERCHANT_SHOW","MERCHANT_CLOSED","CHAT_MSG_LOOT","BANKFRAME_OPENED","BANKFRAME_CLOSED","BAG_UPDATE_DELAYED","PLAYER_LOGIN","PLAYER_REGEN_ENABLED"}) do pcall(f.RegisterEvent,f,e) end
f:SetScript("OnEvent",function(_,event,msg)
 if event=="MERCHANT_SHOW" then merchant=true;A.updateMarkers()
 elseif event=="MERCHANT_CLOSED" then merchant=false;A.updateMarkers()
 elseif event=="CHAT_MSG_LOOT" then
  local db=api.db();if not db or type(msg)~="string" then return end
  -- English self-loot messages only; no inference from other players, buying, or mail.
  if msg:find("^You receive loot:") or msg:find("^You receive item:") or msg:find("^You create:") then
   -- Only actual loot messages count as loot, not creation or generic receipts.
   if not msg:find("^You receive loot:") then return end
   local id=tonumber(msg:match("item:(%d+)"));if id then local l=db.looted[id] or {at=time(),events=0};l.events=l.events+1;db.looted[id]=l end
  end
 else A.updateMarkers() end
end)
-- Poll while default bags/bank are visible so pooled button reuse and tab switching are covered.
-- No global API overrides or server calls; 0.5s refresh only when inventory UI is open.
local elapsed=0
f:SetScript("OnUpdate",function(_,dt)
 elapsed=elapsed+dt;if elapsed<.5 then return end;elapsed=0
 local visible=merchant or (CharacterFrame and CharacterFrame:IsShown()) or (_G.BankPanel and _G.BankPanel:IsShown()) or (BankFrame and BankFrame:IsShown()) or (ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown())
 if not visible then for i=1,13 do local frame=_G["ContainerFrame"..i];if frame and frame:IsShown() then visible=true;break end end end
 if not visible and ContainerFrameContainer and ContainerFrameContainer.ContainerFrames then for _,b in pairs(ContainerFrameContainer.ContainerFrames) do if b:IsShown() then visible=true;break end end end
 if visible then A.updateMarkers(true) end
end)
A.protectionTest={location=location,getEntry=getEntry,tooltip=tooltip}
