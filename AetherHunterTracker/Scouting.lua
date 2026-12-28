-- Recorded locations are separate from the live unit list. A spawn cannot
-- confirm presence, respawn time, stealth, distance to a unit or layer.
local addon, Tracker = ...
local indices, npc, areaMap = {}, nil, nil
local maxSuggestions = 8
local directions = {"E", "SE", "S", "SW", "W", "NW", "N", "NE"}

local function known(v)
    if issecretvalue and issecretvalue(v) then return nil end
    if type(v) == "table" and issecrettable and issecrettable(v) then return nil end
    return v
end

local function read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return known(a), known(b) end
end

-- QuestieDB publishes the zone lookup as a table or numeric Lua data.
-- Only parse numeric entries, without executing external strings.
local function mappings(value)
    local result = {}
    if type(value) == "table" then
        for area, map in pairs(value) do result[area] = map end
    elseif type(value) == "string" then
        value = value:gsub("%-%-[^\n]*", "")
        for area, map in value:gmatch("%[(%d+)%]%s*=%s*(%d+)") do
            result[tonumber(area)] = tonumber(map)
        end
    end
    return result
end

local function provider()
    if npc then return true end
    local lib
    if GetLibQuestieDB then lib = read(GetLibQuestieDB, 7, addon) else lib = LibQuestieDB end
    if not (lib and lib.Npc and lib.Npc.Get) then return false end
    local zones = lib.Support and read(lib.Support.Get, "ZoneDB")
    local data = zones and zones.private
    local maps = mappings(data and data.areaIdToUiMapId)
    for area, map in pairs(mappings(data and data.areaIdToUiMapIdOverride)) do maps[area] = map end
    if next(maps) then
        areaMap = function(area) return maps[area] end
    else
        local zoneDB = QuestieLoader and read(QuestieLoader.ImportModule, QuestieLoader, "ZoneDB")
        if not (zoneDB and zoneDB.GetUiMapIdByAreaId) then return false end
        areaMap = function(area) return read(zoneDB.GetUiMapIdByAreaId, zoneDB, area) end
    end
    npc = lib.Npc
    return true
end

-- Build only the requested categories, in small batches while the panel is
-- open. Keep references to each zone's points rather than copying coordinates.
local pending
function Tracker.Step()
    if not pending or (InCombatLockdown and InCombatLockdown()) then return end
    local index = pending
    local limit = math.min(index.cursor + 31, #index.ids)
    local start = debugprofilestop and debugprofilestop()
    while index.cursor <= limit do
        local id = index.ids[index.cursor]
        index.cursor = index.cursor + 1
        local spawns = read(npc.Get, id, "spawns")
        if type(spawns) == "table" then
            for area, points in pairs(spawns) do
                local map = areaMap(area)
                if type(map) == "number" and map > 0 and type(points) == "table" then
                    local list = index.maps[map] or {}
                    index.maps[map] = list
                    list[#list + 1] = {id = id, points = points}
                end
            end
        end
        if start and debugprofilestop() - start >= 1 then break end
    end
    if index.cursor > #index.ids then
        pending = nil
        return true
    end
end

local function position()
    if not C_Map then return end
    local map = read(C_Map.GetBestMapForUnit, "player")
    if not map then return end
    local p = read(C_Map.GetPlayerMapPosition, map, "player")
    if not p then return end
    local x, y
    if p.GetXY then x, y = read(p.GetXY, p) else x, y = known(p.x), known(p.y) end
    local w, h = read(C_Map.GetMapWorldSize, map)
    if type(x) ~= "number" or type(y) ~= "number" or x < 0 or y < 0 or x > 1 or y > 1 or (x == 0 and y == 0) then return end
    if type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then return map, x, y, w, h end
end

local function bearing(dx, dy)
    local angle = math.atan2 or math.atan
    return directions[math.floor(angle(dy, dx) * 4 / math.pi + .5) % 8 + 1]
end

function Tracker.Scout(active, setting)
    pending = nil
    if setting == "off" or not next(active) or active.Hidden then return {}, nil end
    if not provider() then return {}, "Enable QuestieDB for mapped spawns." end
    local map, x, y, width, height = position()
    if not map then return {}, "Waiting for your outdoor map position." end
    local radius = tonumber(setting) or read(C_Minimap and C_Minimap.GetViewRadius)
    if type(radius) ~= "number" or radius <= 0 then radius = 300 end
    local nearest, results = {}, {}
    for category in pairs(active) do
        local ids = Tracker.ids[category]
        if ids then
            local index = indices[category] or {ids = ids, cursor = 1, maps = {}}
            indices[category] = index
            if index.cursor <= #ids and not pending then pending = index end
            for _, site in ipairs(index.maps[map] or {}) do
                for _, point in ipairs(site.points) do
                    local px, py = point[1], point[2]
                    if type(px) == "number" and type(py) == "number" and px > 0 and py > 0 and px <= 100 and py <= 100 then
                        local dx, dy = (px / 100 - x) * width, (py / 100 - y) * height
                        local squared = dx * dx + dy * dy
                        local best = nearest[site.id]
                        if squared <= radius * radius and (not best or squared < best.squared) then
                            nearest[site.id] = {id = site.id, map = map, x = px / 100, y = py / 100,
                                squared = squared, direction = bearing(dx, dy), category = category}
                        end
                    end
                end
            end
        end
    end
    for id, site in pairs(nearest) do
        site.name = read(npc.Get, id, "name")
        if type(site.name) == "string" and site.name ~= "" then
            site.yards = math.floor(math.sqrt(site.squared) + .5)
            results[#results + 1] = site
        end
    end
    table.sort(results, function(a, b)
        if a.squared ~= b.squared then return a.squared < b.squared end
        return a.id < b.id
    end)
    for i = #results, maxSuggestions + 1, -1 do results[i] = nil end
    local hint
    if pending then
        hint = InCombatLockdown and InCombatLockdown() and "Spawn lookup resumes after combat." or "Looking up mapped spawns..."
    elseif #results == 0 then
        hint = ("No mapped spawns within %d yd."):format(math.floor(radius + .5))
    end
    return results, hint, math.floor(radius + .5), map
end

function Tracker.MarkSpawn(site)
    local label = ("Spawn site for %s (%.1f, %.1f)"):format(site.name, site.x * 100, site.y * 100)
    if not C_Map or read(C_Map.GetBestMapForUnit, "player") ~= site.map then
        return "Your map changed. Select a current spawn site."
    end
    if C_Map.SetUserWaypoint and UiMapPoint and read(C_Map.CanSetUserWaypointOnMap, site.map) ~= false then
        local point = read(UiMapPoint.CreateFromCoordinates, site.map, site.x, site.y)
        if point and read(C_Map.SetUserWaypoint, point) then
            read(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint, true)
            return "Waypoint set. " .. label
        end
    end
    return label
end
