# MA Maps data and licenses

MA Maps code and its distributed derived travel dataset are GPL-3.0-or-later. See LICENSE.

The four original transport symbols in `TravelIcons.tga` were created for MA Maps and are included under the same license.

## Map reveal

RevealData.lua is OpenMap's `OpenMap/Data/Forever/Reveal.lua`, downloaded 2026-11-23 from https://github.com/openmap-world/openmap/tree/main . Generated from client build 1.60.1.70245. Copyright 2026 OpenMap contributors; MIT, included as LICENSE-OpenMap.txt.

The table references game texture file IDs; MA Maps does not redistribute Blizzard map artwork. Those textures are rendered from the installed game client.

## Travel dataset

TravelData.lua is a reduced transformation of Shortest Path Forever 1.43.14 by cjber, GPL-3.0-or-later: Data/Taxi.lua, Routes.lua, Transports.lua and Portals.lua. These sources credit client DB2 build 1.60.1.70959 and CMaNGOS classic-db commit 22b51464f1625f6ef6275771de1f5466c6f5d19e. Only point positions, faction restrictions and names are retained; flight durations and path traces are not used. Derived rows label travel stops without inventing schedules or unlock status.

## Entrance coordinates

Data.lua includes a selection of exterior positions adapted for MA Maps from QuestieDB 1.1.16 (support/Forever/Zones/dungeons.lua and areaIdToUiMapId.lua, GPL-3.0), Dungeon Maps Forever 1.2.0 (Access.lua, GPL-3.0) and Forever Dungeon Routes 1.7.3 by Checkov23 (Data/Entrances.lua, GPL-3.0-or-later). The combined entrance data is distributed under GPL-3.0. See LICENSE. Coordinates use the zone's map ID and are converted from percentages at load time.

## Runtime service provider

QuestieDB provides NPC flags, localized names, spawn coordinates, faction compatibility, area mappings and supplemental dungeon entrances at runtime. MA Maps uses the active provider's flags because Forever differs from modern WoW. Questie can contribute corrections through that provider.

## UI/API references

Blizzard MapCanvas / MapExplorationDataProvider APIs were checked against https://github.com/Gethe/wow-ui-source . MA Maps uses its own map data provider, pins and controls, and does not replace the native data providers.
