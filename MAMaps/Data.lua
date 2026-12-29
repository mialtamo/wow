local _, M = ...
M.categories = {
 {key="questMap", name="Fill missing quest markers", icon="INV_Misc_Map_01", color={1,.83,.13}, default=true},
 {key="flight", name="Flight masters", icon="Ability_Mount_Gryphon_01", color={.3,.8,1}, flags={"FLIGHT_MASTER"}, default=true},
 {key="inn", name="Inns / hearthstones", icon="INV_Misc_Rune_01", color={1,.82,.35}, flags={"INNKEEPER"}, default=true},
 {key="travel", name="Docks / zeppelins / lifts", color={.2,.85,.9}, default=true},
 {key="portal", name="Portals / world connections", icon="Spell_Arcane_TeleportStormWind", color={.75,.5,1}, default=true},
 {key="trainer", name="Class / profession trainers", icon="INV_Misc_Book_09", color={.8,.55,1}, flags={"TRAINER"}, default=true},
 {key="bank", name="Banks", icon="INV_Misc_Coin_02", color={1,.8,.25}, flags={"BANKER"}, default=true},
 {key="auction", name="Auction houses", icon="INV_Hammer_20", color={1,.65,.3}, flags={"AUCTIONEER"}, default=true},
 {key="repair", name="Repairs", icon="Trade_BlackSmithing", color={.8,.85,.9}, flags={"REPAIR"}, default=true},
 {key="stable", name="Pet stables", icon="Ability_Hunter_BeastTaming", color={.5,.85,.4}, flags={"STABLEMASTER"}, default=true},
 {key="dungeon", name="Dungeon / raid entrances", icon="Spell_Shadow_SoulGem", color={1,.4,.35}, default=true},
 {key="vendor", name="Vendors / supplies", icon="INV_Misc_Coin_01", color={.9,.85,.55}, flags={"VENDOR"}, default=true},
 {key="spirit", name="Spirit healers", icon="Spell_Holy_GuardianSpirit", color={.65,.8,1}, flags={"SPIRIT_HEALER","SPIRIT_GUIDE"}, default=false},
 {key="special", name="Guild / PvP / appearance", icon="INV_Misc_Tournaments_Banner_Human", color={1,.55,.7}, flags={"PETITIONER","TABARD_DESIGNER","BATTLEMASTER","BARBER","TRANSMOGRIFIER"}, default=false},
 {key="quest", name="Quest givers (all levels)", icon="INV_Misc_Note_01", color={1,.9,.2}, flags={"QUEST_GIVER"}, default=false},
}
M.categoryByKey = {}
for _,c in ipairs(M.categories) do M.categoryByKey[c.key]=c end
M.records = {}
M.status = "Loading location database..."

-- Exterior entrances in Forever map coordinates. Keep this list independent
-- of the asynchronous NPC index. See CREDITS.md for the coordinate sources.
M.entrances={}
local bundledNames={}
local function entrance(name,map,x,y,detail)
 bundledNames[name]=true
 M.entrances[#M.entrances+1]={name=name,category="dungeon",uiMapID=map,
  x=x/100,y=y/100,detail=detail or "Dungeon entrance"}
end
entrance("The Deadmines",1436,42.5,71.7)
entrance("The Stockade",1453,52.41,70.01)
entrance("Shadowfang Keep",1421,44.8,67.8)
entrance("Gnomeregan",1426,24.3,39.8)
entrance("Scarlet Monastery",1420,82.6,33.8,"Graveyard, Library, Armory and Cathedral")
entrance("Uldaman",1418,44.6,12.1,"Main entrance")
entrance("Uldaman",1418,65.2,43.5,"Rear entrance")
entrance("The Temple of Atal'Hakkar",1435,69.9,53.5,"Sunken Temple entrance")
entrance("Blackrock Depths",1427,27.55,72.38)
entrance("Blackrock Spire",1428,36.54,25.44,"Lower and Upper Blackrock Spire")
entrance("Scholomance",1422,69.7,73.2)
entrance("Stratholme",1423,26.52,10.36,"Main gate")
entrance("Stratholme",1423,41.45,17.74,"Service gate")
entrance("Ragefire Chasm",1454,52.6,49)
entrance("Wailing Caverns",1413,46,36.5)
entrance("Blackfathom Deeps",1440,14.5,14.2)
entrance("Razorfen Kraul",1413,42.9,90.2)
entrance("Razorfen Downs",1413,49,93.9)
entrance("Zul'Farrak",1446,38.7,20.1)
entrance("Maraudon",1443,29.1,62.5)
entrance("Dire Maul",1444,64.8,30.2,"East entrance")
entrance("Dire Maul",1444,60.3,30.2,"West entrance")
entrance("Dire Maul",1444,62.5,24.9,"North entrance")
entrance("The Hall of Thanes",1455,27.63,47.83)
entrance("Ruins of Lordaeron",1420,63.4,67.4)
entrance("Excavation Site: Wetlands",1437,47.79,56.16)
entrance("City of Dalaran",1416,8.46,59.21)
entrance("The Drowned City",1434,21.24,27.81)
entrance("Krol'dok Stronghold",2548,37.45,37.3)
entrance("Alcaz Prison",1445,75.27,14.09)
entrance("Blackmaw Hold",1447,38.58,33.22)
entrance("The Shaper's Terrace",1449,48,6.03)
entrance("The Barrow Deeps",1452,49.62,47.39,"Winterspring raid entrance")
entrance("The Barrow Deeps",2482,68.7,62.5,"Mount Hyjal raid entrance")
entrance("Hyjal Summit",2482,85.32,33.02,"Raid entrance")
entrance("Onyxia's Lair",1445,52.3,76.14,"Raid entrance")
entrance("Molten Core",1427,31.9,94.94,"Raid entrance")
entrance("Blackwing Lair",1428,29.4,38.3,"Blackrock Mountain raid access")
entrance("Zul'Gurub",1434,53.89,17.6,"Raid entrance")
entrance("Temple of Ahn'Qiraj",1451,15.28,97.81,"Raid entrance")
entrance("Ruins of Ahn'Qiraj",1451,29.54,99.5,"Raid entrance")
entrance("Naxxramas",1423,34.25,19.45,"Raid entrance")

function M.Classify(flags, enum)
 local found={}
 for _,c in ipairs(M.categories) do
  for _,key in ipairs(c.flags or {}) do
   local flag=enum[key]
   if flag and flag>0 and bit.band(flags,flag)~=0 then found[c.key]=true; break end
  end
 end
 -- A repairer/innkeeper is already identifiable; avoid a second generic vendor badge.
 if found.repair or found.inn or found.trainer then found.vendor=nil end
 return found
end

function M.FactionAllowed(faction)
 if M.db.allFactions or not faction or faction=="AH" or faction=="Neutral" then return true end
 local mine=UnitFactionGroup("player")
 return faction==mine or faction==(mine=="Alliance" and "A" or "H")
end

function M.Matches(record)
 if not M.FactionAllowed(record.faction) then return false end
 local search=(M.search or ""):lower()
 if search~="" and not (record.name.." "..(record.detail or "").." "..M.categoryByKey[record.category].name.." "..((M.vendorSearch or {})[record.npcID] or "")):lower():find(search,1,true) then return false end
 return M.db.categories[record.category] == true
end

local function decode(value)
 if type(value)=="table" then return value end
 if type(value)~="string" or not loadstring then return {} end
 local fn=loadstring(value)
 if not fn then return {} end
 local ok,t=pcall(fn)
 return ok and type(t)=="table" and t or {}
end

function M.ResolveArea(area, maps, overrides, parents, parentOverrides)
 local seen={}
 while area and not seen[area] do
  seen[area]=true
  local id=overrides[area]
  if id==nil then id=maps[area] end
  if id~=nil then return id>0 and id or nil end
  area=parentOverrides[area] or parents[area]
 end
end

local revision=0
local warned
local subscribed
local function database()
 if GetLibQuestieDB then
  local ok,lib=pcall(GetLibQuestieDB,7,"MAMaps")
  if ok and lib then return lib end
 end
 return LibQuestieDB
end

-- Never publish a partial atlas, or let an older refresh mix its NPCs
-- into a later build. Add-on loads also wake the index after retries end.
local function build(lib,token)
 if not (lib and lib.Npc and lib.Npc.GetAllIds and lib.Npc.Get and lib.Support and lib.Enum and lib.Enum.npcFlags) then
  return false,"Enable QuestieDB on this character for services and all-level quest givers."
 end
 if subscribed~=lib and lib.RegisterCorrectionsChangedCallback then
  lib.RegisterCorrectionsChangedCallback("MAMaps",function(changed)
   if changed.Npc then M.QueueLocations() end
  end)
  subscribed=lib
 end
 local ok,z=pcall(lib.Support.Get,"ZoneDB")
 if not ok or not z or not z.private then return false,"Waiting for QuestieDB zone data." end
 local p=z.private
 local maps,overrides=decode(p.areaIdToUiMapId),decode(p.areaIdToUiMapIdOverride)
 local parents,parentOverrides=decode(p.subZoneToParentZone),decode(p.subZoneToParentZoneOverride)
 local ids=lib.Npc.GetAllIds()
 if not (next(maps) or next(overrides)) or type(ids)~="table" or #ids==0 then
  return false,"Waiting for QuestieDB locations."
 end
 local function mapFor(area) return M.ResolveArea(area,maps,overrides,parents,parentOverrides) end
 local records,seen={},{}
 local function add(r)
  if not r.uiMapID or not r.x or not r.y or r.x<=0 or r.y<=0 or r.x>1 or r.y>1 then return end
  local key=string.format("%s:%s:%s:%.4f:%.4f",r.category,r.npcID or r.name,r.uiMapID,r.x,r.y)
  if seen[key] then return end
  seen[key]=true
  records[#records+1]=r
 end
 -- The provider also lists non-dungeon travel and PvP destinations.
 for area,d in pairs(decode(p.dungeons)) do
  if overrides[area]~=0 and type(d)=="table" and type(d[1])=="string"
     and not bundledNames[d[1]] and type(d[4])=="table" then
   for _,where in ipairs(d[4]) do
    if type(where)=="table" and type(where[2])=="number" and type(where[3])=="number" then
     add({name=d[1],detail="Dungeon / raid entrance",category="dungeon",uiMapID=mapFor(where[1]),x=where[2]/100,y=where[3]/100})
    end
   end
  end
 end
 local npc=lib.Npc
 local index=1
 local function step()
  if token~=revision then return end
  if InCombatLockdown and InCombatLockdown() then C_Timer.After(1,step); return end
  local last=math.min(index+99,#ids)
  for i=index,last do
   local id=ids[i]
   local flags=npc.Get(id,"npcFlags")
   local title=npc.Get(id,"subName")
   local categories=M.Classify(type(flags)=="number" and flags or 0,lib.Enum.npcFlags)
   if not categories.quest then
    local starts=npc.Get(id,"questStarts")
    if type(starts)=="table" and next(starts) then categories.quest=true end
   end
   if next(categories) or type(title)=="string" then
    -- Some provider records have service titles but no function flags.
    local lower=type(title)=="string" and title:lower() or ""
    if lower:find("trainer",1,true) then categories.trainer=true end
    if lower:find("stable master",1,true) or lower:find("stablemaster",1,true) then categories.stable=true end
    if next(categories) then
     local name=npc.Get(id,"name")
     local faction=npc.Get(id,"friendlyToFaction")
     if name then
      for area,spawns in pairs(npc.Get(id,"spawns") or {}) do
       local map=mapFor(area)
       if map then for _,pos in ipairs(spawns) do
        for category in pairs(categories) do
         add({npcID=id,name=name,detail=type(title)=="string" and title or M.categoryByKey[category].name,faction=faction,category=category,uiMapID=map,x=pos[1]/100,y=pos[2]/100})
        end
       end end
      end
     end
    end
   end
  end
  index=last+1
  if index<=#ids then
   M.status=string.format("Indexing services: %d%%",math.floor(last/#ids*100))
   C_Timer.After(.02,function() local success,err=pcall(step); if not success then M.status="Service index error; see /mamaps status."; M.lastError=tostring(err); M.Refresh() end end)
  else
   M.records=records
   M.status=string.format("%d service / entrance locations indexed",#M.records)
   if M.provider then M.provider.cachedRecords=nil end
   M.Refresh()
   if M.LoadVendorStock then M.LoadVendorStock(lib,token) end
  end
 end
 step()
 return true
end

local queued
function M.QueueLocations()
 if queued then return end
 queued=true
 C_Timer.After(.5,function()
  if queued then M.LoadLocations() end
 end)
end

function M.LoadLocations()
 queued=nil
 revision=revision+1
 local token=revision
 local delays={1,2,4,8}
 M.lastError=nil
 local function attempt(i)
  if token~=revision then return end
  if InCombatLockdown and InCombatLockdown() then C_Timer.After(1,function()attempt(i)end);return end
  local ok,ready,message=pcall(function()return build(database(),token)end)
  if ok and ready then return end
  if delays[i] then
   C_Timer.After(delays[i],function()attempt(i+1)end)
  else
   M.status=message or "Service index error. Check /mamaps status."
   if not ok then M.lastError=tostring(ready) end
   if not warned and message and M.db.categories.quest then
    print("|cffcfa8ffMA Maps:|r "..message)
    warned=true
   end
   M.Refresh()
  end
 end
 attempt(1)
end

-- Parent rectangles also work on overview maps where world coordinates
-- may resolve back to a zone or to a different continent.
local function onAncestorMap(id,x,y,target)
 if not C_Map.GetMapRectOnMap then return end
 for depth=1,8 do
  local info=C_Map.GetMapInfo(id)
  local parent=info and info.parentMapID
  if not parent or parent==0 or parent==id then return end
  local x1,x2,y1,y2=C_Map.GetMapRectOnMap(id,parent)
  if not x1 or not x2 or not y1 or not y2 or x1==x2 or y1==y2 then return end
  x,y=x1+x*(x2-x1),y1+y*(y2-y1)
  if parent==target then
   if x>=0 and x<=1 and y>=0 and y<=1 then return x,y end
   return
  end
  id=parent
 end
end

function M.Project(record,mapID,broad)
 if record.uiMapID==mapID then return record.x,record.y end
 if broad and record.category=="dungeon" and record.uiMapID then
  local ok,x,y=pcall(onAncestorMap,record.uiMapID,record.x,record.y,mapID)
  if ok and x then return x,y end
 end
 local continent,world
 if record.uiMapID then
  continent,world=C_Map.GetWorldPosFromMapPos(record.uiMapID,CreateVector2D(record.x,record.y))
 else continent,world=record.map,CreateVector2D(record.x,record.y) end
 if continent==nil or not world then return end
 local id,pos=C_Map.GetMapPosFromWorldPos(continent,world,mapID)
 if id~=mapID or not pos then return end
 local x,y=pos:GetXY()
 if x>=0 and x<=1 and y>=0 and y<=1 then return x,y end
end

-- Reverse the provider's item -> vendor relationship in small batches.
-- This describes known inventory, not live stock, price or availability.
function M.LoadVendorStock(lib,token)
 M.vendorItems={};M.vendorSearch={}
 if not (lib.Item and lib.Item.GetAllIds) then return end
 local items=lib.Item;local ids=items.GetAllIds();local index=1
 local function step()
  if token and token~=revision then return end
  if InCombatLockdown and InCombatLockdown() then C_Timer.After(1,step);return end
  local last=math.min(index+99,#ids)
  for i=index,last do
   local id=ids[i];local vendors=items.Get(id,"vendors")
   if type(vendors)=="table" and next(vendors) then
    local name=items.Get(id,"name")
    if type(name)=="string" then for _,npcID in ipairs(vendors) do
     local list=M.vendorItems[npcID] or {};M.vendorItems[npcID]=list
     list[#list+1]={id=id,name=name}
    end end
   end
  end
  index=last+1
  if index<=#ids then C_Timer.After(.02,function()
   local ok,err=pcall(step);if not ok then M.lastError=tostring(err);M.status="Vendor stock index failed; /mamaps status";M.Refresh() end
  end) else
   local count=0
   for id,list in pairs(M.vendorItems) do
    table.sort(list,function(a,b)return a.name<b.name end)
    local names={};for _,item in ipairs(list) do names[#names+1]=item.name end
    M.vendorSearch[id]=table.concat(names," "):lower();count=count+1
   end
   M.status=string.format("%d locations; stock listed for %d vendors",#M.records,count)
   M.Refresh()
  end
 end
 step()
end

function M.EntranceLocation(record)
 local info=C_Map.GetMapInfo(record.uiMapID)
 return string.format("%s  ·  %.1f, %.1f",info and info.name or "Entrance",record.x*100,record.y*100)
end

function M.ServiceTooltip(record,owner)
 GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
 GameTooltip:AddLine(record.name,1,.84,.4)
 GameTooltip:AddLine(record.detail or M.categoryByKey[record.category].name,.85,.75,1)
 if record.category=="dungeon" then GameTooltip:AddLine(M.EntranceLocation(record),1,.9,.55) end
 local stock=(M.vendorItems or {})[record.npcID]
 if stock and #stock>0 then
  GameTooltip:AddLine("Known items sold ("..#stock..")",1,.85,.4)
  for i=1,math.min(12,#stock) do GameTooltip:AddLine(stock[i].name,1,1,1) end
  if #stock>12 then GameTooltip:AddLine("Click for the full inventory list",.4,1,.8) end
  GameTooltip:AddLine("Database inventory; stock and availability may vary.",.65,.65,.7,true)
 elseif record.category=="vendor" or record.category=="repair" or record.category=="inn" then
  GameTooltip:AddLine("Inventory not recorded in the location database.",.65,.65,.7,true)
 end
 GameTooltip:AddLine("Click for details and waypoint",.4,1,.8)
 GameTooltip:Show()
end
