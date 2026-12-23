local addonName = ...
local frame = CreateFrame("Frame")
local generation, opened, hadLoot, bypass = 0, false, false, false
local blocked = false
local function public(value)
 return not issecretvalue or not issecretvalue(value)
end
local function count()
 if type(GetNumLootItems) ~= "function" then return end
 local ok, value = pcall(GetNumLootItems)
 if ok and public(value) and type(value) == "number" then return value end
end
local function enabled()
 return MALootDB and MALootDB.enabled and not blocked
end
local function stop()
 generation = generation + 1
 opened = false
end
local function check(token)
 if token ~= generation or not opened or not enabled() or bypass or hadLoot then return end
 local n = count()
 if n == nil then return end
 if n > 0 then hadLoot = true; return end
 -- Recheck on a later frame: do not close on a transient initial empty count.
 C_Timer.After(.15, function()
  if token ~= generation or not opened or not enabled() or bypass or hadLoot then return end
  if IsShiftKeyDown and IsShiftKeyDown() then return end
  if InCombatLockdown and InCombatLockdown() then return end
  local current = count()
  if current == nil then return end
  if current > 0 then hadLoot = true; return end
  if type(CloseLoot) ~= "function" then return end
  -- Close the loot interaction itself; never replace or hide Blizzard's frame handlers.
  stop()
  local ok = pcall(CloseLoot)
  if not ok then
   blocked = true
   print("MA Loot: Empty-window closing is unavailable this session. Normal looting remains active.")
  end
 end)
end
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("LOOT_OPENED")
frame:RegisterEvent("LOOT_CLOSED")
frame:RegisterEvent("LOOT_SLOT_CHANGED")
frame:RegisterEvent("ADDON_ACTION_BLOCKED")
frame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
frame:SetScript("OnEvent", function(_, event, arg)
 if event == "ADDON_LOADED" then
  if arg ~= addonName then return end
  MALootDB = type(MALootDB) == "table" and MALootDB or {}
  if MALootDB.enabled == nil then MALootDB.enabled = true end
  SLASH_MALOOT1 = "/maloot"
  SlashCmdList.MALOOT = function(message)
   local command = (message or ""):lower():match("^%s*(.-)%s*$")
   if command == "on" then MALootDB.enabled = true
   elseif command == "off" then MALootDB.enabled = false; stop() end
   print("MA Loot: " .. (enabled() and "ON" or "OFF") .. ". /maloot on or off. Hold Shift to keep an empty window. Combat is left unchanged.")
  end
  print("|cffcfa8ffMA Loot:|r Empty loot windows close automatically outside combat. Hold Shift to keep one open. /maloot off to disable.")
 elseif event == "LOOT_OPENED" then
  stop(); opened = true; hadLoot = false
  bypass = IsShiftKeyDown and IsShiftKeyDown() or false
  check(generation)
 elseif event == "LOOT_CLOSED" then stop()
 elseif event == "LOOT_SLOT_CHANGED" then
  if opened then local n=count(); if n and n>0 then hadLoot=true end end
 elseif arg == addonName then
  blocked = true; stop()
  print("MA Loot: The client blocked closing an empty window; disabled for this session.")
 end
end)
