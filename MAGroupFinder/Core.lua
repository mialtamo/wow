local _, MA = ...
MA.version = "0.1.0"
local hookedTooltip, hookedEntry = false, false
local function enabled()
  return not MAGroupFinderDB or MAGroupFinderDB.enabled ~= false
end
local function read(method, ...)
  local fn = C_LFGList and C_LFGList[method]
  if type(fn) ~= "function" then return nil end
  local ok, value = pcall(fn, ...)
  if ok and type(value) == "table" then return value end
end
function MA.Details(info)
  info = info or {}
  local class = info.className or (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[info.classFilename])
  if type(class) ~= "string" or class == "" then class = "Class unknown" end
  local level = type(info.level) == "number" and info.level > 0 and tostring(info.level) or "?"
  return class .. "  |  " .. (LEVEL_ABBR or "Lvl") .. " " .. level
end
function MA.EnhanceTooltip(tooltip, resultID)
  if not enabled() or not tooltip or not tooltip.memberPool then return end
  local result = read("GetSearchResultInfo", resultID)
  if not result then return end
  local leader = read("GetSearchResultLeaderInfo", resultID)
  local byName = {}
  for i = 1, math.min(tonumber(result.numMembers) or 0, 40) do
    local member = read("GetSearchResultPlayerInfo", resultID, i)
    if member and member.name then byName[member.name] = member end
  end
  local extraWidth = 0
  local function enhance(row, info)
    if not row or not row.Level or not row:IsShown() then return end
    local oldWidth = row.Level:GetStringWidth()
    row.Level:SetText(MA.Details(info))
    local color = info and RAID_CLASS_COLORS and RAID_CLASS_COLORS[info.classFilename]
    row.Level:SetTextColor(color and color.r or .8, color and color.g or .8, color and color.b or .8)
    extraWidth = math.max(extraWidth, row.Level:GetStringWidth() - oldWidth)
  end
  enhance(tooltip.Leader, leader)
  for row in tooltip.memberPool:EnumerateActive() do
    -- Pools do not guarantee acquisition order; match the native member name.
    enhance(row, byName[row.Name:GetText()])
  end
  tooltip:SetWidth(tooltip:GetWidth() + extraWidth + 8)
  tooltip:SetClampedToScreen(true)
end
function MA.EnhanceEntry(entry)
  if not entry then return end
  if not enabled() then
    if entry.MALeaderDetails then entry.MALeaderDetails:Hide() end
    return
  end
  local result = read("GetSearchResultInfo", entry.resultID)
  if not result or not entry.PlaystyleLabel then
    if entry.MALeaderDetails then entry.MALeaderDetails:Hide() end
    return
  end
  if not entry.MALeaderDetails then
    local label = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("BOTTOMRIGHT", entry, "BOTTOMRIGHT", -14, 9)
    label:SetJustifyH("RIGHT");label:SetMaxLines(1)
    entry.MALeaderDetails = label
  end
  local label = entry.MALeaderDetails
  -- Reserve the left side for the native playstyle label.
  label:SetWidth(math.max(60, math.min(220, entry:GetWidth() - entry.PlaystyleLabel:GetStringWidth() - 45)))
  label:SetText("Leader: " .. MA.Details(read("GetSearchResultLeaderInfo", entry.resultID)))
  label:SetTextColor(.93, .82, .55)
  label:SetAlpha(result.isDelisted and .5 or 1)
  label:Show()
end
function MA.Install()
  if type(hooksecurefunc) ~= "function" then return end
  if not hookedTooltip and type(LFGBrowseSearchEntryTooltip_UpdateAndShow) == "function" then
    hooksecurefunc("LFGBrowseSearchEntryTooltip_UpdateAndShow", MA.EnhanceTooltip)
    hookedTooltip = true
  end
  if not hookedEntry and type(LFGBrowseSearchEntry_Update) == "function" then
    hooksecurefunc("LFGBrowseSearchEntry_Update", MA.EnhanceEntry)
    hookedEntry = true
  end
end
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
  MAGroupFinderDB = MAGroupFinderDB or {}
  MA.Install()
end)
SLASH_MAGROUPFINDER1 = "/malfg"
SlashCmdList.MAGROUPFINDER = function(message)
  MAGroupFinderDB = MAGroupFinderDB or {}
  message = (message or ""):lower():match("^%s*(.-)%s*$")
  if message == "on" or message == "off" then
    MAGroupFinderDB.enabled = message == "on"
    print("MA Group Finder: " .. (enabled() and "enabled" or "disabled") .. ". Reopen Looking for Group to refresh its labels.")
  else
    MA.Install()
    print("MA Group Finder " .. MA.version .. ": " .. (enabled() and "enabled" or "disabled") .. ". Open Looking for Group and hover a listing for member classes and levels. /malfg on or off.")
    if not hookedTooltip then print("MA Group Finder: waiting for Blizzard's group browser to load.") end
  end
end
MA.Install()
