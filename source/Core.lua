local addonName, A = ...
local specs={"Bear","Cat","Resto","Balance"}
local db,bankOpen,ahOpen,waiting,scanning,ui,refresh
local equippedCounts, bankCounts, idCounts, mailCounts = {}, {}, {}, {}
local mailOpen,mailReady=false,false
local supplyNames={}
-- Explicit non-stat utility and encounter items, not an inventory-wide keep list.
local extraKeep={}
for _,n in ipairs({"Skinning Knife","Blump Family Fishing Pole","Argent Dawn Commission","Carrot on a Stick","Luffa","Mark of Resolution","Mark of the Chosen","Egan's Blaster","Idol of Shifting Tides","Heart of Noxxion","Graverobber's Shovel"}) do extraKeep[n:lower()]=true end
local live,counts,bagCounts,protectedSets={},{},{},{}
local known,watch,prereq={}, {}, {}
local mode,selection,query="Inventory","Bear",""
local categoryFilter
local ahJob, ahStatus, startAHJob, receiveBrowse, cancelAHJob
local ahSerial=0
local auctionatorSeen=false
local function key(s) return (s or ""):lower():gsub("^%s+", ""):gsub("%s+$", "") end
local function nameFromLink(s) return s and s:match("%[([^%]]+)%]") end
local function itemID(s) return s and tonumber(s:match("item:(%d+)")) end
local function say(s) print("|cffd99b49FGK:|r "..s) end
local function gold(n) if not n then return "--" end; return string.format("%.2fg",n/10000) end
local function age(t) if not t then return "never" end; return date("%m/%d %H:%M",t) end
for _,s in ipairs(specs) do for _,r in ipairs(A.gear[s]) do local k=key(r.name); known[k]=known[k] or {}; table.insert(known[k],s.." #"..r.rank.." "..r.slot); watch[k]=r.name;if r.altName then known[key(r.altName)]=known[k] end end end
for _,n in ipairs(A.prereqs) do prereq[key(n)]=true;watch[key(n)]=n end
for _,rows in pairs(A.consumables) do for _,r in ipairs(rows) do watch[key(r.name)]=r.name;supplyNames[key(r.name)]=true end end
local function info(link)
 if not link then return end
 local name,_,quality,ilvl,_,_,_,_,equip,_,sell,classID,subclassID,bindType,_,setID=C_Item.GetItemInfo(link)
 return nameFromLink(link) or name,quality,ilvl,equip,sell,classID,bindType,setID,subclassID
end
local function itemGUID(where,slot)
 if not ItemLocation or not C_Item.GetItemGUID then return end
 local ok,guid=pcall(function()
  local loc
  if where=="Equipped" then loc=ItemLocation:CreateFromEquipmentSlot(slot)
  elseif where=="Bag" or (where=="Bank" and bankOpen) then local b,i=tostring(slot):match("^(%-?%d+):(%d+)$");if b then loc=ItemLocation:CreateFromBagAndSlot(tonumber(b),tonumber(i)) end end
  if loc then return C_Item.GetItemGUID(loc) end
 end);if ok then return guid end
end
-- Item IDs whose data the client has not loaded yet. Only these justify a rescan on load.
local uncached={}
local function entry(link,n,where,slot)
 local name,quality,ilvl,equip,sell,classID,bindType,setID,subclassID=info(link)
 if not quality and itemID(link) then uncached[itemID(link)]=true end
 if not name then return end
 return {name=name,link=link,id=itemID(link),qty=n or 1,where=where,slot=slot,quality=quality,ilvl=ilvl,equip=equip,sell=sell,classID=classID,subclassID=subclassID,bindType=bindType,setID=setID,guid=itemGUID(where,slot)}
end
local function scanContainer(out,b,where)
 local ok,n=pcall(C_Container.GetContainerNumSlots,b)
 if not ok or not n or n<=0 then return false end
 for i=1,n do local x=C_Container.GetContainerItemInfo(b,i); if x and x.hyperlink then local e=entry(x.hyperlink,x.stackCount,where,b..":"..i); if e then out[#out+1]=e end elseif x and x.itemID then uncached[x.itemID]=true end end
 return true
end
local function scanBank()
 if not bankOpen then return end
 local b={};local E=Enum and Enum.BagIndex or {};local first,last=E.CharacterBankTab_1 or 6,E.CharacterBankTab_9 or 14
 local prior={};for _,e in ipairs(db.bank or {}) do local tab=tostring(e.slot):match("^(%-?%d+):");if tab then prior[tonumber(tab)]=prior[tonumber(tab)] or {};prior[tonumber(tab)][e.slot]=e end end
 local read,partial=0,false
 for tab=first,last do
  local ok,n=pcall(C_Container.GetContainerNumSlots,tab)
  if ok and type(n)=="number" and n>0 then
   read=read+1
   for i=1,n do
    local slot=tab..":"..i;local ok2,x=pcall(C_Container.GetContainerItemInfo,tab,i)
    if ok2 and x and x.hyperlink then local e=entry(x.hyperlink,x.stackCount,"Bank",slot);if e then b[#b+1]=e else partial=true;if prior[tab] and prior[tab][slot] then b[#b+1]=prior[tab][slot] end end
    elseif not ok2 or x and not x.hyperlink then partial=true;if x and x.itemID then uncached[x.itemID]=true end;if prior[tab] and prior[tab][slot] then b[#b+1]=prior[tab][slot] end end
   end
  elseif prior[tab] then partial=true;for _,e in pairs(prior[tab]) do b[#b+1]=e end end
 end
 db.bankReadableTabs=read;db.bankPartial=partial or read==0
 if read>0 then db.bank=b;db.bankAt=time() end
end
-- Only scan loaded inbox attachments; never open, take, return or delete mail.
local function scanMail()
 if not mailOpen or not mailReady or not GetInboxNumItems or not GetInboxItem or not GetInboxItemLink then return end
 local ok,n,total=pcall(GetInboxNumItems);if not ok or type(n)~="number" then return end
 local m={};local complete=true
 for i=1,n do
  local sender,cod,days
  if GetInboxHeaderInfo then local _,_,a,_,_,c,d=GetInboxHeaderInfo(i);sender,cod,days=a,c,d end
  for j=1,ATTACHMENTS_MAX_RECEIVE or 16 do
   local name,id,_,qty,quality=GetInboxItem(i,j)
   if name and type(qty)=="number" and qty>0 then
    local link=GetInboxItemLink(i,j)
    local e=link and entry(link,qty,"Mail",i..":"..j)
    if not e then if id then uncached[id]=true end;e={name=name,id=id,qty=qty,where="Mail",slot=i..":"..j,quality=quality};complete=false end
    e.sender=sender;e.cod=cod or 0;e.daysLeft=days;m[#m+1]=e
   end
  end
 end
 db.mail=m;db.mailAt=time();db.mailPartial=(type(total)=="number" and total>n) or not complete
end
-- Tooltip rows are read many times per scan; keep them only until the next one.
local tooltipRows={}
local function scan(automatic)
 if not db then return end
 tooltipRows={}
 live={};counts={};bagCounts={};protectedSets={};equippedCounts={};bankCounts={};idCounts={};mailCounts={}
 for i=1,19 do local link=GetInventoryItemLink("player",i); if link then local e=entry(link,1,"Equipped",i);if e then live[#live+1]=e end end end
 for b=0,4 do scanContainer(live,b,"Bag") end
 if bankOpen then scanBank() end
 if mailOpen and mailReady then scanMail() end
 local function count(e)
  local k=key(e.name);if e.where~="Mail" then counts[k]=(counts[k] or 0)+e.qty end
  local t=e.where=="Mail" and mailCounts or e.where=="Bank" and bankCounts or e.where=="Equipped" and equippedCounts or bagCounts
  t[k]=(t[k] or 0)+e.qty
  if e.id then
   local x=idCounts[e.id] or {Bag=0,Bank=0,Equipped=0};idCounts[e.id]=x;x[e.where]=(x[e.where] or 0)+e.qty
   if not db.seen[e.id] then db.seen[e.id]={at=time(),baseline=not db.baselineDone or (e.where=="Bank" and not db.bankBaselineDone) or (e.where=="Mail" and not db.mailBaselineDone),source=e.where} end
  end
 end
 for _,e in ipairs(live) do count(e) end
 for _,e in ipairs(db.bank or {}) do count(e);live[#live+1]=e end
 for _,e in ipairs(db.mail or {}) do
  count(e);live[#live+1]=e
  if e.id then local h=db.mailHistory[e.id] or {firstAt=db.mailAt or time(),name=e.name};db.mailHistory[e.id]=h;h.lastAt=db.mailAt or time();h.name=e.name end
 end
 if mailOpen and mailReady and db.mailAt then db.mailBaselineDone=true end
 if A.sets then A.sets.scanNative(live) end
 db.baselineDone=true;if bankOpen and db.bankAt then db.bankBaselineDone=true end
 if A.updateMarkers then A.updateMarkers() end
 if A.refreshBaganator then A.refreshBaganator(automatic) end
 if A.afterScan then A.afterScan() end
end
-- Utility gear is never classified solely by combat stats or item level.
local utilityIDs={[273817]="Grave-digging tool",[7005]="Skinning tool",[12225]="Fishing pole"}
local utilityNames={"shovel","torch","lantern","fishing pole","fishing rod","skinning knife","mining pick","blacksmith hammer","arclight spanner","gyromatic micro-adjustor","flint and tinder","runed copper rod","runed silver rod","runed golden rod","runed truesilver rod","runed arcanite rod","rockslicer","bouquet of scarlet begonias","red winter hat"}
local utilityCache={}
-- Set bonus text describes the entire set, not the item being inspected.
local function hyperlinkRows(link)
 if not link or not C_TooltipInfo or not C_TooltipInfo.GetHyperlink then return end
 if tooltipRows[link] then return tooltipRows[link] end
 local ok,t=pcall(C_TooltipInfo.GetHyperlink,link)
 if not ok or not t or type(t.lines)~="table" then return end
 -- A single row can be the client's "retrieving item information" placeholder.
 if #t.lines>1 then tooltipRows[link]=t.lines end
 return t.lines
end
local function itemTooltipLines(link)
 local rows=hyperlinkRows(link);if not rows then return end
 local lines={}
 for _,row in ipairs(rows) do
  local text=type(row.leftText)=="string" and row.leftText:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") or ""
  local low=text:lower()
  if low:match("^%s*%(%d+%)%s*set:") or low:match("^%s*set:") or low:match("%(%d+/%d+%)%s*$") then break end
  lines[#lines+1]=low
 end
 return lines
end
local function utility(e)
 if utilityIDs[e.id] then return utilityIDs[e.id] end
 local n=key(e.name)
 for _,part in ipairs(utilityNames) do if n:find(part,1,true) then return "Utility / profession tool (name match)" end end
 if not e.link then return end
 if utilityCache[e.link] then return utilityCache[e.link] end
 local reason
 local lines=itemTooltipLines(e.link)
 -- GetItemSpell can return ordinary combat auras. Require real use/skill text.
 for _,text in ipairs(lines or {}) do
  if text:match("^%s*use:") and e.equip and e.equip~="" and e.equip~="INVTYPE_NON_EQUIP_IGNORE" then reason="Special use effect" end
  for _,skill in ipairs({"fishing","skinning","herbalism","mining","lockpicking","engineering","blacksmithing","leatherworking","tailoring","enchanting","alchemy","cooking","first aid","riding","weapon skill"}) do
   if text:find(skill,1,true) and text:match("%d") and (text:find("increas",1,true) or text:find("+",1,true) or text:find("bonus",1,true)) and not text:match("^%s*requires") then reason="Skill / profession bonus: "..skill end
  end
  if text:match("^%s*cosmetic%s*$") or text:find("movement speed",1,true) or text:find("mount speed",1,true) then reason="Utility / cosmetic effect" end
 end

 if reason then utilityCache[e.link]=reason end
 return reason
end
-- Physical armor is RESISTANCE0_NAME in the client API. Never match generic
-- RESIST substrings; only actual named schools and all-resistance stats.
local resistanceSchools={"Holy","Fire","Nature","Frost","Shadow","Arcane","All"}
local resistanceKeys={}
for i,school in ipairs(resistanceSchools) do
 local upper=school:upper()
 if i<=6 then resistanceKeys["RESISTANCE"..i.."_NAME"]=school end
 resistanceKeys["ITEM_MOD_"..upper.."_RESISTANCE"]=school
 resistanceKeys["ITEM_MOD_"..upper.."_RESISTANCE_SHORT"]=school
end
resistanceKeys.ITEM_MOD_RESISTANCE_ALL_SHORT="All"
resistanceKeys.ITEM_MOD_RESISTANCE_ALL="All"
local function isEquipment(e)
 local t=e.equip
 return (e.classID==2 or e.classID==4) and type(t)=="string" and t~="" and t~="INVTYPE_NON_EQUIP_IGNORE" and t~="INVTYPE_AMMO" and t~="INVTYPE_QUIVER" and t~="INVTYPE_BAG" and t~="INVTYPE_TABARD" and t~="INVTYPE_BODY"
end
local function resistance(e)
 if not e.link or not isEquipment(e) then return end
 local found={}
 local function record(s,v)
  v=tonumber(v);if v and v>0 then found[s]=math.max(found[s] or 0,v) end
 end
 local statFn=C_Item.GetItemStats or GetItemStats
 if statFn then
  local ok,stats=pcall(statFn,e.link)
  if ok and type(stats)=="table" then
   for k,v in pairs(stats) do
    local school=type(k)=="string" and resistanceKeys[k:upper()]
    if school and type(v)=="number" then record(school,v) end
   end
  end
 end
 -- Classic may omit innate resistances from GetItemStats. Accept only flat
 -- item/enchanted bonuses or explicit permanent Equip effects, not procs,
 -- set bonuses, recipes, damage-school text, or a resistance-reducing debuff.
 for _,low in ipairs(itemTooltipLines(e.link) or {}) do
  low=low:gsub("^%s+",""):gsub("%s+$",""):gsub("%.$","")
  for _,school in ipairs(resistanceSchools) do
   local name=school:lower().." resistances?"
   local v=low:match("^%+(%d+)%s+"..name.."$") or low:match("^(%d+)%s+"..name.."$") or low:match("^"..name.."%s+%+(%d+)$") or low:match("^equip:%s*increases your "..name.." by (%d+)$") or low:match("^equip:%s*increases "..name.." by (%d+)$")
   if school=="All" then v=v or low:match("^%+(%d+)%s+to all resistances?$") or low:match("^equip:%s*increases resistance to all schools of magic by (%d+)$") end
   if v then record(school,v) end
  end
 end
 local parts={}
 for _,school in ipairs(resistanceSchools) do if found[school] then parts[#parts+1]=school.." +"..found[school] end end
 if #parts>0 then return "Resistance: "..table.concat(parts,", ") end
end
-- Permanent class eligibility, not current level or weapon-training requirements.
-- Query instant metadata as well so pre-0.2.3 cached bank entries are covered.
-- Cloth (1), Leather (2), generic accessories and idols remain eligible.
local druidArmorBlocked={[3]="Mail",[4]="Plate",[6]="Shields",[7]="Librams",[9]="Totems",[10]="Sigils"}
local druidWeaponBlocked={[0]="One-handed axes",[1]="Two-handed axes",[2]="Bows",[3]="Guns",[7]="One-handed swords",[8]="Two-handed swords",[9]="Warglaives",[16]="Thrown weapons",[18]="Crossbows",[19]="Wands"}
local function ineligible(e)
 if e.where=="Equipped" or e.classID==12 then return end
 local localized,classToken
 if UnitClass then localized,classToken=UnitClass("player") end
 if not classToken then return end
 local class,sub=e.classID,e.subclassID
 local instant=C_Item.GetItemInfoInstant or GetItemInfoInstant
 if (class==nil or sub==nil) and instant and (e.link or e.id) then
  local ok,_,_,_,_,_,c,sc=pcall(instant,e.link or e.id)
  if ok then class=class or c;sub=sub or sc end
 end
 if classToken=="DRUID" then
  local blocked=class==4 and druidArmorBlocked[sub] or class==2 and druidWeaponBlocked[sub]
  if blocked then return blocked.." cannot be equipped by Druids" end
  if e.equip=="INVTYPE_SHIELD" then return "Druids cannot equip shields" end
 end
 -- Class requirements are explicit; never treat red level/proficiency text as permanent.
 if e.link then
  local rows=hyperlinkRows(e.link)
  if rows then
   local prefix=(ITEM_CLASSES_ALLOWED or "Classes: %s"):match("^(.-)%%s") or "Classes: "
   prefix=prefix:gsub("%s+$","")
   local names={}
   for _,n in pairs({localized,LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[classToken],LOCALIZED_CLASS_NAMES_FEMALE and LOCALIZED_CLASS_NAMES_FEMALE[classToken]}) do names[key(n)]=true end
   for _,row in ipairs(rows) do
    local txt=type(row.leftText)=="string" and row.leftText:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") or ""
    if txt:sub(1,#prefix)==prefix and #prefix>0 and localized then
     local list=txt:sub(#prefix+1):gsub("^%s+","");local match=false
     for n in list:gmatch("[^,]+") do if names[key(n)] then match=true end end
     -- Class text only, not arbitrary red restrictions.
     if list~="" and not match then return "Class restricted: "..list end
    end
   end
  end
 end
end
-- Ordinary gear: protect strong current options by role, not every historical item.
-- Score only known stats. Scores are for retention, never automatic vendor approval.
local profileWeights={
 -- WoW Forever gives bears and cats their weapon's DPS and ignores its speed, so weapon DPS
 -- is worth 14 attack power in both forms and speed is never scored.
 -- Bear: Wowhead's WoW Forever tank weights (2026-12-06), with 10 rating as 1%.
 Bear={STA=1,ARMOR=.174,AGI=.433,STR=.486,DEFENSE=.876,DODGE=1.07,HIT=6.88,CRIT=3.63,HASTE=3.58,EXPERTISE=17.76,AP=.221,DPS=3.093},
 Cat={STA=.15,ARMOR=.01,AGI=1.1,STR=1,INT=.1,SPI=.1,AP=.42,HIT=11,CRIT=12,EXPERTISE=9,HASTE=6.5,DPS=5.88},
 Resto={STA=.2,INT=1,SPI=.9,HEAL=1,SPELL=.8,MP5=2.4,CRIT=3,HASTE=2},
 -- Spell power equivalents from Wowhead's WoW Forever Balance stat guide (2026-12-05).
 Balance={SPELL=1,HIT=11.73,CRIT=10.82,HASTE=9.66,PEN=1.98,INT=.27,SPI=.05},
}
local function roleScore(role,v)
 -- Hit and crit alone do not make physical gear caster gear.
 if role=="Balance" and (v.SPELL or 0)<=0 and (v.INT or 0)<=0 then return 0 end
 local total=0;for stat,weight in pairs(profileWeights[role]) do total=total+(v[stat] or 0)*weight end;return total
end
local statNames={RESISTANCE0_NAME="ARMOR",STAMINA="STA",STRENGTH="STR",AGILITY="AGI",INTELLECT="INT",SPIRIT="SPI",ARMOR="ARMOR",DEFENSE_SKILL_RATING="DEFENSE",DEFENSE_SKILL="DEFENSE",DODGE_RATING="DODGE",DODGE="DODGE",HIT_RATING="HIT",HIT_MELEE_RATING="HIT",CRIT_RATING="CRIT",CRIT_MELEE_RATING="CRIT",EXPERTISE_RATING="EXPERTISE",HASTE_RATING="HASTE",ATTACK_POWER="AP",FERAL_ATTACK_POWER="AP",HEALING_DONE="HEAL",SPELL_HEALING_DONE="HEAL",SPELL_POWER="SPELL",SPELL_DAMAGE_DONE="SPELL",SPELL_PENETRATION="PEN",HIT_SPELL_RATING="HIT",CRIT_SPELL_RATING="CRIT",MANA_REGENERATION="MP5",MANA_REGENERATION_IN_COMBAT="MP5"}
local statsCache={}
local function statVector(e)
 if not e.link then return end
 if statsCache[e.link] then return statsCache[e.link] end
 local fn=C_Item.GetItemStats or GetItemStats
 if not fn then return end
 local ok,raw=pcall(fn,e.link);if not ok or type(raw)~="table" or not next(raw) then return end
 local v={};local recognized=false
 for k,n in pairs(raw) do
  if type(k)=="string" and type(n)=="number" then
   local a=k:upper():gsub("^ITEM_MOD_", ""):gsub("_SHORT$", "")
   local mapped=statNames[a];if mapped then v[mapped]=mapped=="ARMOR" and math.max(v[mapped] or 0,n) or (v[mapped] or 0)+n;recognized=true end
  end
 end
 for _,line in ipairs(itemTooltipLines(e.link) or {}) do
  local dps=tonumber(line:match("([%d%.]+) damage per second"));if dps then v.DPS=dps;recognized=true end
 end
 if recognized then statsCache[e.link]=v;return v end
end
local function gearGroup(e)
 if not isEquipment(e) then return end
 local t=e.equip
 if t=="INVTYPE_ROBE" then return "INVTYPE_CHEST" end
 if t=="INVTYPE_WEAPON" or t=="INVTYPE_WEAPONMAINHAND" then return "MAINHAND" end
 if t=="INVTYPE_TRINKET" or t=="INVTYPE_RELIC" or t=="INVTYPE_RANGED" or t=="INVTYPE_RANGEDRIGHT" or t=="INVTYPE_BAG" or t=="INVTYPE_TABARD" or t=="INVTYPE_BODY" or t=="INVTYPE_NON_EQUIP_IGNORE" or not t or t=="" then return end
 return t
end
local currentBest,bestForScan={},nil
local function rebuildBest()
 if bestForScan==live then return end
 bestForScan=live;currentBest={};local groups={}
 for _,e in ipairs(live) do
  if e.where~="Mail" and not ineligible(e) then
   local slot=gearGroup(e);local v=slot and statVector(e)
   if v then
    for role in pairs(profileWeights) do
     local score=roleScore(role,v)
     if score>0 then
      local g=role..":"..slot;groups[g]=groups[g] or {};local byName=groups[g];local k=key(e.name)
      if not byName[k] or score>byName[k].score then byName[k]={key=k,score=score} end
     end
    end
   end
  end
 end
 for g,byName in pairs(groups) do
  local sorted={};for _,x in pairs(byName) do sorted[#sorted+1]=x end
  table.sort(sorted,function(a,b)if a.score==b.score then return a.key<b.key end;return a.score>b.score end)
  local role,slot=g:match("^(.-):(.*)$");local n=slot=="INVTYPE_FINGER" and 2 or 1
  -- Preserve tied scores; never assume these weights simulate set effects.
  local cut=sorted[math.min(n,#sorted)].score
  for _,x in ipairs(sorted) do if x.score>=cut then currentBest[x.key]=currentBest[x.key] or {};table.insert(currentBest[x.key],role) end end
 end
end
local function owns(n) return (counts[key(n)] or 0)>0 end
-- Explicitly reviewed, inventory-dependent upgrades from Saphrag's Poise export.
local reviewedReplacements={
 ["imperial leather gloves"]={"Shadowcraft Gloves"},
 ["vinehedge cinch"]={"Shadowcraft Belt"},
 ["talvash's enhancing necklace"]={"Animated Chain Necklace","Horn of Ve'han"},
 ["explorers' league commendation"]={"Animated Chain Necklace","Horn of Ve'han"},
}
local function replaced(e)
 local list=reviewedReplacements[key(e.name)];if not list then return end
 for _,n in ipairs(list) do if not owns(n) then return end end
 return "Reviewed replacement owned: "..table.concat(list,", ").."; verify before selling"
end
local function combatEffect(e)
 for _,text in ipairs(itemTooltipLines(e.link) or {}) do
  if text:find("chance on",1,true) or text:find("chance to",1,true) or text:find("when struck",1,true) or text:find("on hit:",1,true) then return true end
 end
end
local function strictlyDominated(e)
 -- Compare ordinary single-slot armor only; do not infer trinket, weapon, ring,
 -- set bonus, or proc value from flat stat weights. Missing data is REVIEW.
 local slot=gearGroup(e)
 if e.classID~=4 or not slot or slot=="INVTYPE_FINGER" or slot=="INVTYPE_HOLDABLE" or (e.setID and e.setID>0) or combatEffect(e) then return end
 local a=statVector(e);if not a then return end
 for _,other in ipairs(live) do
  if other.where~="Mail" and key(other.name)~=key(e.name) and gearGroup(other)==slot and other.classID==4 and not ineligible(other) then
   local b=statVector(other);if b then
    local superior,strict=true,false
    for k,v in pairs(a) do if (b[k] or 0)<v then superior=false;break end end
    if superior then for k,v in pairs(b) do if v>(a[k] or 0) then strict=true;break end end end
    if superior and strict then return "Better flat-stat armor owned: "..other.name.."; check unique effects before selling" end
   end
  end
 end
end
local function vendorApproved(e)
 return e.guid and db.vendorApproved and db.vendorApproved[e.guid]==e.link and (e.sell or 0)>0 and (e.where=="Bag" or (e.where=="Bank" and bankOpen))
end
local function recommendation(e)
 local blocked=ineligible(e)
 if blocked then
  if vendorApproved(e) then return "VENDOR","Manually approved; "..blocked end
  return "UNUSABLE",blocked..(e.bindType==2 and "; BoE: check Auction House if unbound" or "; review sale or other disposition")
 end
 local k=key(e.name);local reasons={};local function add(r) reasons[#reasons+1]=r end
 if e.where=="Equipped" then add("Equipped") end
 if prereq[k] or k:find("^wildheart ") or k:find("^feralheart ") then add("Tier / quest prerequisite or set piece") end
 if known[k] and (not UnitClass or select(2,UnitClass("player"))=="DRUID") then add("Pre-raid target") end
 if db.custom[k] then add("Custom gear target") end
 if supplyNames[k] or db.extra[k] then add("Raid supplies") end
 if extraKeep[k] then add("Known special-purpose gear") end
 if k=="medal of valor" or k=="fiery blaze enchantment" or k=="attuned dampener" then add("Reviewed situational item") end
 if k:find("^shadowcraft ") then add("Relevant Cat / Bear set bonus") end
 local r=resistance(e);if r then add(r) end
 local u=utility(e);if u then add(u) end
 if e.classID==12 then add("Quest item") end
 if e.equip=="INVTYPE_BAG" or e.equip=="INVTYPE_TABARD" or e.equip=="INVTYPE_BODY" then add("Utility / cosmetic") end
 if #reasons>0 then return "KEEP",table.concat(reasons,"; ") end
 if not e.quality or not e.ilvl then return "REVIEW","Item information not cached" end
 if not isEquipment(e) then return "OTHER","Not evaluated as gear" end
 -- Explicit review decisions are checked before provisional stat-based retention.
 local retired=replaced(e)
 rebuildBest()
 if (not UnitClass or select(2,UnitClass("player"))=="DRUID") and not retired and currentBest[k] and (counts[k] or 0)>0 then
  return "KEEP","Current owned option: "..table.concat(currentBest[k]," / ").." (stat estimate)"
 end
 if vendorApproved(e) then return "VENDOR","Manually approved; no active protection rules" end
 if retired then return "SELL?",retired end
 if e.setID and e.setID>0 then return "REVIEW","Unranked set piece; check relevant set bonuses" end
 if combatEffect(e) then return "REVIEW","Unranked combat proc; review encounter value" end
 local better=strictlyDominated(e);if better then return "SELL?",better end
 if e.quality<=2 and e.ilvl<45 and (e.sell or 0)>0 then return "SELL?","Low-level non-listed gear; manual review required before sale" end
 return "REVIEW","Unranked gear; potential upgrade, resistance, PvP or special effect" 
end
-- Some rewards share one name across level versions, so the item ID decides when both sides
-- have one. A random-suffix item also needs the listed suffix in its name.
local function isListed(r,e)
 local id=e.id or itemID(e.link)
 if r.id and id then return (id==r.id or id==r.alt) and (not r.suffix or key(r.name)==key(e.name)) end
 return key(r.name)==key(e.name)
end
local function ranks(e)
 local out={};if UnitClass and select(2,UnitClass("player"))~="DRUID" then return out end
 for _,role in ipairs(specs) do for _,r in ipairs(A.gear[role] or {}) do if isListed(r,e) then out[#out+1]={role=role,rank=r.rank,slot=r.slot,source=r.source,guides=r.guides} end end end;return out
end
local function classification(e)
 local state,reason=recommendation(e)
 if e.guid and db.lockOverrides[e.guid]=="unlocked" and vendorApproved(e) then return "VENDOR","Manually approved; manual exemption" end
 if not ineligible(e) and db.keep[key(e.name)] then return "KEEP",reason.."; Manual protection" end
 if not ineligible(e) and A.sets then
  local assigned,saved=A.sets.assigned(e),A.sets.saved(e);local more={}
  if #assigned>0 then more[#more+1]="FGK sets: "..table.concat(assigned,", ") end
  if #saved>0 then more[#more+1]="Saved sets: "..table.concat(saved,", ") end
  if #more>0 then return "KEEP",reason.."; "..table.concat(more,"; ") end
 end
 return state,reason
end
local function ownedRanks(e)
 local out={};if UnitClass and select(2,UnitClass("player"))~="DRUID" then return out end
 local slot=gearGroup(e);local v=slot and statVector(e);if not v or ineligible(e) then return out end
 for _,role in ipairs(specs) do
  local function score(x) return roleScore(role,x) end
  local own=score(v);local higher={};local found=false
  if own>0 then for _,x in ipairs(live) do if x.where~="Mail" and gearGroup(x)==slot and not ineligible(x) then
   local vv=statVector(x);if vv then if key(x.name)==key(e.name) and x.link==e.link then found=true end;if score(vv)>own and key(x.name)~=key(e.name) then higher[key(x.name)]=true end end
  end end end
  if found then local n=1;for _ in pairs(higher) do n=n+1 end;out[#out+1]={role=role,rank=n} end
 end
 return out
end
-- What the selected specialization thinks of an item. Display only: classification,
-- protection and assignments never read the selection.
local viewRanks,viewRanksFor={},nil
local function specView(e)
 if viewRanksFor~=live then viewRanksFor=live;viewRanks={} end
 local id=e.guid or e.link or e.name;local cached=viewRanks[id]
 if not cached then cached={listed=ranks(e),owned=ownedRanks(e)};viewRanks[id]=cached end
 local parts,best={},nil
 for _,role in ipairs(selection=="All" and specs or {selection}) do
  local found={}
  for _,r in ipairs(cached.listed) do if r.role==role then found[#found+1]="pre-raid #"..r.rank.." "..r.slot;best=math.min(best or r.rank,r.rank) end end
  for _,r in ipairs(cached.owned) do if r.role==role and r.rank<=(gearGroup(e)=="INVTYPE_FINGER" and 2 or 1) then found[#found+1]="best owned (estimate)";best=best or 50+r.rank end end
  if #found>0 then parts[#parts+1]=role..": "..table.concat(found,", ") end
 end
 local sets={}
 if A.sets then for _,n in ipairs(A.sets.recommend(e)) do for _,role in ipairs(specs) do
  if (selection=="All" or selection==role) and n:sub(1,#role+3)==role.." - " then sets[#sets+1]=n end
 end end end
 return parts,best,sets
end
local function changeProtection(n,enabled)
 if not n or n=="" then return end
 local k=key(nameFromLink(n) or n);db.keep[k]=enabled and true or nil
 if enabled then for _,e in ipairs(live) do if key(e.name)==k and e.guid then db.vendorApproved[e.guid]=nil end end end
 if A.refreshBaganator then A.refreshBaganator() end
 if A.updateMarkers then A.updateMarkers() end
 if refresh then refresh() end
end
A.inventoryAPI={entry=entry,classification=classification,recommendation=recommendation,ranks=ranks,ownedRanks=ownedRanks,statVector=statVector,isEquipment=isEquipment,ineligible=ineligible,live=function()return live end,key=key,db=function()return db end,counts=function(k)return bagCounts[k] or 0,bankCounts[k] or 0,equippedCounts[k] or 0,mailCounts[k] or 0 end,mailOpen=function()return mailOpen and mailReady end,idCounts=function(id)return idCounts[id] end,changeProtection=changeProtection,resistance=resistance,utility=utility,bankOpen=function()return bankOpen end,say=say}
local function toggleVendor(e)
 if not e.guid or (e.where~="Bag" and not (e.where=="Bank" and bankOpen)) then say("Open the bank or move the item into your bags first. A live item GUID is required.");return end
 local b,i=tostring(e.slot):match("^(%-?%d+):(%d+)$")
 local fresh=b and C_Container.GetContainerItemInfo(tonumber(b),tonumber(i))
 if not fresh or fresh.hyperlink~=e.link or itemGUID(e.where,e.slot)~=e.guid then say("Item moved; rescan and try again.");scan();return end
 local state=classification(e)
 if db.vendorApproved[e.guid] then db.vendorApproved[e.guid]=nil;say("Vendor approval removed: "..e.name)
 elseif not (A.lockPolicy and A.lockPolicy(e)) and (state=="REVIEW" or state=="SELL?" or state=="UNUSABLE" or (db.lockOverrides[e.guid]=="unlocked")) and e.quality and e.ilvl and e.equip and e.equip~="" and (e.sell or 0)>0 then
  db.vendorApproved[e.guid]=e.link;say("To Vendor: "..e.name)
 else say("Protected or not eligible: "..e.name);return end
 if A.refreshBaganator then A.refreshBaganator() end
 if A.updateMarkers then A.updateMarkers() end
 if refresh then refresh() end
end
A.inventoryAPI.toggleVendor=toggleVendor
local function targetRows()
 local out={}; local function add(s)
  for _,r in ipairs(A.consumables[s]) do
   local k=key(r.name); local qty=db.qty[s..":"..k]; if qty==nil then qty=r.qty end
   local x=out[k]; if not x then x={name=r.name,qty=0,method=r.method,note=r.note};out[k]=x end
   x.qty=math.max(x.qty,qty); x.spec=(x.spec and x.spec.."/" or "")..s
  end
 end
 if selection=="All" then for _,s in ipairs(specs) do add(s) end else add(selection) end;add("Shared")
 for k,r in pairs(db.extra) do out[k]={name=r.name,qty=r.qty,method="AH",note="Custom consumable",spec="Custom"} end
 return out
end
local function estimate(k,n)
 local x=db.market[k]; if not x then return nil,0,nil end
 if x.browseOnly then return nil,0,x.min end
 local total,covered=0,0
 for _,tier in ipairs(x.tiers or {}) do local take=math.min(n-covered,tier[2]);total=total+take*tier[1];covered=covered+take;if covered>=n then break end end
 return covered>0 and total or nil,covered,x.min
end
-- Auctionator owns the shared AH request stream when loaded. Never send a
-- competing browse or replicate request, including queued continuations.
local function queryAuctionatorLoaded(check)
 if type(check)~="function" then return end
 local ok,loaded=pcall(check,"Auctionator")
 if not ok then return end
 if loaded==true or loaded==1 then return true end
 if loaded==false or loaded==0 then return false end
end
local function auctionatorLoaded()
 if auctionatorSeen or type(Auctionator)=="table" then return true end
 local loaded=queryAuctionatorLoaded(C_AddOns and C_AddOns.IsAddOnLoaded)
 if loaded~=nil then return loaded end
 return queryAuctionatorLoaded(IsAddOnLoaded)
end
local function nativeBuyVisible()
 local frame=AuctionHouseFrame
 local buy=frame and frame.BuyFrame
 if not buy then return false end
 if buy.IsVisible then return buy:IsVisible() end
 return frame:IsShown() and buy:IsShown()
end
local function directSearchAllowed()
 return ahOpen and auctionatorLoaded()==false and nativeBuyVisible()
end
local function browseSorts()
 local e=Enum and Enum.AuctionHouseSortOrder
 if e and e.Price and e.Name then return {{sortOrder=e.Price,reverseSort=false},{sortOrder=e.Name,reverseSort=false}} end
 return {{sortOrder=e and e.Price or 0,reverseSort=false}}
end
local function searchAH(name)
 if not ahOpen then say("Open the Auction House first; search for "..name);return end
 if not directSearchAllowed() then say("Search manually in Blizzard Buy. FGK live searches require Auctionator to be confirmed inactive.");return end
 if waiting or scanning or ahJob then say("FGK scan active; use Stop AH first.");return end
 if not C_AuctionHouse or not C_AuctionHouse.SendBrowseQuery then say("Use Blizzard's search box for "..name);return end
 if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then say("AH is throttled; try again later.");return end
 local ok,err=pcall(C_AuctionHouse.SendBrowseQuery,{searchString=name,sorts=browseSorts()})
 if ok then say("Requested AH search: "..name..". Use Blizzard's Buy tab to verify listings and purchase.") else say("Search failed: "..tostring(err)) end
end
-- Native AH favorites: use observed item keys, never guess random suffixes.
local function rememberKey(k,ik)
 if not ik or not ik.itemID or ik.itemID<=0 or k=="" then return end
 db.ahKeys[k]={itemID=ik.itemID,itemLevel=ik.itemLevel or 0,itemSuffix=ik.itemSuffix or 0,battlePetSpeciesID=ik.battlePetSpeciesID or 0}
end
local function keyFromAuction(id,link)
 id=id or itemID(link);if not id or not C_AuctionHouse or not C_AuctionHouse.MakeItemKey then return end
 local _,_,_,ilvl,_,_,_,_,equip=C_Item.GetItemInfo(link or id)
 if not equip then return end
 if equip=="" or equip=="INVTYPE_NON_EQUIP_IGNORE" then return C_AuctionHouse.MakeItemKey(id) end
 if not link or not ilvl then return end
 local payload=link:match("item:([^|]+)");local fields={};if payload then for v in (payload..":"):gmatch("(.-):") do fields[#fields+1]=v end end
 local suffix=tonumber(fields[7]) or 0
 local level=C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link) or ilvl
 if not level then return end
 return C_AuctionHouse.MakeItemKey(id,level,suffix)
end
local function favoriteRows()
 local out,added={},{}
 local function add(n,why,priority)
  local k=key(n);if not added[k] then added[k]=true;out[#out+1]={name=n,k=k,why=why,priority=priority} end
 end
 for k,r in pairs(targetRows()) do if r.method:find("AH",1,true) and (counts[k] or 0)<r.qty then add(r.name,"Raid supplies: need "..(r.qty-(counts[k] or 0)),1) end end
 local list=selection=="All" and specs or {selection}
 for _,sp in ipairs(list) do
  local best={};for _,r in ipairs(A.gear[sp]) do if (counts[key(r.name)] or 0)>0 then best[r.slot]=math.min(best[r.slot] or 99,r.rank) end end
  for _,r in ipairs(A.gear[sp]) do if (counts[key(r.name)] or 0)==0 and r.rank<(best[r.slot] or 99) and r.method and r.method:find("AH",1,true) then add(r.name,sp.." #"..r.rank.." "..r.slot,1+r.rank) end end
 end
 for _,n in ipairs({"Wildheart Bracers","Wildheart Belt","Wildheart Gloves"}) do if (counts[key(n)] or 0)==0 then add(n,"Tier 0.5 prerequisite; check quest progress",5) end end
 for k,n in pairs(db.custom) do if (counts[k] or 0)==0 then add(n,"Custom target (AH availability not guaranteed)",6) end end
 table.sort(out,function(a,b) if a.priority~=b.priority then return a.priority<b.priority end return a.name<b.name end);return out
end
local function favoriteOne(r,quiet)
 if not ahOpen then if not quiet then say("Open the Auction House first.") end;return "closed" end
 if not nativeBuyVisible() then if not quiet then say("Open Blizzard Buy before adding favorites.") end;return "wrong tab" end
 local ah=C_AuctionHouse
 if not ah or not ah.SetFavoriteItem or not ah.IsFavoriteItem or not ah.MakeItemKey then return "unsupported" end
 if ah.FavoritesAreAvailable and not ah.FavoritesAreAvailable() then return "unavailable" end
 local ik=db.ahKeys[r.k]
 if not ik then
  -- Exact cached non-equipment names can be resolved even before a market scan.
  local n,link,_,_,_,_,_,_,equip=C_Item.GetItemInfo(r.name)
  if n and key(n)==r.k and link and (equip=="" or equip=="INVTYPE_NON_EQUIP_IGNORE") then ik=keyFromAuction(itemID(link),link) end
 end
 if not ik then if not quiet then say("No observed AH key for "..r.name.."; scan AH or search exact name first.") end;return "unresolved" end
 local ok,fav=pcall(ah.IsFavoriteItem,ik);if not ok then return "error" end
 if fav then return "already" end
 if ah.HasMaxFavorites and ah.HasMaxFavorites() then return "full" end
 local good=pcall(ah.SetFavoriteItem,ik,true);if not good then return "error" end
 local checked,isNow=pcall(ah.IsFavoriteItem,ik);return checked and isNow and "added" or "requested"
end
local function setAHStatus(text)
 ahStatus=text;if refresh then refresh() end
end
local function safeName(ik)
 local ah=C_AuctionHouse
 local ok,info=pcall(ah.GetItemKeyInfo,ik)
 if ok and info and info.itemName then return info.itemName end
 local link=ah.GetItemKeySampleLink and ah.GetItemKeySampleLink(ik)
 if link then return nameFromLink(link) end
 -- Do not equate a base item name with a random suffix variant.
 if (ik.itemSuffix or 0)==0 then return C_Item.GetItemInfo(ik.itemID) end
end
local function observeBrowse()
 local ah=C_AuctionHouse
 if not ah or not ah.GetBrowseResults or not ah.GetItemKeyInfo then return {} end
 local ok,results=pcall(ah.GetBrowseResults);if not ok or type(results)~="table" then return {} end
 local found={}
 for _,r in ipairs(results) do
  local ik=r.itemKey
  if ik then
   local good,n=pcall(safeName,ik);local k=good and key(n) or ""
   if k~="" and (watch[k] or db.custom[k] or db.extra[k] or (ahJob and ahJob.current and ahJob.current.k==k)) then
    local price=tonumber(r.minPrice);local qty=tonumber(r.totalQuantity) or 0
    local old=found[k]
    if not old or (price and price>0 and (not old.min or price<old.min)) then
     found[k]={ik=ik,min=price and price>0 and price or nil,qty=qty,owner=r.containsOwnerItem}
    end
   end
  end
 end
 for k,r in pairs(found) do
  rememberKey(k,r.ik)
  if r.min then db.market[k]={min=r.min,qty=r.qty,tiers={},browseOnly=true,at=time(),containsOwnerItem=r.owner};db.marketAt=time();db.marketMode="targeted browse" end
 end
 return found
end
local function jobFinish(j,reason)
 if ahJob~=j then return end
 ahJob=nil;waiting=false;scanning=false
 local summary=(reason or "Finished")..": "..j.responses.."/"..#j.rows.." search responses, "..j.matched.." exact matches, "..j.missed.." unresolved"
 if j.favorite then summary=summary..", "..j.added.." added, "..j.already.." already saved, "..j.requested.." pending confirmation" end
 db.ahLastResult=summary;setAHStatus(summary);say(summary)
end
cancelAHJob=function(reason) if ahJob then jobFinish(ahJob,reason or "Stopped") end end
local advance
local function favoriteForJob(j,r)
 local status=favoriteOne(r,true)
 if status=="added" or status=="already" or status=="requested" then j[status]=j[status]+1
 elseif status=="full" then jobFinish(j,"Favorites limit reached");return false
 elseif status=="unavailable" or status=="unsupported" then jobFinish(j,"Favorites not ready or unsupported; open Blizzard Buy tab");return false
 else j.missed=j.missed+1;say(r.name..": "..status) end
 return true
end
local function nextLater(j) C_Timer.After(1.1,function() if ahJob==j then advance(j) end end) end
advance=function(j)
 if ahJob~=j then return end
 if not directSearchAllowed() then jobFinish(j,"Stopped: FGK searches require Blizzard Buy and confirmation that Auctionator is inactive");return end
 if j.index>#j.rows then jobFinish(j);return end
 local ah=C_AuctionHouse
 if ah.IsThrottledMessageSystemReady and not ah.IsThrottledMessageSystemReady() then
  j.retries=j.retries+1;if j.retries>20 then jobFinish(j,"AH stayed throttled; try again");return end
  setAHStatus("Waiting for AH throttle ("..j.index.."/"..#j.rows..")");nextLater(j);return
 end
 j.retries=0;local r=j.rows[j.index]
 if j.favorite and db.ahKeys[r.k] then
  if not favoriteForJob(j,r) then return end
  j.index=j.index+1;nextLater(j);return
 end
 j.current=r;ahSerial=ahSerial+1;local token=ahSerial;j.token=token
 setAHStatus("Searching "..j.index.."/"..#j.rows..": "..r.name)
 local ok,err=pcall(ah.SendBrowseQuery,{searchString=r.name,sorts=browseSorts()})
 if not ok then jobFinish(j,"Search error: "..tostring(err));return end
 C_Timer.After(15,function() if ahJob==j and j.current and j.token==token then jobFinish(j,"No browse response for "..r.name.."; retry in Blizzard Buy tab") end end)
end
-- Read Auctionator's saved prices only. No API call here starts a search.
local function readAuctionatorPrices(rows)
 local exports=type(Auctionator)=="table" and Auctionator.API
 local api=type(exports)=="table" and exports.v1
 local priced=0
 if type(api)=="table" then
  for _,r in ipairs(rows) do
   local ik=db.ahKeys[r.k];local n,link=C_Item.GetItemInfo(r.name)
   if n and key(n)~=r.k then link=nil end
   local id=ik and ik.itemID or itemID(link)
   local ok,p
   if link and type(api.GetAuctionPriceByItemLink)=="function" then ok,p=pcall(api.GetAuctionPriceByItemLink,"ForeverGearKeeper",link)
   elseif id and type(api.GetAuctionPriceByItemID)=="function" then ok,p=pcall(api.GetAuctionPriceByItemID,"ForeverGearKeeper",id) end
   if ok and type(p)=="number" and p>0 then
    db.market[r.k]={min=p,qty=0,tiers={},browseOnly=true,auctionatorCache=true,at=time()};priced=priced+1
   end
  end
 end
 if priced>0 then db.marketAt=time();db.marketMode="Auctionator cached prices (import time)" end
 setAHStatus("Auctionator compatibility: "..priced.." cached prices; no live scan sent")
 say(ahStatus)
end
local function addCachedFavorites(rows)
 if not nativeBuyVisible() then say("Open Blizzard's Buy tab first. FGK never changes favorites in Selling.");return end
 local added,already,requested,unresolved=0,0,0,0
 for _,r in ipairs(rows) do
  local status=favoriteOne(r,true)
  if status=="added" then added=added+1 elseif status=="already" then already=already+1 elseif status=="requested" then requested=requested+1
  elseif status=="full" or status=="unavailable" or status=="unsupported" or status=="wrong tab" then say("Favorites stopped: "..status);break
  else unresolved=unresolved+1 end
 end
 setAHStatus("Favorites: "..added.." added, "..already.." saved, "..requested.." requested, "..unresolved.." unresolved; no searches sent")
 say(ahStatus)
 if unresolved>0 then say("Search unresolved names manually in Blizzard Buy and retry. FGK will observe exact keys only in Buy.") end
end
startAHJob=function(favorites,rows)
 if not ahOpen then say("Open the Auction House first.");return end
 if ahJob or waiting or scanning then say("AH task already active; click Stop AH first.");return end
 rows=rows or favoriteRows()
 local loaded=auctionatorLoaded()
 if loaded~=false then
  if favorites then addCachedFavorites(rows)
  elseif loaded then readAuctionatorPrices(rows)
  else say("Auctionator load state unavailable. Use Blizzard Buy manually.") end
  return
 end
 if not directSearchAllowed() then say("Open Blizzard Buy before starting FGK searches.");return end
 local ah=C_AuctionHouse
 if not ah or not ah.SendBrowseQuery or not ah.GetBrowseResults or not ah.GetItemKeyInfo then setAHStatus("Browse API unavailable");say(ahStatus);return end
 if favorites and (not ah.SetFavoriteItem or not ah.IsFavoriteItem or (ah.FavoritesAreAvailable and not ah.FavoritesAreAvailable())) then setAHStatus("Favorites not ready; open Blizzard Buy tab and try again");say(ahStatus);return end
 rows=rows or favoriteRows()
 if #rows==0 then setAHStatus("No missing AH targets for selected spec");say(ahStatus);return end
 ahJob={rows=rows,index=1,favorite=favorites,responses=0,matched=0,missed=0,added=0,already=0,requested=0,retries=0}
 db.ahLastAttempt=time();advance(ahJob)
end
receiveBrowse=function(event)
 -- Auctionator's Selling/Shopping requests are not FGK responses. Never
 -- consume, paginate, or continue a scan outside Blizzard Buy.
 if not nativeBuyVisible() then cancelAHJob("Stopped: left Blizzard Buy");return end
 if auctionatorLoaded()~=false and ahJob then cancelAHJob("Stopped: Auctionator loaded or load state unavailable") end
 db.ahResponseAt=time()
 local found=observeBrowse();local j=ahJob
 if not j or not j.current or not directSearchAllowed() then if refresh then refresh() end;return end
 local r=j.current;local hit=found[r.k]
 -- Wait for more pages if no exact match and the client has not returned the complete result set.
 local ah=C_AuctionHouse
 if not hit and directSearchAllowed() and ah.HasFullBrowseResults and not ah.HasFullBrowseResults() then
  if ah.RequestMoreBrowseResults and (not ah.IsThrottledMessageSystemReady or ah.IsThrottledMessageSystemReady()) then pcall(ah.RequestMoreBrowseResults) end
  return
 end
 j.current=nil;j.responses=j.responses+1;db.ahResponseAt=time()
 if hit then
  j.matched=j.matched+1
  if j.favorite and not favoriteForJob(j,r) then return end
 else j.missed=j.missed+1 end
 j.index=j.index+1;nextLater(j)
end
local function syncFavorites() startAHJob(true) end
local function addFavoriteRow(r) startAHJob(true,{r}) end
local function line(text,details,action,icon) return {text=text,details=details,action=action,icon=icon} end
-- Built-in lists store names only. Owned, mailed and auctioned copies supply the item ID;
-- otherwise the client can still resolve the name of an item it has already loaded.
local function iconResolver()
 local ids={}
 for id,h in pairs(db.mailHistory) do if h.name then ids[key(h.name)]=id end end
 for k,ik in pairs(db.ahKeys) do ids[k]=ik.itemID end
 for _,e in ipairs(live) do if e.id then ids[key(e.name)]=e.id end end
 return function(name)
  local item=ids[key(name)] or name;local icon
  if C_Item.GetItemIconByID then local ok,found=pcall(C_Item.GetItemIconByID,item);icon=ok and found end
  if not icon and C_Item.GetItemInfoInstant then local ok,_,_,_,_,found=pcall(C_Item.GetItemInfoInstant,item);icon=ok and found end
  return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
 end
end
local function locationCounts(k)
 return "Bag "..((bagCounts[k] or 0)+(equippedCounts[k] or 0)).." | Bank "..(bankCounts[k] or 0).." | Mail "..(mailCounts[k] or 0)
end
local function addonVersion()
 local fn=C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
 if fn then local ok,v=pcall(fn,addonName or "ForeverGearKeeper","Version");if ok and v and v~="" then return v end end
 return "unknown"
end
local function exportDetails(e)
 local parts={};local st,why=recommendation(e);parts[#parts+1]="Recommendation: "..st;local r={};for _,x in ipairs(ranks(e)) do r[#r+1]=x.role.." #"..x.rank.." "..x.slot end
 if #r>0 then parts[#parts+1]="Pre-Raid BiS (FGK list): "..table.concat(r,", ") end
 if A.sets then local a,b,c=A.sets.assigned(e),A.sets.saved(e),A.sets.possible(e);if #a>0 then parts[#parts+1]="Assigned sets: "..table.concat(a,", ") end;if #b>0 then parts[#parts+1]="Saved sets: "..table.concat(b,", ") end;if #c>0 then parts[#parts+1]="Unresolved saved set: "..table.concat(c,", ") end end
 if A.nativeStatus then parts[#parts+1]="Locked: "..A.nativeStatus(e) end
 if A.lockPolicy then local l,m=A.lockPolicy(e);parts[#parts+1]="Protection policy: "..(l and "Enabled" or "Disabled").." ("..m..")" end
 if isEquipment(e) then
  parts[#parts+1]="ID "..tostring(e.id or "?").." | iLvl "..tostring(e.ilvl or "?")
  local ench=e.link and e.link:match("item:%d+:(%d+)");if ench then parts[#parts+1]="Enchant ID "..ench end
  local suffix=e.link and e.link:match("item:%d+:%d*:%d*:%d*:%d*:%d*:(%-?%d+)");if suffix then parts[#parts+1]="Suffix ID "..suffix end
  local fn=C_Item.GetItemStats or GetItemStats;local ok,raw=false,nil;if fn and e.link then ok,raw=pcall(fn,e.link) end
  local stats={};if ok and type(raw)=="table" then for k,v in pairs(raw) do stats[#stats+1]=tostring(k).."="..tostring(v) end;table.sort(stats) end
  parts[#parts+1]="API stats: "..(#stats>0 and table.concat(stats,", ") or "unavailable")
  if e.setID and e.setID>0 then parts[#parts+1]="Item set ID "..e.setID end
  if e.link and C_TooltipInfo and C_TooltipInfo.GetHyperlink then
   local ok,t=pcall(C_TooltipInfo.GetHyperlink,e.link);local text={}
   if ok and t and t.lines then for _,row in ipairs(t.lines) do
    local l=type(row.leftText)=="string" and row.leftText:gsub("[\r\n]"," ") or "";local r=type(row.rightText)=="string" and row.rightText:gsub("[\r\n]"," ") or ""
    if l~="" then text[#text+1]=l..(r~="" and " / "..r or "") end
   end end
   if #text>0 then parts[#parts+1]="Tooltip: "..table.concat(text," ~ ") end
  end
 end
 return #parts>0 and " | "..table.concat(parts," | ") or ""
end
local function buildRows(forExport)
 local iconOf=not forExport and iconResolver()
 local function specText(e)
  local parts,_,sets=specView(e)
  return #parts>0 and "  |cffe6b84d["..table.concat(parts,"; ").."]|r" or "",#sets>0 and " | Suggested sets: "..table.concat(sets,", ") or ""
 end
 local rows={};local function add(t,d,a,name) rows[#rows+1]=line(t,d,a,iconOf and name and iconOf(name) or nil) end
 if mode=="Inventory" or mode=="Protection" then
  local tmp={}
  for _,e in ipairs(live) do local state,reason=classification(e); if state~="OTHER" or mode=="Protection" or e.where=="Mail" then local _,best=specView(e);tmp[#tmp+1]={e=e,state=state,reason=reason,best=selection~="All" and best or 1000} end end
  local order={VENDOR=0,UNUSABLE=1,["SELL?"]=2,REVIEW=3,KEEP=4,OTHER=5}; table.sort(tmp,function(a,b) if a.best~=b.best then return a.best<b.best end if a.state~=b.state then return order[a.state]<order[b.state] end return a.e.name<b.e.name end)
  for _,x in ipairs(tmp) do local e=x.e; local color=x.state=="KEEP" and "|cff7dd69b" or x.state=="SELL?" and "|cffffba66" or "|cffd8d8d8"
   local k=key(e.name);local canToggle=not ineligible(e);local label=" [Manage]"
   local loc=e.where.." "..e.slot;local note,suggested=specText(e)
   if e.where=="Mail" then loc=loc..(mailOpen and mailReady and " (open)" or " (cached)")..(e.sender and " from "..e.sender or "")..((e.cod or 0)>0 and " | COD "..gold(e.cod) or "") end
   add(color..x.state.."|r  "..e.name.."  x"..e.qty..(mode=="Protection" and label or "")..note,loc.." | "..(forExport and locationCounts(k) or ("Owned "..(counts[k] or 0).." | Mail "..(mailCounts[k] or 0))).." | "..x.reason..suggested..(forExport and exportDetails(e) or ""),function() if A.openItem then A.openItem(e) end end,e.name)
  end
  if mode=="Protection" then
   local present={};for _,e in ipairs(live) do present[key(e.name)]=true end
   for k in pairs(db.keep) do if not present[k] then local n=k;add("|cff7dd69bMANUAL|r "..n.." [Remove manual]","Not currently in scanned inventory",function()changeProtection(n,false)end,n) end end
   table.insert(rows,1,line("Protection manager: click a row for item protection and gear assignments","FGK never locks items. Protection cancels destroying an item; Unprotect exempts this copy, Automatic restores the default."))
  end
 elseif mode=="Set" then
  add("FGK category: "..tostring(categoryFilter),"Manually assigned copies only. Click any item to edit its assignments. Missing copies are not automatically removed.")
  local found={}
  for _,e in ipairs(live) do if e.guid and db.gearAssignments[e.guid] and db.gearAssignments[e.guid][categoryFilter] then
   found[e.guid]=true;local st,reason=classification(e);local note,suggested=specText(e);add(e.name..note,e.where.." "..e.slot.." | "..st.." | "..reason..suggested..(forExport and exportDetails(e) or ""),function()A.openItem(e)end,e.name)
  end end
  for g,t in pairs(db.gearAssignments) do if t[categoryFilter] and not found[g] then local m=db.assignmentItems and db.assignmentItems[g];add((m and m.name or "Previously assigned item").." (not scanned)","Open bank or return this item to the character; assignment retained.",nil,m and m.name) end end
 elseif mode=="Vendor" then
  add("To Vendor — click a row to approve / undo", "Only explicitly approved, unlocked live copies appear in Baganator. No automatic selling. Open bank to approve bank items.")
  for _,e in ipairs(live) do local state,reason=classification(e)
   if (e.where=="Bag" or e.where=="Bank") and (state=="VENDOR" or (e.guid and db.lockOverrides[e.guid]=="unlocked" and (e.sell or 0)>0) or (state=="UNUSABLE" and (e.sell or 0)>0) or state=="SELL?" or (state=="REVIEW" and e.equip and e.equip~="" and (e.sell or 0)>0)) then
    local note,suggested=specText(e);add((state=="VENDOR" and "|cffff9566APPROVED|r " or "|cffffd28aREVIEW|r ")..e.name..note,e.where.." "..e.slot.." | "..reason..suggested,function()toggleVendor(e)end,e.name)
   end
  end
 elseif mode=="Favorites" then
  add("Add missing AH targets to Blizzard Favorites", "Click here to add all for selected spec. Existing favorites are preserved; supplies first, then upgrades. With Auctionator: cached keys only; search unresolved items manually in Blizzard Buy. Without Auctionator: search in Blizzard Buy.",syncFavorites)
  for _,r in ipairs(favoriteRows()) do
   local ik=db.ahKeys[r.k];local ok,fav=false,false;if ik and ahOpen and C_AuctionHouse and C_AuctionHouse.IsFavoriteItem then ok,fav=pcall(C_AuctionHouse.IsFavoriteItem,ik) end;fav=ok and fav
   add((fav and "|cff7dd69bFAVORITE|r " or "|cffffd28aADD|r ")..r.name,r.why..(ik and " | AH key known" or " | Missing key; manual Buy search with Auctionator"),function()addFavoriteRow(r)end,r.name)
  end
 elseif mode=="Gear" then
  local list=selection=="All" and specs or {selection}
  local listed={}
  local function have(r)
   if not r.id or r.suffix then return counts[key(r.name)] or 0,mailCounts[key(r.name)] or 0 end
   local owned,mailed=0,0
   for _,id in ipairs({r.id,r.alt}) do local x=idCounts[id];if x then owned=owned+(x.Bag or 0)+(x.Bank or 0)+(x.Equipped or 0);mailed=mailed+(x.Mail or 0) end end
   return owned,mailed
  end
  for _,s in ipairs(list) do for _,r in ipairs(A.gear[s]) do
   local k=key(r.name);listed[k]=true;local owned,mailed=have(r);local p=db.market[k]
   local status=owned>0 and "|cff7dd69bOWNED|r " or mailed>0 and "|cff83c9ffIN MAIL|r " or "|cffffd28aMISSING|r "
   add(status..s.." #"..r.rank.." "..r.slot..": "..r.name,r.source.." | "..(forExport and locationCounts(k) or ("Owned "..owned.." / Mail "..mailed))..(mailed>0 and " (collect first)" or "")..(p and " | AH low "..gold(p.min) or "").." | "..(r.why or "")..((r.note and r.note~="") and " | "..r.note or "")..(r.guides and " | Guides: "..r.guides or ""),nil,r.name)
  end end
  for _,e in ipairs(db.mail or {}) do if not listed[key(e.name)] and e.equip and e.equip~="" then local st,why=classification(e);local note,suggested=specText(e);add("|cff83c9ffIN MAIL|r "..e.name.." x"..e.qty..note,"Mailbox "..e.slot.." | "..st.." | "..why..suggested,nil,e.name) end end
 elseif mode=="Mail" then
  add("Mailbox snapshot: "..age(db.mailAt), (mailOpen and mailReady and "Open mailbox" or "Cached / open mailbox to refresh")..(db.mailPartial and " | Partial inbox or uncached links" or "").." | Attachments are separate from usable owned inventory. No mail is collected automatically.")
  for _,e in ipairs(db.mail or {}) do local st,why=classification(e);local note,suggested=specText(e);add("IN MAIL: "..e.name.." x"..e.qty..note,"Message "..e.slot..(e.sender and " | From "..e.sender or "")..((e.cod or 0)>0 and " | COD "..gold(e.cod) or "").." | "..st.." | "..why..suggested,nil,e.name) end
  local hist={};for id,h in pairs(db.mailHistory) do hist[#hist+1]={id=id,h=h} end;table.sort(hist,function(a,b)return a.h.name<b.h.name end)
  add("Previously observed mail attachments", "Historical record, not additional inventory or loot history.")
  for _,x in ipairs(hist) do local h=x.h;add(h.name,"First mail observation: "..age(h.firstAt).." | Last observation: "..age(h.lastAt),nil,h.name) end
 elseif mode=="Supplies" or mode=="Shopping" then
  local target=targetRows();local names={};for k in pairs(target) do names[#names+1]=k end;table.sort(names)
  local total,unpriced=0,0
  for _,k in ipairs(names) do local r=target[k];local have=counts[k] or 0;local missing=math.max(0,r.qty-have);local cost,covered,min=estimate(k,missing)
   if mode=="Supplies" or missing>0 then
    local isAH=r.method:find("AH",1,true);local state=missing==0 and "|cff7dd69bREADY|r" or "|cffffd28aNEED "..missing.."|r"
    local price= (isAH and missing>0) and (cost and (gold(cost)..(covered<missing and " partial ("..covered..")" or " est.")) or (min and ("from "..gold(min).." each (not total)") or "unpriced")) or r.method
    if isAH and missing>0 then total=total+(cost or 0);if covered<missing then unpriced=unpriced+1 end end
    add(state.."  "..r.name.."  "..have.."/"..r.qty.."  |  "..price,r.spec.." | "..(forExport and locationCounts(k) or ("Bags/equipped "..((bagCounts[k] or 0)+(equippedCounts[k] or 0)).." / bank "..(bankCounts[k] or 0).." / mail "..(mailCounts[k] or 0)))..((mailCounts[k] or 0)>0 and " (collect before buying)" or "").." | "..r.note,mode=="Supplies" and function() ui.command:SetText("qty "..r.name.." = "..r.qty);ui.command:SetFocus() end or (isAH and function() searchAH(r.name) end or nil),r.name)
   end
  end
  if mode=="Shopping" then table.insert(rows,1,line("|cffd99b49AH estimated subtotal: "..gold(total).."|r",unpriced.." lines unpriced or partial; excludes vendor/farm items. Browse minimums are not quantity quotes; verify prices in Buy tab.")) end
 elseif mode=="Market" then
  local names,mine={},{};for k in pairs(db.market) do names[#names+1]=k end
  if selection~="All" then for _,r in ipairs(A.gear[selection]) do mine[key(r.name)]=true end;for _,r in ipairs(A.consumables[selection]) do mine[key(r.name)]=true end end
  table.sort(names,function(a,b) if mine[a]~=mine[b] then return mine[a]==true end return a<b end)
  for _,k in ipairs(names) do local r=db.market[k];local owned=counts[k] or 0; if known[k] or prereq[k] or db.custom[k] or supplyNames[k] or db.extra[k] then add((owned>0 and "OWNED " or "MISSING ")..(watch[k] or k).."  |  "..gold(r.min).." each"..(mine[k] and "  |cffe6b84d["..selection.."]|r" or ""),"AH quantity "..r.qty..(r.auctionatorCache and " | Auctionator cached price; live quantity unknown" or r.browseOnly and " | Browse minimum; not a full price quote" or "").." | "..(known[k] and table.concat(known[k],"; ") or "Protected / custom"),nil,watch[k] or k) end end
 end
 if query~="" then local filtered={}; for _,r in ipairs(rows) do if key(r.text.." "..(r.details or "")):find(key(query),1,true) then filtered[#filtered+1]=r end end;rows=filtered end
 return rows
end
local function legacyFullScan()
 if not ahOpen then say("Open the Auction House first.");return end
 if not directSearchAllowed() then say("Full scan requires Blizzard Buy and confirmation that Auctionator is inactive.");return end
 if waiting or scanning or ahJob then say("Scan already in progress.");return end
 if not C_AuctionHouse or not C_AuctionHouse.ReplicateItems then say("Full scan API unavailable.");return end
 if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then say("AH is throttled; try again later.");return end
 if db.requestAt and time()-db.requestAt<900 then say("Full scan cooldown: "..(900-(time()-db.requestAt)).."s. Existing prices retained.");return end
 db.requestAt=time();waiting=true; say("Requesting AH snapshot. Keep the AH open.");local ok,err=pcall(C_AuctionHouse.ReplicateItems);if not ok then waiting=false;say(tostring(err));return end
 C_Timer.After(30,function() if waiting then waiting=false;say("No AH response; old prices retained. Cooldown may apply.") end end)
end
local function collectMarket()
 if not waiting or scanning or not directSearchAllowed() then waiting=false;return end
 waiting=false;scanning=true
 local total=C_AuctionHouse.GetNumReplicateItems();if not total or total==0 then scanning=false;say("No auction rows returned; old prices retained.");return end
 local book,i,unresolved={},0,0
 local function batch()
  if not directSearchAllowed() then scanning=false;say("AH scan stopped. Use Blizzard Buy with Auctionator confirmed inactive.");return end
  local stop=math.min(i+400,total)
  while i<stop do
   local n,_,qty,_,_,_,_,_,_,buy,_,_,_,owner,_,_,id=C_AuctionHouse.GetReplicateItemInfo(i)
   local l=C_AuctionHouse.GetReplicateItemLink(i);n=nameFromLink(l) or n
   if (not n or n=="") and id then n=C_Item.GetItemInfo(id) end
   if not n or n=="" then unresolved=unresolved+1 end
   local k=key(n)
   if watch[k] or db.custom[k] or db.extra[k] then
    local ok,ik=pcall(keyFromAuction,id,l);if ok and ik then rememberKey(k,ik) end
   end
   if (watch[k] or db.custom[k] or db.extra[k]) and type(qty)=="number" and qty>0 and type(buy)=="number" and buy>0 and (not owner or owner=="") then
    local unit=buy/qty;local x=book[k] or {qty=0,min=unit,by={}};book[k]=x;x.qty=x.qty+qty;x.min=math.min(x.min,unit);x.by[unit]=(x.by[unit] or 0)+qty
   end
   i=i+1
  end
  if i<total then C_Timer.After(0.01,batch);return end
  for _,x in pairs(book) do x.tiers={};for price,q in pairs(x.by) do x.tiers[#x.tiers+1]={price,q} end;table.sort(x.tiers,function(a,b)return a[1]<b[1] end);x.by=nil end
  db.market=book;db.marketAt=time();db.marketRows=total;db.unresolved=unresolved;scanning=false;say("AH snapshot: "..total.." rows, "..unresolved.." uncached names. Missing price does not mean unavailable.");if refresh then refresh() end
 end
 batch()
end
local function button(parent,label,w,x,y,fn)
 local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate");b:SetSize(w,25);b:SetPoint("TOPLEFT",x,y);b:SetText(label);b:SetScript("OnClick",fn);return b
end
local function edit(parent,w,h,x,y)
 local e=CreateFrame("EditBox",nil,parent,"InputBoxTemplate");e:SetSize(w,h);e:SetPoint("TOPLEFT",x,y);e:SetAutoFocus(false);e:SetFontObject("ChatFontNormal");return e
end
local function export()
 local rows=buildRows(true);local out={"Forever Gear Keeper v"..addonVersion().." - "..mode.." / "..selection,"Bank snapshot: "..age(db.bankAt)..(db.bankPartial and " (partial)" or "")..(db.bankReadableTabs and " [readable tabs "..db.bankReadableTabs.."]" or "").."; Mail: "..age(db.mailAt)..(db.mailPartial and " (partial)" or "").."; AH: "..age(db.marketAt)};for _,r in ipairs(rows) do out[#out+1]=(r.text.." | "..(r.details or "")):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") end
 ui.exportBox:SetHeight(math.max(450,#out*44));ui.exportBox:SetText(table.concat(out,"\n"));ui.exportFrame:Show();ui.exportBox:HighlightText();ui.exportBox:SetFocus()
end
local function command(s)
 local cmd,rest=s:match("^(%S+)%s*(.*)$");cmd=key(cmd)
 if A.managementCommand and A.managementCommand(cmd,rest) then
 elseif cmd=="keep" or cmd=="unkeep" then local n=nameFromLink(rest) or rest; if n=="" then return end;changeProtection(n,cmd=="keep");say(cmd..": "..n)
 elseif cmd=="guard" then
  local value=key(rest);if value~="on" and value~="off" then say("Use guard on or guard off.");return end
  db.guardEnabled=value=="on"
  say("FGK protection "..(db.guardEnabled and "enabled" or "paused")..(db.lockMode=="preview" and "; Advisory mode is still selected (/fgk lockmode automatic to change it)." or "."))
  if A.refreshProtection then A.refreshProtection() end
 elseif cmd=="reviewlock" then db.reviewLock=key(rest)=="on";say("Protection of REVIEW items "..(db.reviewLock and "enabled" or "disabled"));if A.refreshProtection then A.refreshProtection() end
 elseif cmd=="set" then if db.gearCategories[rest] then categoryFilter=rest;mode="Set";query="";ui.filter:SetText("");ui:Show();scan() else say("Category not found; /fgk sets lists categories.") end
 elseif cmd=="protection" then mode="Protection";ui:Show();scan()
 elseif cmd=="target" then local n=nameFromLink(rest) or rest;if n~="" then db.custom[key(n)]=n;say("Protected custom target: "..n) end
 elseif cmd=="untarget" then db.custom[key(nameFromLink(rest) or rest)]=nil
 elseif cmd=="qty" or cmd=="extra" then local n,num=rest:match("^(.-)%s*=%s*(%d+)%s*$");if not n then say("Use qty Item Name = 20");return end;local k=key(n);num=math.min(1000,tonumber(num));if cmd=="extra" then db.extra[k]={name=n,qty=num} else local found=false; for _,sp in ipairs({"Bear","Cat","Resto","Balance","Shared"}) do if sp==selection or sp=="Shared" or selection=="All" then for _,r in ipairs(A.consumables[sp]) do if key(r.name)==k then db.qty[sp..":"..k]=num;found=true end end end end;if not found then say("Unknown preset; use extra Item Name = quantity");return end end
 elseif cmd=="search" then if rest~="" then searchAH(rest) end
 elseif cmd=="mail" then mode="Mail";ui:Show();scan()
 elseif cmd=="vendor" then mode="Vendor";ui:Show();scan()
 elseif cmd=="favorites" then mode="Favorites";ui:Show();scan()
 elseif cmd=="favorite" then if rest=="" then syncFavorites() else local n=nameFromLink(rest) or rest;addFavoriteRow({name=n,k=key(n)}) end
 elseif cmd=="ah" then startAHJob(false)
 elseif cmd=="ahstop" then cancelAHJob()
 elseif cmd=="fullscan" then legacyFullScan()
 elseif cmd=="scan" then scan();say("Inventory refreshed.")
 elseif cmd=="help" then say("/fgk | scan | ah | ahstop | keep ITEM | unkeep ITEM | target ITEM | untarget ITEM | guard on/off | reviewlock on/off | mail | vendor | favorites | favorite [ITEM] | qty ITEM = N | extra ITEM = N | search ITEM | sets | lockmode advisory/automatic | lockstatus | shortcut KEYS | admin | minimap on/off | setcreate NAME | setrename OLD = NEW | setdelete NAME | loadout NAME")
 else if ui then ui:SetShown(not ui:IsShown()) end end
 if refresh then refresh() end
end
local function markSpec()
 for name,b in pairs(ui.specs) do
  local on=name==selection;b.mark:SetShown(on)
  if on then b:LockHighlight() else b:UnlockHighlight() end
 end
end
-- Changes the view only. The saved value is the single thing written here.
local function selectSpec(name)
 selection=name;db.selectedSpec=name;markSpec();refresh();ui.scroll:SetVerticalScroll(0)
end
local function makeUI()
 ui=CreateFrame("Frame","ForeverGearKeeperFrame",UIParent,"BackdropTemplate");ui:Hide();ui:SetSize(850,570);ui:SetPoint("CENTER");ui:SetFrameStrata("DIALOG");ui:SetMovable(true);ui:EnableMouse(true);ui:RegisterForDrag("LeftButton");ui:SetScript("OnDragStart",ui.StartMoving);ui:SetScript("OnDragStop",ui.StopMovingOrSizing);ui:SetClampedToScreen(true)
 ui:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=14});ui:SetBackdropColor(.045,.055,.075,.98);ui:SetBackdropBorderColor(.55,.4,.2,1)
 local title=ui:CreateFontString(nil,"OVERLAY","GameFontNormalLarge");title:SetPoint("TOPLEFT",15,-12);title:SetText("Forever Gear Keeper v"..addonVersion().."  |  Gear management")
 local close=CreateFrame("Button",nil,ui,"UIPanelCloseButton");close:SetPoint("TOPRIGHT",-3,-3)
 local x=12;for _,v in ipairs({"Inventory","Protection","Gear","Supplies","Shopping","Market"}) do local m=v;button(ui,m,85,x,-40,function() mode=m;query="";ui.filter:SetText("");refresh() end);x=x+87 end
 button(ui,"Scan bags",95,540,-40,function()scan();refresh()end);button(ui,"Scan AH",90,638,-40,function()startAHJob(false)end);button(ui,"Export",95,731,-40,export)
 ui.specs={};x=12;for _,v in ipairs({"Bear","Cat","Resto","Balance","All"}) do
  local s=v;local b=button(ui,s,59,x,-72,function()selectSpec(s)end);x=x+61
  b.mark=b:CreateTexture(nil,"OVERLAY");b.mark:SetColorTexture(1,.78,.2,1);b.mark:SetHeight(3);b.mark:SetPoint("BOTTOMLEFT",3,-3);b.mark:SetPoint("BOTTOMRIGHT",-3,-3);ui.specs[s]=b
 end
 markSpec()
 button(ui,"To Vendor",84,320,-72,function()mode="Vendor";query="";ui.filter:SetText("");refresh()end)
 button(ui,"Favorites",84,407,-72,function()mode="Favorites";query="";ui.filter:SetText("");refresh()end)
 button(ui,"Mail",65,494,-72,function()mode="Mail";query="";ui.filter:SetText("");refresh()end)
 button(ui,"Gear Sets",105,562,-72,function()if A.openSets then A.openSets() end end)
 button(ui,"Admin",105,675,-72,function()if A.openAdmin then A.openAdmin() end end)
 ui.status=ui:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");ui.status:SetPoint("TOPLEFT",16,-135);ui.status:SetWidth(810);ui.status:SetJustifyH("LEFT")
 ui.filter=edit(ui,215,24,16,-103);ui.filter:SetScript("OnTextChanged",function(e)query=e:GetText();refresh()end);ui.filter:SetScript("OnEscapePressed",function(e)e:ClearFocus()end)
 local help=ui:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");help:SetPoint("TOPLEFT",240,-110);help:SetText("Filter | click rows for actions")
 button(ui,"Add AH Favorites",145,520,-103,syncFavorites)
 button(ui,"Stop AH",90,670,-103,function()cancelAHJob()end)
 local scroll=CreateFrame("ScrollFrame",nil,ui,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",14,-180);scroll:SetPoint("BOTTOMRIGHT",-33,52)
 local child=CreateFrame("Frame",nil,scroll);child:SetSize(790,1);scroll:SetScrollChild(child);ui.scroll,ui.child,ui.rows=scroll,child,{}
 ui.command=edit(ui,650,25,16,-535);ui.command:SetScript("OnEnterPressed",function(e)command(e:GetText());e:ClearFocus()end);ui.command:SetScript("OnEscapePressed",function(e)e:ClearFocus()end)
 button(ui,"Apply / command",150,683,-535,function()command(ui.command:GetText())end)
 ui.exportFrame=CreateFrame("Frame",nil,ui,"BackdropTemplate");ui.exportFrame:SetAllPoints();ui.exportFrame:SetFrameLevel(ui:GetFrameLevel()+20);ui.exportFrame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"});ui.exportFrame:SetBackdropColor(.04,.05,.07,1);ui.exportFrame:EnableMouse(true);button(ui.exportFrame,"Close export",120,12,-12,function()ui.exportFrame:Hide()end)
 local es=CreateFrame("ScrollFrame",nil,ui.exportFrame,"UIPanelScrollFrameTemplate");es:SetPoint("TOPLEFT",15,-48);es:SetPoint("BOTTOMRIGHT",-34,15);local eb=CreateFrame("EditBox",nil,es);eb:SetMultiLine(true);eb:SetAutoFocus(false);eb:SetFontObject("ChatFontNormal");eb:SetWidth(775);eb:SetHeight(450);eb:SetScript("OnEscapePressed",function()ui.exportFrame:Hide()end);es:SetScrollChild(eb);ui.exportBox=eb;ui.exportFrame:Hide()
 ui:Hide();table.insert(UISpecialFrames,"ForeverGearKeeperFrame")
end
refresh=function()
 if not ui or not ui:IsShown() then return end
 ui.status:SetText(mode.." / "..selection.." | Bank: "..age(db.bankAt).." | Mail: "..age(db.mailAt).." | AH prices: "..age(db.marketAt).."\n"..(ahStatus or db.ahLastResult or (ahOpen and "AH open - Scan AH or Add AH Favorites" or "AH closed")).." | Last response: "..age(db.ahResponseAt))
 local rows=buildRows();local height=0
 for i,r in ipairs(rows) do local b=ui.rows[i];if not b then
  b=CreateFrame("Button",nil,ui.child);b:SetWidth(790);b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight");b.head=b:CreateFontString(nil,"OVERLAY","GameFontHighlight");b.head:SetPoint("TOPLEFT",6,-5);b.head:SetWidth(775);b.head:SetJustifyH("LEFT");b.head:SetWordWrap(true);b.detail=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");b.detail:SetPoint("TOPLEFT",b.head,"BOTTOMLEFT",0,-3);b.detail:SetWidth(775);b.detail:SetJustifyH("LEFT");b.detail:SetTextColor(.7,.74,.8);b.detail:SetWordWrap(true);b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetSize(28,28);b.icon:SetPoint("TOPLEFT",6,-5);b.icon:SetTexCoord(.07,.93,.07,.93);ui.rows[i]=b end
  b:ClearAllPoints();b:SetPoint("TOPLEFT",ui.child,"TOPLEFT",0,-height)
  -- Rows are reused, so every refresh sets or clears the icon and the text beside it.
  local inset=r.icon and 34 or 0;b.icon:SetShown(r.icon~=nil);if r.icon then b.icon:SetTexture(r.icon) end
  b.head:ClearAllPoints();b.head:SetPoint("TOPLEFT",6+inset,-5);b.head:SetWidth(775-inset);b.detail:SetWidth(775-inset)
  b.head:SetText(r.text);b.detail:SetText(r.details or "");local h=math.max(39,b.head:GetStringHeight()+b.detail:GetStringHeight()+13);b:SetHeight(h);height=height+h;b:SetScript("OnClick",r.action);b:Show()
 end
 for i=#rows+1,#ui.rows do ui.rows[i]:Hide() end
 ui.child:SetHeight(math.max(1,height));ui.scroll:UpdateScrollChildRect()
end
local f=CreateFrame("Frame")
for _,e in ipairs({"ADDON_LOADED","PLAYER_LOGIN","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","BANKFRAME_OPENED","BANKFRAME_CLOSED","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","REPLICATE_ITEM_LIST_UPDATE","AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED","AUCTION_HOUSE_BROWSE_FAILURE","AUCTION_HOUSE_FAVORITES_UPDATED","GET_ITEM_INFO_RECEIVED","PLAYERBANKSLOTS_CHANGED","BAG_CONTAINER_UPDATE","BANK_TABS_CHANGED","MAIL_SHOW","MAIL_INBOX_UPDATE","MAIL_CLOSED","EQUIPMENT_SETS_CHANGED"}) do pcall(f.RegisterEvent,f,e) end
local pending=false
-- Never scan or redraw while the player is dragging an item; wait for the drop.
local function settle()
 if CursorHasItem and CursorHasItem() then C_Timer.After(.3,settle);return end
 pending=false;scan(true);refresh()
end
local function later() if pending then return end;pending=true;C_Timer.After(.3,settle) end
f:SetScript("OnEvent",function(_,event,arg,success)
 if event=="ADDON_LOADED" and arg=="ForeverGearKeeper" then
  ForeverGearKeeperDB=ForeverGearKeeperDB or {};db=ForeverGearKeeperDB
  for _,k in ipairs({"keep","custom","extra","qty","bank","market","seen","looted","vendorApproved","ahKeys","mail","mailHistory"}) do db[k]=db[k] or {} end
  db.startedAt=db.startedAt or time();db.guardEnabled=db.guardEnabled~=false;db.reviewLock=db.reviewLock==true;if A.sets then A.sets.init(db) end
  if db.selectedSpec=="All" or A.gear[db.selectedSpec or ""] then selection=db.selectedSpec end
  makeUI();SLASH_FOREVERGEARKEEPER1="/fgk";SlashCmdList.FOREVERGEARKEEPER=function(s) if s=="" then scan();ui:SetShown(not ui:IsShown());refresh() else command(s) end end
 elseif not db then return
 elseif event=="ADDON_LOADED" and arg=="Auctionator" then
  auctionatorSeen=true;waiting=false;cancelAHJob("Stopped: Auctionator loaded")
 elseif event=="MAIL_SHOW" then mailOpen=true;mailReady=false
 elseif event=="MAIL_INBOX_UPDATE" then if mailOpen then mailReady=true;later() end
 elseif event=="MAIL_CLOSED" then mailOpen=false;mailReady=false;later()
 elseif event=="BANKFRAME_OPENED" then bankOpen=true;later()
 elseif event=="BANKFRAME_CLOSED" then bankOpen=false;later()
 elseif event=="AUCTION_HOUSE_SHOW" then ahOpen=true;ahStatus=auctionatorLoaded() and "Auctionator compatibility - no FGK live scans" or "AH open - use Blizzard Buy";later()
 elseif event=="AUCTION_HOUSE_CLOSED" then ahOpen=false;waiting=false;cancelAHJob("AH closed");setAHStatus("AH closed")
 elseif event=="REPLICATE_ITEM_LIST_UPDATE" then collectMarket()
 elseif event=="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event=="AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
  if ahOpen then receiveBrowse(event) end
 elseif event=="AUCTION_HOUSE_BROWSE_FAILURE" then if ahJob then cancelAHJob("Browse failed; retry in Buy tab") end
 elseif event=="AUCTION_HOUSE_FAVORITES_UPDATED" then if refresh then refresh() end
 elseif event=="GET_ITEM_INFO_RECEIVED" then
  -- Fires for every addon's requests, and again for items that never load.
  if arg and uncached[arg] then uncached[arg]=nil;if success~=false then later() end end
 elseif event=="PLAYER_LOGIN" then scan();say("Loaded. /fgk opens your gear and raid shopping list.")
 else later() end
end)
A.openCategory=function(n)command("set "..n)end;A.refreshMain=refresh;A.rescan=scan;A.test={resistance=resistance,isEquipment=isEquipment,gearGroup=gearGroup,locationCounts=locationCounts,addonVersion=addonVersion,itemTooltipLines=itemTooltipLines,statVector=statVector,auctionatorLoaded=auctionatorLoaded,directSearchAllowed=directSearchAllowed,key=key,classification=classification,targetRows=targetRows,estimate=estimate,scan=scan,entry=entry,changeProtection=changeProtection,favoriteRows=favoriteRows,favoriteOne=favoriteOne,syncFavorites=syncFavorites,toggleVendor=toggleVendor,buildRows=buildRows}
