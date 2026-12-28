# MA Hunter Tracker

Enable a hunter tracking ability, then open the tracker with `/aht`. For example, turn on **Track Beasts** and open **Options → Spawn sites** to look for beasts farther away.

## Reading the list

- **Live matches** shows matching units WoW makes available through nameplates, targets and mouseover. A row can set a waypoint if the client supplies the unit's position. Rare, elite and boss units have orange badges.
- **Possible Spawns** shows the closest recorded site for each of up to eight matching NPC types in your current zone. Distance and compass direction refer to that site. Click a row to set a waypoint or get map coordinates. A creature may have moved, been killed or never spawned on your layer.
- **Track Hidden** lists only visible candidates the game has revealed. It never suggests spawn sites.

WoW Forever does not provide an add-on list of the minimap's tracking dots. A dot may appear outside live tracking range. Mapped sites can help you find a place to look even when live matches are zero.

## Setup

Copy `AetherHunterTracker` into `World of Warcraft/_forever_/Interface/AddOns/`. Enable **QuestieDB** for mapped sites. Live tracking also works on its own. For an update, use `/reload`.

Click **Options → Spawn sites** to cycle through Minimap, 300 yd, 600 yd and Off. Minimap follows the minimap view radius when available and defaults to 300 yd otherwise. Leave the window open briefly outside combat for the first lookup. You can move and resize the panel. The tracker remembers the range, layout and opacity across characters.

## Commands

- `/aht` or `/huntertracker` toggles the window. Use `/aht show` or `/aht hide` to set its state.
- `/aht status` reports the version, active tracking, available units, map and spawn search.
- `/aht minimal` toggles the compact view. `/aht opacity 65` sets the panel to 65% opacity.

See the [data notes](SPAWN-DATA.md) and [release history](CHANGELOG.txt).
