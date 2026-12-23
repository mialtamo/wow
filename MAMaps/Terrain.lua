local _,M=...
-- Use the companion's registered command interface; its renderer and data remain upstream.
function M.TerrainAddon()
 if not LibStub then return end
 local ace=LibStub("AceAddon-3.0",true)
 return ace and ace:GetAddon("HighFidelityWorldMap",true)
end
function M.TerrainCommand(command)
 if not M.MapReady(WorldMapFrame) then return false end
 local addon=M.TerrainAddon()
 if not addon or not addon.OnChatCommand then
  print("MA Maps: Enable High Fidelity World Map in AddOns for detailed terrain.");return
 end
 local ok,err=pcall(addon.OnChatCommand,addon,command)
 if not ok then
  M.lastError="Terrain command: "..tostring(err)
  print("MA Maps: Terrain setup could not finish. /mamaps status shows details.")
  return false
 end
 M.Refresh()
 return true
end
function M.InitTerrain()
 if not M.db or not M.MapReady(WorldMapFrame) or not M.TerrainAddon() then return end
 if not M.db.terrainSetup then
  if not M.TerrainCommand("on") then return end
  if M.db.reveal and not M.TerrainCommand("fog off") then return end
  M.db.terrainSetup=true
 end
end

-- Run after the native canvas finishes opening, never on a login timer.
function M.QueueTerrainSetup()
 if not M.db or M.db.terrainSetup or M.terrainSetupQueued or not M.MapReady(WorldMapFrame) then return end
 M.terrainSetupQueued=true
 C_Timer.After(0,function()
  -- Recheck visibility and lockdown after the deferred call.
  M.InitTerrain()
  M.terrainSetupQueued=false
 end)
end
