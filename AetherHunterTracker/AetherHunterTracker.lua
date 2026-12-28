local ADDON_NAME, Tracker = ...
Tracker = Tracker or {}
local referenceType = {}
for category, ids in pairs(Tracker.ids or {}) do
    for _, id in ipairs(ids) do referenceType[id] = category end
end
local AHT = CreateFrame("Frame", "AetherHunterTrackerFrame", UIParent)
local UPDATE_INTERVAL = 0.8
local MAX_LIVE, MAX_SITES = 40, 8
local plateUnits = {}
local scanInfo = {}

local CATEGORY_BY_NAME = {
    beast = "Beast",
    beasts = "Beast",
    animal = "Beast",
    animals = "Beast",
    humanoid = "Humanoid",
    humanoids = "Humanoid",
    human = "Humanoid",
    undead = "Undead",
    demon="Demon", demons="Demon", dragonkin="Dragonkin",
    elemental="Elemental", elementals="Elemental", giant="Giant", giants="Giant",
    hidden="Hidden",
}

local CREATURE_ID_CATEGORY = {
    [1] = "Beast",
    [2]="Dragonkin", [3]="Demon", [4]="Elemental", [5]="Giant",
    [6] = "Undead",
    [7] = "Humanoid",
}

-- Stable spell IDs make tracking detection work in every client language.
local TRACKING_SPELL_CATEGORY = {
    [19878]="Demon", [19879]="Dragonkin", [19880]="Elemental",
    [19882]="Giant", [19885]="Hidden",
    [1494] = "Beast",    -- Track Beasts
    [19883] = "Humanoid", -- Track Humanoids
    [19884] = "Undead",   -- Track Undead
}

local db
local rows = {}
local refreshElapsed = 0
local lastKey = nil
local settingsPanel

local function Public(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "table" and issecrettable and issecrettable(value) then return nil end
    return value
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return Public(a), Public(b), Public(c), Public(d) end
    return nil
end

local function IsTrue(value) return value == true or value == 1 end

local function PlateToken(plate)
    if not Public(plate) or (plate.IsForbidden and plate:IsForbidden()) then return end
    local frame = Public(plate.UnitFrame)
    return SafeCall(plate.GetUnit, plate) or Public(plate.unitToken) or Public(plate.namePlateUnitToken)
        or (frame and Public(frame.unit))
end

local function CandidateUnits()
    local units, seen = {}, {}
    local function add(unit)
        if type(unit)=="string" and not seen[unit] then seen[unit]=true;units[#units+1]=unit end
    end
    add("target"); add("mouseover"); add("focus")
    add("softenemy"); add("softfriend"); add("softinteract")
    add("pettarget"); add("targettarget"); add("focustarget")
    for unit in pairs(plateUnits) do add(unit) end
    local plates = C_NamePlate and SafeCall(C_NamePlate.GetNamePlates)
    if type(plates)=="table" then
        for _,plate in pairs(plates) do add(SafeCall(PlateToken, plate)) end
    end
    -- Recover already visible plates after reload, before their add events arrive.
    for index=1,200 do add("nameplate"..index) end
    return units
end

local function CategoryFromCreature(unit)
    local ok, category = pcall(function()
        if not UnitCreatureType then return nil end
        local name, creatureID = SafeCall(UnitCreatureType,unit)
        if type(creatureID) == "number" and CREATURE_ID_CATEGORY[creatureID] then
            return CREATURE_ID_CATEGORY[creatureID]
        end
        if type(name) == "string" then
            local lower = string.lower(name)
            for word, value in pairs(CATEGORY_BY_NAME) do
                if string.find(lower, word, 1, true) then return value end
            end
        end
        return nil
    end)
    return ok and category or nil
end

local function ActiveTracking()
    local active = {}
    local getCount = C_Minimap and C_Minimap.GetNumTrackingTypes or GetNumTrackingTypes
    local getInfo = C_Minimap and C_Minimap.GetTrackingInfo or GetTrackingInfo
    if type(getCount) ~= "function" or type(getInfo) ~= "function" then
        return active
    end

    local count = SafeCall(getCount) or 0
    for index = 1, count do
        -- Forever's modern API returns a table, while older compatible clients
        -- return the original multiple-value signature. Read both safely.
        local ok, info, texture, isActive, trackingType, subType, spellID = pcall(getInfo, index)
        if ok then
            info, isActive, spellID = Public(info), Public(isActive), Public(spellID)
            local name
            if type(info) == "table" then
                name = Public(info.name)
                isActive = Public(info.active)
                spellID = Public(info.spellID)
            elseif type(info) == "string" then
                name = info
            end

            if IsTrue(isActive) then
                local category = TRACKING_SPELL_CATEGORY[spellID]
                if not category and type(name) == "string" then
                    local lower = string.lower(name)
                    for word, value in pairs(CATEGORY_BY_NAME) do
                        if string.find(lower, word, 1, true) then
                            category = value
                            break
                        end
                    end
                end
                if category then active[category] = true end
            end
        end
    end
    return active
end

local function GetUnitPosition(unit)
    if not UnitPosition then return nil end
    local x, y, z, instanceID = SafeCall(UnitPosition, unit)
    if type(x) == "number" and type(y) == "number" and type(instanceID) == "number" then
        return x, y, z, instanceID
    end
    return nil
end

local function DistanceFromPlayer(unit)
    if UnitDistanceSquared then
        -- WoW Forever takes one unit token and returns (distanceSquared,
        -- checkedDistance). Passing "player" here measures player-to-player
        -- and produces the misleading zero that prompted this fix. The API
        -- only reports valid values for group members; NPCs return unchecked.
        local ok, distance = pcall(function()
            local squared, checked = SafeCall(UnitDistanceSquared, unit)
            if type(squared) == "number" and type(checked) == "boolean" and checked and squared >= 0 then
                return math.sqrt(squared)
            end
        end)
        if ok and type(distance) == "number" then return distance end
    end
    return nil
end

local function ScanUnits(active)
    local found, seen = {}, {}
    scanInfo = {exists=0, plates=0, npcs=0, unknownType=0, unknownName=0, fromID=0}
    if not next(active) then return found end
    for _, unit in ipairs(CandidateUnits()) do
        local exists = IsTrue(SafeCall(UnitExists, unit))
        if exists and not IsTrue(SafeCall(UnitIsUnit, unit, "player"))
            and not IsTrue(SafeCall(UnitIsDeadOrGhost, unit)) then
            local isPlayer = IsTrue(SafeCall(UnitIsPlayer, unit))
            scanInfo.exists = scanInfo.exists + 1
            if unit:match("^nameplate%d+$") then scanInfo.plates = scanInfo.plates + 1 end
            if not isPlayer then scanInfo.npcs = scanInfo.npcs + 1 end
            local guid = SafeCall(UnitGUID, unit)
            local category = CategoryFromCreature(unit)
            if not category and isPlayer then category = "Humanoid" end
            if not category and not isPlayer then
                local id = SafeCall(UnitCreatureID, unit)
                if not id and type(guid) == "string" then
                    local npcID = guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
                    id = tonumber(npcID)
                end
                category = referenceType[id]
                if category then scanInfo.fromID = scanInfo.fromID + 1 end
            end
            if not category then scanInfo.unknownType = scanInfo.unknownType + 1 end
            local hiddenCandidate = active.Hidden and IsTrue(SafeCall(UnitIsVisible, unit))
            if (category and category ~= "Hidden" and active[category]) or hiddenCandidate then
                local name = SafeCall(UnitName, unit)
                if type(name) ~= "string" or name == "" then
                    scanInfo.unknownName = scanInfo.unknownName + 1
                    name = (category or "Unit") .. " (name unavailable)"
                end
                local duplicate = guid and seen[guid]
                if not duplicate and not guid then
                    for _, other in ipairs(found) do
                        if IsTrue(SafeCall(UnitIsUnit, unit, other.unit)) then duplicate = true; break end
                    end
                end
                if not duplicate then
                    if guid then seen[guid] = true end
                    found[#found+1] = {
                        unit=unit, guid=guid or (name..":"..unit), name=name,
                        category=category or "Unknown type", isPlayer=isPlayer,
                        distance=DistanceFromPlayer(unit), classification=SafeCall(UnitClassification, unit),
                        isQuestBoss=IsTrue(SafeCall(UnitIsQuestBoss, unit)),
                    }
                end
            end
        end
    end
    table.sort(found, function(a, b)
        if a.distance and b.distance and a.distance ~= b.distance then return a.distance < b.distance end
        if a.distance ~= nil and b.distance == nil then return true end
        if b.distance ~= nil and a.distance == nil then return false end
        return a.name < b.name
    end)
    return found
end

local function SetWaypointForUnit(unit)
    if not C_Map or not C_Map.GetMapPosFromWorldPos or not C_Map.SetUserWaypoint then
        return false, "This client does not expose the native map waypoint functions."
    end

    local x, y, _, instanceID = GetUnitPosition(unit)
    if not x or not y then
        return false, "The creature's position is unavailable right now. Try clicking while it is visible."
    end

    local currentMap = C_Map.GetBestMapForUnit and SafeCall(C_Map.GetBestMapForUnit, "player")
    local playerPos = currentMap and C_Map.GetPlayerMapPosition and SafeCall(C_Map.GetPlayerMapPosition, currentMap, "player")
    if not currentMap or not playerPos then
        return false, "The current map position is unavailable."
    end

    local continentID, playerWorld = C_Map.GetWorldPosFromMapPos and SafeCall(C_Map.GetWorldPosFromMapPos, currentMap, playerPos)
    if not continentID or not playerWorld then
        return false, "The current map cannot be converted to world coordinates."
    end

    local playerX, playerY
    if playerWorld.GetXY then
        playerX, playerY = playerWorld:GetXY()
    else
        playerX, playerY = playerWorld.x, playerWorld.y
    end
    if type(playerX) ~= "number" or type(playerY) ~= "number" then
        return false, "The map returned unusable coordinates."
    end

    -- UnitPosition returns coordinates for the current world area, but the
    -- API may not expose positions for ordinary NPC/nameplate units. When it
    -- does return a position, use the current map's continent and ask C_Map to
    -- convert the coordinates; never synthesize a location when it returns nil.
    local px, py, _, playerInstance = GetUnitPosition("player")
    if not px or not playerInstance or playerInstance ~= instanceID then
        return false, "The target is in another world area, so a waypoint cannot be placed."
    end

    local worldPosition = CreateVector2D and CreateVector2D(x, y)
    if not worldPosition then worldPosition = { x = x, y = y } end

    local targetMap, mapPosition = SafeCall(C_Map.GetMapPosFromWorldPos, continentID, worldPosition, currentMap)
    if not targetMap or not mapPosition then
        return false, "The creature's location could not be converted to a map point."
    end

    local point
    if UiMapPoint and UiMapPoint.CreateFromVector2D then
        point = SafeCall(UiMapPoint.CreateFromVector2D, targetMap, mapPosition)
    else
        point = { uiMapID = targetMap, position = mapPosition }
    end
    if not point then return false, "The client could not create a map waypoint." end

    local set = SafeCall(C_Map.SetUserWaypoint, point)
    if set == false or set == nil then return false, "The client declined the waypoint." end
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        SafeCall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
    end
    return true
end

local function StyledText(parent, text, size, color)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size or 13, "OUTLINE")
    fs:SetTextColor(color[1], color[2], color[3], 1)
    fs:SetText(text or "")
    return fs
end

local function ApplyAppearance()
    if not db then return end
    local minimal = db.minimal == true
    local opacity = tonumber(db.opacity) or 0.9
    opacity = math.max(0.15, math.min(1, opacity))
    db.opacity = opacity

    AHT.bg:SetAlpha(opacity * (minimal and 0.28 or 0.96))
    if minimal then
        AHT.border:Hide()
        AHT.headerBG:Hide()
        AHT.title:Hide()
        AHT.subhead:Hide()
        AHT.help:Hide()
        AHT.bg:SetColorTexture(0.02, 0.025, 0.04, 1)
        AHT.header:SetHeight(28)
        AHT.status:ClearAllPoints()
        AHT.status:SetPoint("TOPLEFT", 12, -33)
        AHT.status:SetPoint("TOPRIGHT", -12, -33)
        AHT.status:SetHeight(40)
        AHT.scroll:ClearAllPoints()
        AHT.scroll:SetPoint("TOPLEFT", 10, -76)
        AHT.scroll:SetPoint("BOTTOMRIGHT", -28, 12)
    else
        AHT.border:Show()
        AHT.headerBG:Show()
        AHT.title:Show()
        AHT.subhead:Show()
        AHT.help:Show()
        AHT.bg:SetColorTexture(0.075, 0.045, 0.12, 1)
        AHT.header:SetHeight(34)
        AHT.status:ClearAllPoints()
        AHT.status:SetPoint("TOPLEFT", 18, -53)
        AHT.status:SetPoint("TOPRIGHT", -18, -53)
        AHT.status:SetHeight(42)
        AHT.scroll:ClearAllPoints()
        AHT.scroll:SetPoint("TOPLEFT", 15, -120)
        AHT.scroll:SetPoint("BOTTOMRIGHT", -32, 16)
    end
    AHT.border:SetAlpha(opacity)
    AHT.headerBG:SetAlpha(opacity)
    AHT.minimalButton:SetText(minimal and "F" or "M")
    AHT.minimalButton:SetAlpha(minimal and 0.85 or 1)
    if AHT.opacityValue then
        AHT.opacityValue:SetText(string.format("Panel opacity: %d%%", math.floor(opacity * 100 + 0.5)))
    end
    if AHT.opacitySlider and math.abs(AHT.opacitySlider:GetValue() - opacity) > 0.01 then
        AHT.opacitySlider:SetValue(opacity)
    end
end

local function ClassificationLabel(classification)
    local ok, value = pcall(function()
        return type(classification) == "string" and string.lower(classification) or ""
    end)
    if not ok then value = "" end
    if value == "worldboss" or value == "boss" then return "BOSS", true end
    if value == "rareelite" then return "RARE ELITE", true end
    if value == "rare" then return "RARE", true end
    if value == "elite" then return "ELITE", true end
    return nil, false
end

local function CreatureBadge(creature)
    if creature.isQuestBoss then return "BOSS", true end
    return ClassificationLabel(creature.classification)
end

local Refresh
local ranges = { "minimap", "300", "600", "off" }
local function RangeLabel()
    local range = db and db.spawnRange or "minimap"
    if range == "off" then return "Spawn sites: Off" end
    if range == "minimap" then return "Spawn sites: Minimap" end
    return "Spawn sites: " .. range .. " yd"
end

local function MakePanel()
    local panel = AHT
    panel:SetSize(350, 390)
    panel:SetResizable(true)
    if panel.SetResizeBounds then
        panel:SetResizeBounds(300, 250, 620, 760)
    else
        if panel.SetMinResize then panel:SetMinResize(300, 250) end
        if panel.SetMaxResize then panel:SetMaxResize(620, 760) end
    end
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint(1)
        db.point, db.relativePoint, db.x, db.y = point, relativePoint, x, y
    end)

    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.075, 0.045, 0.12, 1)
    panel.bg = bg

    local border = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    border:SetAllPoints()
    border:SetBackdrop({
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize = 16,
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        insets = { left = 5, right = 5, top = 5, bottom = 5 },
    })
    border:SetBackdropColor(0.12, 0.075, 0.19, 0.97)
    border:SetBackdropBorderColor(0.82, 0.58, 0.2, 1)
    panel.border = border

    local header = CreateFrame("Frame", nil, panel)
    header:SetPoint("TOPLEFT", 10, -9)
    header:SetPoint("TOPRIGHT", -10, -9)
    header:SetHeight(34)
    local headerBG = header:CreateTexture(nil, "BACKGROUND")
    headerBG:SetAllPoints()
    headerBG:SetColorTexture(0.32, 0.18, 0.48, 0.92)
    panel.header = header
    panel.headerBG = headerBG
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() panel:StartMoving() end)
    header:SetScript("OnDragStop", function() panel:GetScript("OnDragStop")(panel) end)

    local title = StyledText(header, "MA HUNTER TRACKER", 15, { 1, 0.88, 0.45 })
    title:SetPoint("LEFT", 10, 0)
    panel.title = title
    local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    close:SetPoint("RIGHT", 2, 0)
    close:SetScript("OnClick", function() panel:Hide() end)

    local minimalButton = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
    minimalButton:SetSize(25, 22)
    minimalButton:SetPoint("RIGHT", close, "LEFT", 0, 0)
    minimalButton:SetText("M")
    minimalButton:SetScript("OnClick", function()
        db.minimal = not db.minimal
        panel.minimalOption:SetText(db.minimal and "Minimal mode: On" or "Minimal mode: Off")
        ApplyAppearance()
    end)
    panel.minimalButton = minimalButton

    local optionsButton = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
    optionsButton:SetSize(58, 22)
    optionsButton:SetPoint("RIGHT", minimalButton, "LEFT", -3, 0)
    optionsButton:SetText("Options")
    optionsButton:SetScript("OnClick", function()
        if settingsPanel:IsShown() then settingsPanel:Hide(); return end
        settingsPanel:ClearAllPoints()
        if (panel:GetLeft() or 0) < settingsPanel:GetWidth() + 6 then
            settingsPanel:SetPoint("TOPLEFT", panel, "TOPRIGHT", 6, 0)
        else
            settingsPanel:SetPoint("TOPRIGHT", panel, "TOPLEFT", -6, 0)
        end
        settingsPanel:Show()
    end)

    panel.status = StyledText(panel, "", 12, { 0.84, 0.78, 0.94 })
    panel.status:SetPoint("TOPLEFT", 18, -53)
    panel.status:SetPoint("TOPRIGHT", -18, -53)
    panel.status:SetJustifyH("LEFT")
    panel.status:SetHeight(42)

    local subhead = StyledText(panel, "LIVE TRACKS", 12, { 0.25, 1, 0.88 })
    subhead:SetPoint("TOPLEFT", 19, -99)
    panel.subhead = subhead

    local help = StyledText(panel, "Click a row for a waypoint", 10, { 0.77, 0.68, 0.88 })
    help:SetPoint("TOPRIGHT", -18, -99)
    panel.help = help

    local scroll = CreateFrame("ScrollFrame", "AetherHunterTrackerScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 15, -120)
    scroll:SetPoint("BOTTOMRIGHT", -32, 16)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(285, 1)
    scroll:SetScrollChild(content)
    panel.content = content
    panel.scroll = scroll

    local emptyMessage = StyledText(content, "", 12, { 0.84, 0.78, 0.94 })
    emptyMessage:SetPoint("TOPLEFT", 8, -3)
    emptyMessage:SetPoint("TOPRIGHT", -4, -3)
    emptyMessage:SetHeight(90)
    emptyMessage:SetJustifyH("LEFT")
    emptyMessage:SetJustifyV("TOP")
    emptyMessage:SetWordWrap(true)
    panel.emptyMessage = emptyMessage

    panel.siteTitle = StyledText(content, "", 12, {1, .82, .38})
    panel.siteHelp = StyledText(content, "", 10, {.92, .85, .7})
    panel.siteHelp:SetJustifyH("LEFT")
    panel.siteHelp:SetWordWrap(true)
    panel.siteTitle:Hide()
    panel.siteHelp:Hide()
    for i = 1, MAX_LIVE + MAX_SITES do
        local row = CreateFrame("Button", nil, content)
        row:SetSize(285, 27)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * 29)
        row:EnableMouse(true)
        if i % 2 == 1 then
            local shade = row:CreateTexture(nil, "BACKGROUND")
            shade:SetAllPoints()
            shade:SetColorTexture(0.35, 0.25, 0.46, 0.22)
        end
        row.name = StyledText(row, "", 13, { 1, 0.94, 0.82 })
        row.name:SetPoint("LEFT", 8, 0)
        row.name:SetWordWrap(false)
        row.name:SetJustifyH("LEFT")
        row.category = StyledText(row, "", 10, { 0.38, 1, 0.83 })
        row.category:SetPoint("RIGHT", -8, 0)
        row.badge = StyledText(row, "", 10, { 1, 0.62, 0.22 })
        row.badge:SetPoint("RIGHT", row.category, "LEFT", -10, 0)
        row.name:SetPoint("RIGHT", row.badge, "LEFT", -3, 0)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row:SetScript("OnClick", function(self)
            if self.site then
                print("|cffffd58aMA Hunter Tracker|r  " .. Tracker.MarkSpawn(self.site))
                return
            end
            local current = self.unit and SafeCall(UnitGUID, self.unit)
            if not self.unit or not IsTrue(SafeCall(UnitExists, self.unit)) or (current and current ~= self.guid) then
                panel.status:SetText("That creature is no longer visible. The list will refresh.")
                return
            end
            local ok, reason = SetWaypointForUnit(self.unit)
            if ok then
                panel.status:SetText("Waypoint set: " .. (SafeCall(UnitName, self.unit) or "tracked creature"))
            else
                panel.status:SetText(reason or "Could not place a waypoint for that creature.")
            end
        end)
        row:Hide()
        rows[i] = row
    end

    local resizeGrip = CreateFrame("Button", nil, panel)
    resizeGrip:SetSize(18, 18)
    resizeGrip:SetPoint("BOTTOMRIGHT", -4, 4)
    resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resizeGrip:SetScript("OnMouseDown", function() panel:StartSizing("BOTTOMRIGHT") end)
    resizeGrip:SetScript("OnMouseUp", function()
        panel:StopMovingOrSizing()
        db.width, db.height = panel:GetSize()
    end)

    settingsPanel = CreateFrame("Frame", "AetherHunterTrackerSettings", panel, "BackdropTemplate")
    settingsPanel:SetSize(228, 154)
    settingsPanel:SetClampedToScreen(true)
    settingsPanel:SetFrameStrata("TOOLTIP")
    settingsPanel:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    settingsPanel:SetBackdropColor(0.12, 0.075, 0.19, 0.98)
    settingsPanel:SetBackdropBorderColor(0.82, 0.58, 0.2, 1)
    local settingsTitle = StyledText(settingsPanel, "TRACKER OPTIONS", 12, { 1, 0.88, 0.45 })
    settingsTitle:SetPoint("TOPLEFT", 12, -11)
    local minimalOption = CreateFrame("Button", nil, settingsPanel, "UIPanelButtonTemplate")
    minimalOption:SetSize(190, 24)
    minimalOption:SetPoint("TOPLEFT", 14, -34)
    minimalOption:SetText("Minimal mode: Off")
    minimalOption:SetScript("OnClick", function()
        db.minimal = not db.minimal
        minimalOption:SetText(db.minimal and "Minimal mode: On" or "Minimal mode: Off")
        ApplyAppearance()
    end)
    panel.minimalOption = minimalOption
    local opacityValue = StyledText(settingsPanel, "Panel opacity: 90%", 11, { 0.9, 0.86, 1 })
    opacityValue:SetPoint("TOPLEFT", 14, -67)
    panel.opacityValue = opacityValue
    local opacitySlider = CreateFrame("Slider", nil, settingsPanel)
    opacitySlider:SetSize(190, 16)
    opacitySlider:SetPoint("TOPLEFT", 14, -91)
    opacitySlider:SetOrientation("HORIZONTAL")
    opacitySlider:SetMinMaxValues(0.15, 1)
    opacitySlider:SetValueStep(0.05)
    opacitySlider:SetObeyStepOnDrag(true)
    opacitySlider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    local sliderTrack = opacitySlider:CreateTexture(nil, "BACKGROUND")
    sliderTrack:SetPoint("LEFT", 2, 0)
    sliderTrack:SetPoint("RIGHT", -2, 0)
    sliderTrack:SetHeight(5)
    sliderTrack:SetColorTexture(0.25, 0.2, 0.3, 1)
    opacitySlider:SetScript("OnValueChanged", function(_, value)
        if db then
            db.opacity = math.floor(value * 20 + 0.5) / 20
            ApplyAppearance()
        end
    end)
    panel.opacitySlider = opacitySlider
    local rangeButton = CreateFrame("Button", nil, settingsPanel, "UIPanelButtonTemplate")
    rangeButton:SetSize(190, 24)
    rangeButton:SetPoint("TOPLEFT", 14, -114)
    rangeButton:SetText(RangeLabel())
    rangeButton:SetScript("OnClick", function(self)
        for i, value in ipairs(ranges) do
            if value == (db.spawnRange or "minimap") then
                db.spawnRange = ranges[i % #ranges + 1]
                break
            end
        end
        self:SetText(RangeLabel())
        Refresh()
    end)
    panel.rangeButton = rangeButton
    settingsPanel:Hide()

    panel:SetScript("OnSizeChanged", function(self, width)
        local contentWidth = math.max(240, width - 65)
        content:SetWidth(contentWidth)
        lastKey = nil
        for _, row in ipairs(rows) do row:SetWidth(contentWidth) end
    end)
end

local function ActiveTrackingSummary(active)
    local names = {}
    if active.Beast then names[#names + 1] = "Beasts" end
    if active.Humanoid then names[#names + 1] = "Humanoids" end
    if active.Undead then names[#names + 1] = "Undead" end
    if active.Demon then names[#names + 1] = "Demons" end
    if active.Dragonkin then names[#names + 1] = "Dragonkin" end
    if active.Elemental then names[#names + 1] = "Elementals" end
    if active.Giant then names[#names + 1] = "Giants" end
    if active.Hidden then names[#names + 1] = "Hidden (visible candidates only)" end
    if #names == 0 then return "No hunter tracking active. Enable a tracking ability from the minimap menu." end
    return "Tracking: " .. table.concat(names, ", ")
end

local function EmptyHint(active)
    if not next(active) then return "Choose a hunter tracking ability from the minimap." end
    if active.Hidden then return "Track Hidden only lists units the game reveals. No visible candidates." end
    local enemies = SafeCall(C_CVar and C_CVar.GetCVar or GetCVar, "nameplateShowEnemies")
    if enemies == "0" or enemies == 0 then return "Enemy nameplates are off. Turn them on to see more live matches." end
    if scanInfo.unknownType > 0 then return "Some visible units have no readable creature type." end
    return "Minimap dots can be beyond live nameplate range."
end

Refresh = function()
    if not db or not AHT:IsShown() then return end
    local active = ActiveTracking()
    local creatures = ScanUnits(active)
    local sites, hint, radius, map = Tracker.Scout(active, db.spawnRange)
    local count = math.min(#creatures, MAX_LIVE)
    local summary = ActiveTrackingSummary(active)
    local empty = count == 0 and EmptyHint(active) or ""
    local key = {summary, empty, hint or "", tostring(radius), tostring(map), tostring(#creatures)}
    for i = 1, count do
        local c = creatures[i]
        key[#key+1] = table.concat({c.guid, c.unit, c.name, c.category, c.classification or "",
            tostring(c.isQuestBoss), tostring(c.distance and math.floor(c.distance + .5))}, ":")
    end
    for _, site in ipairs(sites) do
        key[#key+1] = table.concat({site.id, site.x, site.y, site.yards, site.direction}, ":")
    end
    local newKey = table.concat(key, "|")
    if newKey == lastKey then return end
    lastKey = newKey
    if next(active) then
        local label = active.Hidden and "Visible candidates" or "Live matches"
        local total = #creatures > count and (count .. " of " .. #creatures) or #creatures
        summary = summary .. "\n" .. label .. ": " .. total
        if #sites > 0 then summary = summary .. "    Mapped sites: " .. #sites end
    end
    AHT.status:SetText(summary)
    local offset = 0
    local function display(row, top, name, badge, detail, notable, site)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -top)
        row.name:SetText(name)
        row.name:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", notable and 14 or 13, notable and "THICKOUTLINE" or "OUTLINE")
        row.name:SetTextColor(1, notable and .62 or .94, notable and .22 or .82)
        row.badge:SetText(badge or "")
        row.category:SetText(detail)
        if site then row.category:SetTextColor(1,.82,.38) else row.category:SetTextColor(.38,1,.83) end
        row:SetAlpha(notable and 1 or .94)
        row:Show()
    end
    for i = 1, count do
        local c, row = creatures[i], rows[i]
        row.unit, row.guid, row.site = c.unit, c.guid, nil
        local badge, notable = CreatureBadge(c)
        local detail = (c.isPlayer and "Player / " or "") .. c.category
        if c.distance then detail = detail .. "  " .. math.floor(c.distance + .5) .. " yd" end
        display(row, offset, c.name, badge, detail, notable)
        offset = offset + 29
    end
    if count == 0 then
        AHT.emptyMessage:SetText(empty)
        AHT.emptyMessage:Show()
        offset = math.max(24, AHT.emptyMessage:GetStringHeight() + 10)
    else
        AHT.emptyMessage:Hide()
    end
    AHT.siteTitle:Hide()
    AHT.siteHelp:Hide()
    if #sites > 0 or hint then
        AHT.siteTitle:ClearAllPoints()
        AHT.siteTitle:SetPoint("TOPLEFT", 8, -offset-6)
        AHT.siteTitle:SetText("POSSIBLE SPAWNS" .. (radius and ("  ·  " .. radius .. " yd") or ""))
        AHT.siteTitle:Show()
        AHT.siteHelp:ClearAllPoints()
        AHT.siteHelp:SetPoint("TOPLEFT", 8, -offset-23)
        AHT.siteHelp:SetPoint("TOPRIGHT", -3, -offset-23)
        AHT.siteHelp:SetText(#sites > 0 and "Recorded sites. Creatures may be absent." or hint)
        AHT.siteHelp:Show()
        offset = offset + 30 + AHT.siteHelp:GetStringHeight()
    end
    for i, site in ipairs(sites) do
        local row = rows[count+i]
        row.unit, row.guid, row.site = nil, nil, site
        display(row, offset, site.name, nil, ("~%d yd %s"):format(site.yards, site.direction), false, true)
        offset = offset + 29
    end
    for i = count + #sites + 1, #rows do
        local row = rows[i]
        row.unit, row.guid, row.site = nil, nil, nil
        row:Hide()
    end
    AHT.content:SetHeight(math.max(offset, 1))
end

local function Toggle()
    if AHT:IsShown() then AHT:Hide() else AHT:Show(); Refresh() end
end

SLASH_AETHERHUNTERTRACKER1 = "/aht"
SLASH_AETHERHUNTERTRACKER2 = "/huntertracker"
SlashCmdList.AETHERHUNTERTRACKER = function(message)
    local command = string.lower((message or ""):match("^%s*(.-)%s*$"))
    if command == "show" or command == "open" then
        AHT:Show(); Refresh()
    elseif command == "hide" or command == "close" then
        AHT:Hide()
    elseif command == "status" or command == "debug" then
        local active = ActiveTracking()
        local summary = ActiveTrackingSummary(active)
        local matches = ScanUnits(active)
        print("MA Hunter Tracker 0.2.6: " .. summary .. "; visible matches: " .. #matches)
        print("MA Hunter Tracker: available unit tokens="..scanInfo.exists.."; nameplates="..scanInfo.plates.."; NPC tokens="..scanInfo.npcs.."; types from ID="..scanInfo.fromID.."; unavailable creature types="..scanInfo.unknownType.."; unavailable matching names="..scanInfo.unknownName)
        print("MA Hunter Tracker: enemy nameplates="..tostring(SafeCall(GetCVar,"nameplateShowEnemies")).."; friendly nameplates="..tostring(SafeCall(GetCVar,"nameplateShowFriends")))
        print("MA Hunter Tracker: target creature type="..tostring(SafeCall(UnitCreatureType,"target")))
        local sites, reason, radius, map = Tracker.Scout(active, db and db.spawnRange)
        print("MA Hunter Tracker: mapped types=" .. #sites .. "; map=" .. tostring(map) .. "; radius=" .. tostring(radius) .. "; " .. (reason or RangeLabel()))
    elseif command == "minimal" then
        db.minimal = not db.minimal
        ApplyAppearance()
        AHT:Show()
    elseif command:match("^opacity%s+") then
        local value = tonumber(command:match("^opacity%s+([%d%.]+)"))
        if value then
            if value > 1 then value = value / 100 end
            db.opacity = math.max(0.15, math.min(1, value))
            ApplyAppearance()
        end
        AHT:Show()
    else
        Toggle()
    end
end

MakePanel()
AHT:RegisterEvent("PLAYER_LOGIN")
AHT:RegisterEvent("PLAYER_ENTERING_WORLD")
AHT:RegisterEvent("ZONE_CHANGED_NEW_AREA")
AHT:RegisterEvent("MINIMAP_UPDATE_TRACKING")
AHT:RegisterEvent("NAME_PLATE_UNIT_ADDED")
AHT:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
AHT:RegisterEvent("PLAYER_TARGET_CHANGED")
AHT:RegisterEvent("PLAYER_FOCUS_CHANGED")
AHT:RegisterEvent("MINIMAP_UPDATE_ZOOM")
AHT:RegisterEvent("UNIT_TARGET")
AHT:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
AHT:SetScript("OnEvent", function(self, event, unit)
    unit = Public(unit)
    if event == "UNIT_TARGET" and unit ~= "pet" and unit ~= "target" and unit ~= "focus" then return end
    if event=="NAME_PLATE_UNIT_ADDED" and type(unit)=="string" then plateUnits[unit]=true
    elseif event=="NAME_PLATE_UNIT_REMOVED" and unit then plateUnits[unit]=nil
    elseif event=="PLAYER_ENTERING_WORLD" then wipe(plateUnits) end
    if event == "PLAYER_LOGIN" then
        AetherHunterTrackerDB = AetherHunterTrackerDB or {}
        db = AetherHunterTrackerDB
        self.rangeButton:SetText(RangeLabel())
        self:ClearAllPoints()
        self:SetPoint(db.point or "CENTER", UIParent, db.relativePoint or "CENTER", db.x or 330, db.y or 60)
        self:SetSize(db.width or 350, db.height or 390)
        ApplyAppearance()
        self.minimalOption:SetText(db.minimal and "Minimal mode: On" or "Minimal mode: Off")
    end
    Refresh()
end)
AHT:SetScript("OnUpdate", function(_, elapsed)
    refreshElapsed = refreshElapsed + elapsed
    if Tracker.Step() or refreshElapsed >= UPDATE_INTERVAL then
        refreshElapsed = 0
        Refresh()
    end
end)
AHT:Hide()
