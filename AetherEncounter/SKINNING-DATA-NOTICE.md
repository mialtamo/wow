# Skinning reference data notice

The bundled `SkinningData.lua` ID list is derived from the structured NPC records distributed by WoW Forever Friends. Their public snapshot is adapted from the CMaNGOS Classic-DB contributors and is licensed under GPL-3.0; the GPL text is included in `LICENSE-SKINNING-DATA.txt`.

Source data: https://www.wowforeverfriends.org/library/data/npcs.json
Source and coverage notes: https://www.wowforeverfriends.org/library/sources/
Upstream project: https://github.com/cmangos/classic-db

The 833 entries are NPC records with a nonzero skinning loot template and recorded skinning rows in that Classic snapshot. This provides broad Classic reference coverage, but WoW Forever may change individual creatures, loot, and skill requirements. A marker indicates a documented Classic skinnable entry; the client does not expose a definitive live-server SkinningLootId for every target.
