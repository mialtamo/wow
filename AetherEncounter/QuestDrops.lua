local _,NS=...
local cache,expires={},0
local diagnostics="not scanned"
local function public(v)if issecretvalue and issecretvalue(v)then return nil end;return v end
local function read(fn,...)if type(fn)~="function"then return nil end;local ok,v=pcall(fn,...);if ok then return public(v)end end
local function tableOK(v)return type(v)=="table" and not (issecrettable and issecrettable(v))end
local function rebuild()
 cache={};expires=GetTime()+3
 diagnostics="quest API unavailable"
 if not C_QuestLog then return end
 local db=QuestieLoader and read(QuestieLoader.ImportModule,QuestieLoader,"QuestieDB")
 if (not db or not db.QueryQuestSingle) and LibQuestieDB and LibQuestieDB.Quest and LibQuestieDB.Item then
  db={QueryQuestSingle=LibQuestieDB.Quest.Get,QueryItemSingle=LibQuestieDB.Item.Get}
 end
 diagnostics="quest database not loaded"
 if not db or not db.QueryQuestSingle or not db.QueryItemSingle then return end
 local quests,itemRows,matches=0,0,0
 local count=read(C_QuestLog.GetNumQuestLogEntries) or 0
 for index=1,count do
  local info=read(C_QuestLog.GetInfo,index)
  if tableOK(info) then
   local questID=public(info.questID)
   if type(questID)=="number" and questID>0 and public(info.isHeader)~=true then
    quests=quests+1
    local raw=read(db.QueryQuestSingle,questID,"objectives")
    local items=tableOK(raw) and raw[3]
    local objectives=read(C_QuestLog.GetQuestObjectives,questID)
    if tableOK(items) and tableOK(objectives) then
     for _,entry in pairs(items)do
      itemRows=itemRows+1
      local itemID=tableOK(entry) and public(entry[1])
      local name=itemID and read(db.QueryItemSingle,itemID,"name")
      local drops=itemID and read(db.QueryItemSingle,itemID,"npcDrops")
      if type(name)=="string" and tableOK(drops) then
       for _,objective in ipairs(objectives)do
        if tableOK(objective)then
         local text=public(objective.text);local have=public(objective.numFulfilled);local need=public(objective.numRequired)
         local kind=public(objective.type);local finished=public(objective.finished)
         -- Match the actual item name, never a creature-name guess or a shared row index.
         local objectiveID=public(objective.objectID)
         local clean=type(text)=="string" and text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") or ""
         clean=clean:gsub("^%s*%d+%s*/%s*%d+%s*[:%-]?%s*",""):gsub("%s+%d+%s*/%s*%d+%s*$",""):gsub("^%s+",""):gsub("%s+$","")
         local named=clean:sub(1,#name)==name and (clean==name or clean:sub(#name+1):match("^%s*:"))
         if kind=="item" and (objectiveID==itemID or named) and type(have)=="number" and type(need)=="number" and need>0 and have<need and finished~=true then
          matches=matches+1
          local line=name..": "..have.."/"..need
          for _,npcID in pairs(drops)do
           if type(npcID)=="number" then cache[npcID]=cache[npcID] or {};cache[npcID][line]=true end
          end
         end
        end
       end
      end
     end
    end
   end
  end
 end
 diagnostics="quests="..quests.."; item rows="..itemRows.."; unfinished matches="..matches
end
function NS.QuestDropText(unit)
 if GetTime()>=expires then rebuild() end
 local guid=read(UnitGUID,unit)
 if type(guid)~="string" then return nil end
 local kind,_,_,_,_,id=strsplit("-",guid)
 if kind~="Creature" and kind~="Vehicle" then return nil end
 local lines=cache[tonumber(id)];if not lines then return nil end
 local out={};for line in pairs(lines)do out[#out+1]=line end;table.sort(out)
 if #out>2 then return out[1].." | +"..(#out-1).." objectives" end
 return table.concat(out,"\n")
end
function NS.NativeQuestDropText(unit)
 local data=read(C_TooltipInfo and C_TooltipInfo.GetUnit,unit)
 local types=Enum and Enum.TooltipDataLineType
 if not tableOK(data) or not types or not tableOK(data.lines) then return false end
 local mine=true
 for _,line in ipairs(data.lines)do
  if tableOK(line) then
   local kind=public(line.type)
   if kind==types.QuestTitle then mine=true
   elseif types.QuestPlayer and kind==types.QuestPlayer then
    -- Do not present another party member's objective as your own.
    local owner=public(line.guid);local player=read(UnitGUID,"player")
    mine=type(owner)=="string" and type(player)=="string" and owner==player
   elseif kind==types.QuestObjective and mine then
    local have=public(line.numFulfilled);local need=public(line.numRequired)
    -- Native quest text can be display-only in Forever. Pass it directly to
    -- FontString:SetText; never compare, concatenate or parse restricted text.
    local value=line.leftText
    local completed=public(line.finished)==true or (type(have)=="number" and type(need)=="number" and need>0 and have>=need)
    if not completed and type(value)=="string" then
     if issecretvalue and issecretvalue(value) then return true,value end
     if value~="" then return true,value end
    end
   end
  end
 end
 return false
end
function NS.QuestDropDiagnostic(unit)
 local guid=read(UnitGUID,unit);local value=NS.QuestDropText(unit);local native,text=NS.NativeQuestDropText(unit)
 local entries=0;for _ in pairs(cache)do entries=entries+1 end
 return "Quest drops 0.3.140: "..diagnostics.."; creature identity="..(type(guid)=="string" and "available" or "restricted/unavailable").."; matched NPCs="..entries.."; database line="..tostring(value).."; native line="..(native and (public(text) or "display-only objective available") or "unavailable")
end
function NS.UpdateQuestDropText(p,host,unit,selected)
 if not host then return end
 local value=NS.QuestDropText(unit)
 if not value and selected then value=NS.QuestDropText("target") end
 local available=value~=nil
 if not available and selected then available,value=NS.NativeQuestDropText("target") end
 if not available then available,value=NS.NativeQuestDropText(unit) end
 if not available then if host.maQuestText then host.maQuestText:Hide()end;return end
 local label=host.maQuestText
 if not label then
  label=host:CreateFontString(nil,"OVERLAY");label:SetFont("Fonts\\FRIZQT__.TTF",10,"OUTLINE");label:SetTextColor(1,.85,.35,1)
  label:SetShadowColor(0,0,0,1);label:SetShadowOffset(1,-1);label:SetWidth(280);label:SetJustifyH("CENTER");host.maQuestText=label
 end
 if label.SetIgnoreParentAlpha then label:SetIgnoreParentAlpha(true) end
 label:SetText(value);label:Show();NS.AnchorThreat(label,p,host)
end
local events=CreateFrame("Frame")
for _,event in ipairs({"QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN","PLAYER_ENTERING_WORLD"})do events:RegisterEvent(event)end
events:SetScript("OnEvent",function()expires=0 end)
