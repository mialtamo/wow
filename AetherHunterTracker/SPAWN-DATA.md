# MA Hunter Tracker data sources

`CreatureTypes.lua` contains 7,036 NPC IDs grouped by the seven creature types that hunters can track. MA selected the matching IDs, grouped them by creature type and omitted other fields from the [WoW Forever Friends NPC snapshot](https://www.wowforeverfriends.org/library/data/npcs.json). The [source notes](https://www.wowforeverfriends.org/library/sources/) credit the [CMaNGOS Classic-DB contributors](https://github.com/cmangos/classic-db). The derived list is distributed under [GPL-3.0](LICENSE-CREATURE-DATA.txt).

For mapped suggestions, `Scouting.lua` reads names, spawn coordinates and zone mappings from the player's installed QuestieDB at runtime. This package contains no QuestieDB records. Classic records may differ from WoW Forever. A suggested site gives no information about a creature's current presence, respawn time or layer.

For live tracking the game supplies unit details. The ID list can supply a missing type when WoW provides a readable NPC ID. The [Forever minimap interface](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/MinimapDocumentation.lua) provides the active tracking mode and view radius without a list of individual tracking dots.
