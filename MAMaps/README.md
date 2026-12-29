# MA Maps 0.1.14 — WoW Forever

Open the world map and click **MA Maps** near the upper right, or type **/mamaps**.

## Changes in 0.1.14

**Fill missing quest markers** starts enabled. On zone and city maps, MA Maps checks the current character's quest data when you open the map and again as the quest log loads. A yellow **!** marks an offer, **?** marks a turn-in and a map icon marks a quest location. Click a marker to view details or set a waypoint. Existing quest icons from WoW, Questie and Shortest Path Forever keep priority.

The game may supply only some locations. For the full Questie icon set, check that **Questie** and **QuestieDB** are enabled for that character. The separate **Quest givers (all levels)** filter uses QuestieDB and can show NPCs who have no available quest for you. Your existing selection is preserved.

Run **/mamaps status** with the zone map open to check loaded add-ons, quest settings, usable quest locations and how many MA markers filled gaps. A zero fallback count is normal when existing map icons already cover the quests. **/mamaps refresh** requests a fresh scan. MA Maps retries late database loads automatically.

## Changes in 0.1.13

Quest markers automatically take priority. MA Maps draws its own quest givers above dungeon, travel and service pins. The optional **Quest givers (all levels)** filter keeps your existing setting.

MA Maps temporarily hides its own markers wherever they would cover a visible Blizzard quest pin, Questie quest icon or Shortest Path Forever quest stop. This keeps those quests clickable. Zoom in to separate nearby markers. For locations at the same coordinates, use **Browse this map** to select the covered service and set a waypoint. The command `/mamaps status` reports how many MA markers are hidden for quests.

## Changes in 0.1.12

The cyan travel markers now show a sailboat for docks, an airship for zeppelins, up and down arrows for lifts, and a tram for the Deeprun Tram. All four use the existing travel filter. Keep `TravelIcons.tga` in the MA Maps folder when updating. If the artwork is missing, the markers show B, Z, L or T.

## Changes in 0.1.11

Dungeon and raid entrances use the original purple Soul Gem icon and border again. They keep the larger marker size and stay above the terrain.

## Changes in 0.1.10

Map markers and controls use a separate display layer above the map and HD terrain. They follow the visible map area when you switch map sizes. If the game is still setting up zoom, markers can use the canvas scale while the terrain waits. Use **/mamaps status** to see the map ID, pin counts and display layer or the reason the overlay is paused.

## Changes in 0.1.9

**Dungeon / raid entrances** now includes 42 built-in points. Markers show on zone, continent and world maps where the client provides coordinates. Hover for the zone and location. Click for a waypoint to the entrance. Run **/mamaps status** to check the entrance count, active search or filter and whether the overlay is paused.

## Changes in 0.1.8

MA Maps now draws its own pins and reveal tiles on separate layers. It leaves Blizzard's map provider list, pin pools and zoom levels alone. The MA overlay hides during combat and Edit Mode and returns when the map is ready again.

The old 2× zoom setting is inactive. High Fidelity World Map users can manage additional zoom levels under **Terrain settings**. Leave extra zoom off while checking for blocked actions. MA Maps does not change your companion's zoom settings.

## Features

- Reveals supported unexplored surface maps with the client's original-resolution artwork. Optional blue tint distinguishes unexplored areas. This is visual only: it does not award exploration credit or XP.
- Category-colored, framed icons have four sizes (16, 20, 24 and 30).
- Flight masters, inns, trainers, banks, auctions, repairs, stables, docks, zeppelins, lifts, the tram, portals, dungeon entrances, vendors, spirit healers, quest givers, and guild/PvP/appearance services.
- Each location has its own marker. Use **Browse this map** to find nearby or overlapping services.
- Search names and filter categories or factions. Continent and world views show travel and dungeon markers. Zoom into a zone for services.
- Click a location to set a TomTom waypoint, with Blizzard waypoint support as fallback.
- Does not replace native quest markers, edit map CVars, control combat, or modify exploration state.

## Install

Copy **MAMaps** to your WoW Forever `Interface/AddOns` folder. Fully exit and restart WoW for initial installation. Updates to an existing installation can usually be loaded with `/reload`.

Map reveal, travel points and the built-in entrances work without QuestieDB. **QuestieDB** supplies service NPCs and additional entrance data. Questie corrections are respected when Questie is installed. TomTom is optional for navigation.

## Coverage and limitations

This is a known-location atlas, not live tracking. Locations may contain phased, moved, faction-restricted, or unavailable NPCs. Flight markers do not imply you have unlocked the route. The flight list includes special druid stations. The source data cannot guarantee every custom-server location; new maps without artwork metadata remain unchanged. Native dungeon/quest icons are retained and may coexist with MA markers; turn off the relevant MA category if another addon already supplies it.

Service indexing happens in small batches and pauses in combat. `/mamaps status` reports progress or an indexing error. The footer reports coverage for the map being viewed. No external network requests are made by the addon.

Use the scrollbar in the filter panel for all categories and marker-size controls. Right-click an MA marker to toggle the panel.

Validation: Lua syntax and mocked lifecycle/data/rendering tests; a live in-game visual check is still needed.

0.1.6: Vendor stock from QuestieDB is searchable by item name. Click a pin or Browse this map for service details, full known stock and a waypoint. Vendors can be enabled in MA Maps filters. QuestieDB must be enabled for city services; database stock is not a guarantee of current availability. /mamaps refresh rebuilds the service index.

0.1.6: Services use individual pins at their projected coordinates, with no proximity grouping or position offsets. Nearby pins can overlap; zoom and category filters help in crowded cities.

0.1.6: Optional High Fidelity World Map companion provides detailed terrain. MA Maps offers Terrain HD / standard and Terrain settings buttons. Service pins draw above terrain. The companion owns exploration rendering while loaded. Its zone fog is switched off once on initial setup if MA reveal is enabled.
