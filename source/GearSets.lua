local _, A = ...
local S={}; A.sets=S
local function db() return A.inventoryAPI and A.inventoryAPI.db() end
local function safe(fn,...) if type(fn)~='function' then return end;local ok,a,b,c,d,e=pcall(fn,...);if ok then return a,b,c,d,e end end
local roles={DRUID={'Bear - General','Bear - Defensive','Bear - Avoidance','Bear - Offensive','Bear - AoE','Cat - DPS','Resto - Healing','Resto - Mana Efficiency','Balance - DPS','PvP - Feral','PvP - Caster'},WARRIOR={'Tank - General','Tank - Defensive','Tank - Offensive','Tank - AoE','Arms - DPS','Fury - DPS','PvP'},PALADIN={'Tank - General','Tank - Defensive','Tank - Offensive','Tank - AoE','Holy - Healing','Holy - Mana Efficiency','Retribution - DPS','PvP'},PRIEST={'Healing - Throughput','Healing - Mana Efficiency','Shadow - DPS','PvP'},SHAMAN={'Resto - Healing','Resto - Mana Efficiency','Elemental - DPS','Enhancement - DPS','PvP'},ROGUE={'DPS - General','DPS - AoE','PvP'},HUNTER={'DPS - General','DPS - AoE','PvP'},MAGE={'Arcane - DPS','Fire - DPS','Frost - DPS','AoE','PvP'},WARLOCK={'Affliction - DPS','Demonology - DPS','Destruction - DPS','AoE','PvP'}}
function S.init(d)
 d.schemaVersion=math.max(tonumber(d.schemaVersion) or 0,1)
 d.assignmentItems=d.assignmentItems or {};d.gearCategories=d.gearCategories or {};d.gearAssignments=d.gearAssignments or {};d.lockOverrides=d.lockOverrides or {};d.nativeSetCache=d.nativeSetCache or {}
 if not d.categoriesInitialized then
  local _,class=safe(UnitClass,'player');for _,n in ipairs(roles[class] or {'General','DPS','PvP'}) do d.gearCategories[n]=true end
  for _,n in ipairs({'Fire Resistance','Frost Resistance','Nature Resistance','Shadow Resistance','Arcane Resistance','Holy Resistance','Utility'}) do d.gearCategories[n]=true end
  d.categoriesInitialized=true
 end
 d.reviewDecisions=d.reviewDecisions or {}
 if d.showMinimap==nil then d.showMinimap=true end
 -- Keep the legacy mode values so older builds can read the saved settings.
 if not d.lockDefaultsApplied then
  -- A saved Advisory choice is the player's; only a profile without a mode gets a default.
  if not d.lockMode then d.lockMode='strict';if d.altClick==nil then d.altClick=false end end
  d.lockDefaultsApplied=true
 end
 if d.lockSize==nil then d.lockSize=12 end
end
local function names(t) local a={};for n,v in pairs(t or {}) do if v then a[#a+1]=n end end;table.sort(a);return a end
function S.categories() return names(db().gearCategories) end
function S.assigned(e) return names(e.guid and db().gearAssignments[e.guid]) end
function S.setAssignment(e,n,on)
 if not e.guid or not db().gearCategories[n] then return false end
 local d=db();local t=d.gearAssignments[e.guid] or {};d.gearAssignments[e.guid]=t;t[n]=on and true or nil
 if not next(t) then d.gearAssignments[e.guid]=nil end
 if on then d.vendorApproved[e.guid]=nil;d.assignmentItems[e.guid]={name=e.name,id=e.id,link=e.link} end;return true
end
function S.create(n) if n=='' or #n>64 or db().gearCategories[n] then return false end;db().gearCategories[n]=true;return true end
function S.rename(old,new)
 if not db().gearCategories[old] or not S.create(new) then return false end
 for _,t in pairs(db().gearAssignments) do if t[old] then t[new]=true;t[old]=nil end end;db().gearCategories[old]=nil;return true
end
function S.delete(n) if not db().gearCategories[n] then return false end;db().gearCategories[n]=nil;for g,t in pairs(db().gearAssignments) do t[n]=nil;if not next(t) then db().gearAssignments[g]=nil end end;return true end
local byGUID,unresolved,setNames={},{},{}
function S.scanNative(entries)
 byGUID,unresolved,setNames={},{},{};local d=db();local api=C_EquipmentSet
 if not api then return end
 local ids=safe(api.GetEquipmentSetIDs);if type(ids)~='table' then return end
 -- WoW Forever 1.60.1 provides EquipmentManager_GetLocationData, which returns a table.
 local unpacker=EquipmentManager_UnpackLocation
 if EquipmentManager_GetLocationData then unpacker=function(v)local x=EquipmentManager_GetLocationData(v);return x.isPlayer,x.isBank,x.isBags,x.slot,x.bag end end
 if not unpacker and EquipmentManager and EquipmentManager.UnpackLocation then unpacker=function(v)return EquipmentManager:UnpackLocation(v)end end
 local fresh={}
 for _,id in ipairs(ids) do
  local n=safe(api.GetEquipmentSetInfo,id);if type(n)=='string' then
   setNames[#setNames+1]=n;local items=safe(api.GetItemIDs,id) or {};local locs=safe(api.GetItemLocations,id) or {};local old=d.nativeSetCache[id] or {};fresh[id]={}
   for slot,iid in pairs(items) do if type(iid)=='number' and iid>0 then
    local packed=locs[slot];local player,bank,bags,pos,bag
    if type(packed)=='number' and packed>1 then player,bank,bags,pos,bag=safe(unpacker,packed) end
    local found
    for _,e in ipairs(entries) do if e.id==iid and e.guid then
     if bags and (player or bank) and (e.where=='Bag' or e.where=='Bank') and e.slot==tostring(bag)..':'..tostring(pos) then found=e.guid;break
     elseif player and not bank and not bags and e.where=='Equipped' and e.slot==pos then found=e.guid;break end
    end end
    -- Preserve only previously verified bank GUIDs when the bank is closed; never guess from item ID.
    if not found and not A.inventoryAPI.bankOpen() and (packed==nil or packed==-1) and old[slot] and old[slot].id==iid then
     for _,e in ipairs(entries) do if e.where=='Bank' and e.guid==old[slot].guid then found=e.guid;break end end
    end
    if found then byGUID[found]=byGUID[found] or {};byGUID[found][n]=true;fresh[id][slot]={id=iid,guid=found}
    else unresolved[iid]=unresolved[iid] or {};unresolved[iid][n]=true end
   end end
  end
 end
 d.nativeSetCache=fresh;table.sort(setNames)
end
function S.saved(e) return names(e.guid and byGUID[e.guid]) end
function S.possible(e) return names(e.id and unresolved[e.id]) end
function S.nativeNames() return setNames end
-- Recommendations are advisory; no assignment occurs automatically.
local reviewed={
 ['rubidium hammer']={'Bear - Defensive'},['headspike']={'Bear - Defensive'},['scarlet bonebreaker']={'Bear - General'},['impervious giant']={'Bear - Offensive','Bear - AoE','Cat - DPS'},['knucklebound thimble']={'Bear - Defensive'},['mark of resolution']={'Bear - Defensive','Bear - AoE','PvP - Feral'},['cleansed vilebranch medallion']={'Bear - Offensive','Bear - AoE','Cat - DPS'},['grizzled pelt']={'Cat - DPS','Bear - Avoidance'},['shadowcraft pants']={'Cat - DPS','Bear - Offensive','Bear - AoE'},['warstrife leggings']={'Bear - Defensive','Bear - General'},["mixologist's tunic"]={'Bear - General','Bear - Defensive'},['medal of valor']={'PvP - Feral','Utility'},['emblem of slamming']={'PvP - Feral','Utility'},['fiery blaze enchantment']={'Utility','Bear - AoE'},['mantle of the scarlet crusade']={'Resto - Healing'},['mantle of lost hope']={'Resto - Healing','Resto - Mana Efficiency'},["verek's collar"]={'Bear - Avoidance','Bear - Defensive'},['imperial jewel']={'Bear - Offensive','Bear - AoE','Cat - DPS'},['masons fraternity ring']={'Bear - Avoidance','Bear - Offensive','Cat - DPS'},['staghide drape']={'Bear - Avoidance','Cat - DPS','Bear - Offensive'},['resurgence rod']={'Resto - Healing','Resto - Mana Efficiency'},['spire of hakkar']={'Balance - DPS','PvP - Caster'},['moonshadow stave']={'Balance - DPS','Resto - Mana Efficiency'},['luxurious smoking jacket']={'Fire Resistance'},['coal miner boots']={'Fire Resistance','Bear - Defensive'},['heart of noxxion']={'Nature Resistance','Utility'},["smolderweb's eye"]={'Nature Resistance','Bear - General','Bear - Offensive','Cat - DPS'}
}
function S.recommend(e)
 local a={};local api=A.inventoryAPI;local r=api.resistance(e) or '';local d=db();local function add(n)if d.gearCategories[n] then a[n]=true end end
 for school in r:gmatch('(%a+) %+%d+') do if school=='All' then for _,n in ipairs({'Fire','Frost','Nature','Shadow','Arcane','Holy'}) do add(n..' Resistance') end else add(school..' Resistance') end end
 if api.utility(e) then add('Utility') end
 if api.ineligible(e) then return {} end
 local custom=reviewed[api.key(e.name)];if custom then for _,n in ipairs(custom) do add(n) end;return names(a) end
 for _,rank in ipairs(api.ranks(e)) do if rank.role=='Bear' then add('Bear - General') elseif rank.role=='Cat' then add('Cat - DPS') elseif rank.role=='Resto' then add('Resto - Healing') elseif rank.role=='Balance' then add('Balance - DPS') end end
 local v=api.statVector(e)
 if v and api.isEquipment(e) then
  if (v.ARMOR or 0)>0 and ((v.STA or 0)>0 or (v.DEFENSE or 0)>0) or (v.DEFENSE or 0)>0 then add('Bear - Defensive');add('Tank - Defensive') end
  if (v.AGI or 0)>0 or (v.DODGE or 0)>0 then add('Bear - Avoidance') end
  if (v.AP or 0)>0 or (v.HIT or 0)>0 or (v.STR or 0)>0 or (v.AGI or 0)>0 then add('Bear - Offensive');add('Cat - DPS');add('Tank - Offensive') end
  if (v.HEAL or 0)>0 then add('Resto - Healing');add('Holy - Healing');add('Healing - Throughput') end
  if (v.MP5 or 0)>0 or (v.SPI or 0)>0 then add('Resto - Mana Efficiency');add('Holy - Mana Efficiency');add('Healing - Mana Efficiency') end
  if (v.SPELL or 0)>0 then add('Balance - DPS') end
 end
 return names(a)
end
-- Explicit native snapshot only. Never overwrite existing loadouts or equip items in background.
function S.saveNative(n)
 if n=='' or not C_EquipmentSet or not C_EquipmentSet.CreateEquipmentSet then return false,'Native equipment API unavailable or name empty.' end
 if InCombatLockdown and InCombatLockdown() then return false,'Leave combat first.' end
 for _,id in ipairs(safe(C_EquipmentSet.GetEquipmentSetIDs) or {}) do if safe(C_EquipmentSet.GetEquipmentSetInfo,id)==n then return false,'Name exists; update it in Equipment Manager.' end end
 local ok,err=pcall(C_EquipmentSet.CreateEquipmentSet,n);if not ok then return false,tostring(err) end;return true,'Requested native snapshot; verify it in Equipment Manager.'
end
