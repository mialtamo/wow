local _,M=...
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
local function install()
 events:UnregisterEvent("PLAYER_LOGIN")
 MAMapsDB=type(MAMapsDB)=="table" and MAMapsDB or {}
 M.db=MAMapsDB
 if M.db.reveal==nil then M.db.reveal=true end
 if M.db.tint==nil then M.db.tint=true end
 M.db.pinSize=({[16]=true,[20]=true,[24]=true,[30]=true})[M.db.pinSize] and M.db.pinSize or 20
 if not M.db.smallPinsMigration then
  if M.db.pinSize==24 then M.db.pinSize=20 end
  M.db.smallPinsMigration=true
 end
 M.db.categories=type(M.db.categories)=="table" and M.db.categories or {}
 for _,c in ipairs(M.categories) do if M.db.categories[c.key]==nil then M.db.categories[c.key]=c.default end end
 for _,event in ipairs({"MAP_EXPLORATION_UPDATED","PLAYER_REGEN_DISABLED","ADDON_LOADED",
   "PLAYER_ENTERING_WORLD","QUEST_LOG_UPDATE","QUEST_POI_UPDATE","QUESTLINE_UPDATE","PLAYER_LEVEL_UP"}) do
  pcall(events.RegisterEvent,events,event)
 end
 events:SetScript("OnEvent",function(_,event,name)
  if event=="PLAYER_REGEN_DISABLED" then M.HideOverlay()
  elseif event=="ADDON_LOADED" then
   if name=="Questie" or name=="QuestieDB" then M.QueueLocations();M.questDirty=true end
  elseif event=="MAP_EXPLORATION_UPDATED" then M.dirty=true
  else
   M.questDirty=true
   if event=="PLAYER_ENTERING_WORLD" then M.dirty=true end
  end
 end)
 events:SetScript("OnUpdate",M.PollMap)
 SLASH_MAMAPS1="/mamaps"
 SlashCmdList.MAMAPS=function(msg)
  if msg=="refresh" then M.questDirty=true;M.LoadLocations();M.Refresh();return end
  if msg=="status" then
   print("|cffcfa8ffMA Maps 0.1.14:|r "..M.status)
   local function state(flag)return flag and "on" or "off" end
   local profile=Questie and Questie.db and Questie.db.profile
   local icons=profile and state(profile.enabled and profile.enableMapIcons) or "not loaded"
   local db=(GetLibQuestieDB or LibQuestieDB) and "loaded" or "not loaded"
   print("MA Maps: Questie icons "..icons..", QuestieDB "..db..", all-level quest givers "..state(M.db.categories.quest)..".")
   if profile and (profile.enableAvailable==false or profile.showAvailableQuests==false) then
    print("MA Maps: Questie is filtering available quests.")
   end
   if M.root and M.root:IsShown() then
    print(string.format("MA Maps: Quest fallback %s. Map points from WoW %d, shown by MA %d.",
      state(M.db.categories.questMap),#(M.provider.questPoints or {}),M.questFallback or 0))
   end
   if M.pauseReason or not M.root or not M.root:IsShown() then
    print("MA Maps: "..(M.pauseReason or "waiting for the world map"))
    if M.lastView then print("MA Maps: Last view - "..M.lastView) end
   elseif M.lastView then print("MA Maps: "..M.lastView)
   end
   if M.lastError then print("MA Maps: "..M.lastError) end
  else M.TogglePanel() end
 end
 M.QueueLocations()
 if not M.db.welcomed then
  print("|cffcfa8ffMA Maps:|r Welcome! Open your map and click |cffffd675MA Maps|r to choose locations and reveal settings. You can also type |cffffd675/mamaps|r.")
  M.db.welcomed=true
 end
end
events:SetScript("OnEvent",install)
