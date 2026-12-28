# MA Add-ons for WoW Forever

Each project below is a separate add-on. Pick the ones you want, or install all 12.

## Installation

1. [Download the repository ZIP](https://github.com/mialtamo/wow/archive/refs/heads/main.zip) and extract it.
2. Open `wow-main` and copy the project folders you want into `World of Warcraft/_forever_/Interface/AddOns/`. Keep the folder names exactly as shown below. For example, the MA Unit Frames manifest should end up at `AddOns/MAUnitFrames/MAUnitFrames.toc`.
3. Enable the add-ons in WoW. For an update to an already loaded add-on, type `/reload`.

## Project directory

| Add-on | Folder | Version | Command | Features |
| --- | --- | --- | --- | --- |
| MA Chat | [MAChat](MAChat/) | 0.1.2 | `/machat` | Recall sent messages with the arrow keys |
| MA DPS | [MADPS](MADPS/) | 0.1.7 | `/madps` | Damage, healing and spell breakdowns |
| MA Encounter | [AetherEncounter](AetherEncounter/) | 0.3.140 | `/ae` | Nameplates, quest objectives and combat text |
| MA Group Finder | [MAGroupFinder](MAGroupFinder/) | 0.1.0 | `/malfg` | Class and level details in group listings |
| MA Hunter Tracker | [AetherHunterTracker](AetherHunterTracker/) | 0.2.6 | `/aht` | Live matches and optional QuestieDB spawn waypoints |
| MA Inventory | [AetherInventory](AetherInventory/) | 0.5.101 | `/ai` | Character equipment, stats, bag filters and sorting |
| MA Loot | [MALoot](MALoot/) | 0.1.0 | `/maloot` | Close empty loot windows |
| MA Maps | [MAMaps](MAMaps/) | 0.1.13 | `/mamaps` | Map reveal, quest priority, services and travel markers |
| MA Pet Bar | [MAPetBar](MAPetBar/) | 0.1.46 | `/mapet` | Customizable pet action bar |
| MA Quest Cleanup | [MAQuestCleanup](MAQuestCleanup/) | 0.1.0 | `/maqc` | Review and abandon gray or green quests |
| MA Unit Frames | [MAUnitFrames](MAUnitFrames/) | 0.1.56 | `/mauf` | Player, target, pet and party frames |
| MA Vendor | [MAVendor](MAVendor/) | 0.1.0 | `/mavendor` | Search and sort vendor stock |

MA Encounter, MA Hunter Tracker and MA Inventory retain their original folder names for compatibility. The `.toc` file in each folder lists its version and dependencies. See the [MA Maps credits](MAMaps/CREDITS.md), [MA Hunter Tracker data notes](AetherHunterTracker/SPAWN-DATA.md) and [MA Encounter skinning data notice](AetherEncounter/SKINNING-DATA-NOTICE.md) for bundled data sources and licenses.
