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
 events:RegisterEvent("MAP_EXPLORATION_UPDATED")
 events:RegisterEvent("PLAYER_REGEN_DISABLED")
 events:SetScript("OnEvent",function(_,event)
  if event=="PLAYER_REGEN_DISABLED" then M.HideOverlay() else M.dirty=true end
 end)
 events:SetScript("OnUpdate",M.PollMap)
 SLASH_MAMAPS1="/mamaps"
 SlashCmdList.MAMAPS=function(msg)
  if msg=="refresh" then M.LoadLocations();return end
  if msg=="status" then
   print("|cffcfa8ffMA Maps 0.1.11:|r "..M.status)
   if M.pauseReason or not M.root or not M.root:IsShown() then
    print("MA Maps: "..(M.pauseReason or "waiting for the world map"))
    if M.lastView then print("MA Maps: Last view - "..M.lastView) end
   elseif M.lastView then print("MA Maps: "..M.lastView)
   end
   if M.lastError then print("MA Maps: "..M.lastError) end
  else M.TogglePanel() end
 end
 C_Timer.After(2,function()
  local ok,err=pcall(M.LoadLocations)
  if not ok then M.status="Unable to read services. /mamaps status for details.";M.lastError=tostring(err);M.Refresh() end
 end)
 if not M.db.welcomed then
  print("|cffcfa8ffMA Maps:|r Welcome! Open your map and click |cffffd675MA Maps|r to choose locations and reveal settings. You can also type |cffffd675/mamaps|r.")
  M.db.welcomed=true
 end
end
events:SetScript("OnEvent",install)
