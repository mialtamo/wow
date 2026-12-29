# MA add-ons · Development handoff

[Project directory, versions and commands](README.md#project-directory) · [Repository](https://github.com/mialtamo/wow) · [Code baseline for these notes](https://github.com/mialtamo/wow/commit/8bdddf46f21a9ac4372a6860d4c27c4149043618)

## Start a new chat from any computer

Paste this into the new chat and add your request at the end.

> Work in https://github.com/mialtamo/wow. Read the current chat-handoff.md and README.md on main, then the affected add-on's .toc and the files that implement the feature. Find what already exists before editing. Extend the current implementation, preserve saved settings and unrelated behavior, and check the relevant regression cases in the handoff. Tell me what changed, what was tested, and what still needs an in-game check. My change is …

Use the latest code on `main` or the specific work branch named in the request. The baseline link above is for comparison. In a browser-only session, open the project in GitHub and use **Go to file** or repository search to find the functions below. This repo contains the 12 installable projects. A fresh checkout and Git are enough to edit and package them. Live testing requires WoW Forever.

**Current checkpoint.** [MA Unit Frames 0.1.59](#ma-unit-frames-and-hunter-controls) removes idle cleanse labels and sizes the click area to the native debuff display. Simulated checks passed. Live checks are pending for cleansing, hawk timers, [MA Maps 0.1.14 character quest markers](#ma-encounter-and-ma-maps) and [MA Hunter Tracker 0.2.6](#ma-hunter-tracker).

[Find a feature](#find-the-existing-implementation) · [Hunter and party frames](#ma-unit-frames-and-hunter-controls) · [Bags](#ma-inventory) · [Nameplates and maps](#ma-encounter-and-ma-maps) · [Build a ZIP](#edit-verify-and-package-from-a-fresh-checkout)

## Find the existing implementation

Start with the folder's **matching `.toc`** for the release version, load order, dependencies and saved-variable names. Some older `README.txt` files describe the initial release first. Check the latest code before relying on those notes. Search for the visible label, slash command or event to find the owning function.

| If the request is about… | Start here | Keep in mind |
| --- | --- | --- |
| Overhead nameplates, threat, target markers, quest drops or floating damage | [MA Encounter](AetherEncounter/) · `Core.lua` has `UpdateNameplate`, `UpdateSimplePlate` and `UpdateAssistLabel`. | Check both Fancy and Simplified styles. See the layout notes below. |
| Hunter tracking, live matches or spawn waypoints | [Live tracking](AetherHunterTracker/AetherHunterTracker.lua) · `ActiveTracking`, `CandidateUnits`, `ScanUnits`, `Refresh` and [spawn scouting](AetherHunterTracker/Scouting.lua) · `Scout`, `Step`, `MarkSpawn` | Run `/aht status` with the panel open. Keep live matches separate from recorded sites. [Checks and limitations](#ma-hunter-tracker) |
| Bags, equipment, stats, sorting, item use or the inventory opening itself | [MA Inventory](AetherInventory/) · `UI.lua` handles events, layout and interactions. `Data.lua` builds the physical bag snapshot. | Search `QueueInteractionInventory` for vendor, bank, auction, trade and mail issues. See the inventory notes below. |
| Up/Down chat recall | [MA Chat](MAChat/Core.lua) · `remember`, `arrow`, `apply`, `scan` | Keep the draft when navigating back down. Recall must never send a message. Check `/machat debug`. |
| Meter totals, healing, shares, breakdowns or windows | [MA DPS](MADPS/) · `Data.lua` handles sessions, `MatchHealing` and `DualShare`. `UI.lua` handles `M.Details`, `M.Layout` and `M.Refresh`. | The two share values are damage and healing. Compare `/madps preview` with `/madps live`. Unavailable values should stay distinct from zero. |
| Looking for Group listing or tooltip | [MA Group Finder](MAGroupFinder/Core.lua) · `MA.EnhanceEntry`, `MA.EnhanceTooltip` | Extends the native browser. Leave invites and selection with Blizzard. Reopen the browser after `/malfg on` or `/malfg off`. |
| Empty loot popups | [MA Loot](MALoot/Core.lua) · `check`, `stop` | Two initial zero-count checks, 0.15 seconds apart. Leave combat, Shift-held, unreadable and nonempty loot alone. |
| Map reveal, overlapping pins, quest priority, terrain or services | [MA Maps](MAMaps/) · `Map.lua` draws overlays. `QuestPriority.lua` checks overlap. `Data.lua` resolves locations. `Terrain.lua` coordinates optional terrain. `UI.lua` handles controls. | `/mamaps status` reports quest providers, fallback counts, filters, map ID, pins, quest overlap and pause state. Preserve purple dungeon markers above terrain. |
| Pet buttons, stance, Bite, autocast or mounted use | [MA Pet Bar](MAPetBar/Core.lua) · `layoutButtons`, `rememberLayout`, `restoreLayout`, `mountedRoute`, `biteClick`, `timeBite` | This owns the pet action bar. The hawk timers beside the player's portrait belong to MA Unit Frames. |
| Reviewing gray or green quests | [MA Quest Cleanup](MAQuestCleanup/Core.lua) · `candidates`, `refresh`, `abandon` | Preserve exclusions, review and confirmation. Test by cancelling before abandonment. |
| Player, pet, party, target or focus frames | [MA Unit Frames](MAUnitFrames/) · `Core.lua` creates and refreshes frames, binds clicks and manages preview. | `/mauf` opens setup. See the feature files and hawk test below. |
| Merchant stock search or sorting | [MA Vendor](MAVendor/Core.lua) · `refresh`, `draw`, `show` | Search uses the merchant's original item index. Clicking a result tells you the native page and slot. The player's bags at a merchant belong to MA Inventory. |

## Changes most likely to affect another feature

### MA Hunter Tracker

**0.2.6** addresses the empty list seen while tracking beasts near the Marshlands in Un'Goro. WoW can draw minimap dots well beyond the units it exposes to add-ons. Preserve the two separate lists. A mapped site is a place to look and cannot confirm a live spawn. Track Hidden uses only visible candidates.

- The live scanner reads nameplate events, modern and legacy plate fields, targets, focus and mouseover. It can use a readable NPC ID to recover a missing creature type. Check [CreatureTypes.lua](AetherHunterTracker/CreatureTypes.lua) and the [source notice](AetherHunterTracker/SPAWN-DATA.md) before changing the ID list.
- QuestieDB is optional. The first lookup builds a category index in short batches while the panel is open outside combat. Keep the manifest load order. The saved `AetherHunterTrackerDB.spawnRange` values are `minimap` (default), `300`, `600` and `off`. The list shows at most eight distinct NPC IDs with the nearest recorded point for each.
- Local simulations covered all eight modes, legacy and current nameplates, restricted fields, missing QuestieDB, combat deferral, changing zones and range, and waypoint placement. At map 1449, 60.0, 55.5 with a simulated 200-yard radius, the installed QuestieDB 1.1.17 records yielded four beast types with zero live matches. Venomhide Ravasaur pointed to 62.7, 53.3. Real results vary with position, zoom and database version.
- **In-game check** — With QuestieDB enabled, use `/reload`, activate Track Beasts, then open `/aht show` outside combat. Verify that Possible Spawns appears before a nameplate does, a site sets the expected waypoint, and targeting a beast updates the live count. Cycle **Options → Spawn sites** through all four modes. Check Track Hidden and confirm live tracking still works with QuestieDB disabled. For an empty list, run `/aht status` with the panel open and check the map, radius and mapped count.

### MA Unit Frames and hunter controls

- In [Core.lua](MAUnitFrames/Core.lua), check `bindHeal`, `bindCast`, `addPartyPet`, `updatePartyGlow` and `updatePartyManaGlow` before adding click targets or indicators. A low-mana glow belongs only on active mana users. Test a warrior and a druid in Cat Form.
- `CleanseAlerts.lua` and `BuffMaintenance.lua` handle different actions. Show cleanse alerts for applicable ailments the player can remove. Keep multiple maintenance buffs per member and right-click assignment outside combat.
- `GearScore.lua` handles inspection (`/mauf gsdebug`). `ComboPoints.lua` handles combo points. `AudioAlerts.lua` and `NativePartyAudio.lua` handle voice and native alerts. Check `/mauf audiocheck` and `/mauf audiohistory` after a fight. A successful test sound alone does not verify live alerts.
- [Hawks.lua](MAUnitFrames/Hawks.lua) owns the two hunter timers. `sync` tracks summon slots. `attach` and `release` temporarily position Blizzard's own right-click buttons. `deadline` and `reconcile` combine game timing with the 18-second cast estimate. Keep estimated rows without a verified button display-only.
- In MA Pet Bar, preserve the user’s three rows of ten, custom order and hidden icons across pet changes and reloads. Check the recovery buttons with no pet, Mend Pet range and map layering. Test Bite on a native slot and an extra slot, including cooldown sweep and a single right-click autocast toggle. Use `/mapet bite` and `/mapet mountcheck`.

**Pending live check — MA Unit Frames 0.1.59 party cleanses**

In 0.1.56 the invisible button stayed clickable after the artwork disappeared. In 0.1.57 a secure button nested inside a native aura slot lost clicks in game. [CleanseAlerts.lua](MAUnitFrames/CleanseAlerts.lua) now parents each secure spell button directly to the party frame. Keep the native aura display separate and mouse-disabled. Only the normal button handles clicks and spell tooltips. Each distinct cure reserves one row six UI units to the right, with the pet below.

In 0.1.58 the combat visibility driver and fallback for unreadable auras kept dim buttons up even on healthy members. Version 0.1.59 removes both and the visibility polling in Core.lua. A filtered native aura group reserves at most one element per spell. The secure button uses `DisableUntrustedLayoutScriptsTemplate` and follows the group's bounds. The one-unit inset collapses the empty 1×1 layout. Keep the button independent of the aura hierarchy and let the client size it without measuring restricted values. See Blizzard's [aura group layout](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_AuraContainer/Blizzard_CustomAuraContainer.lua) and [flow layout](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedXMLBase/AnchorUtil.lua).

The local simulation reproduced the idle hit area on 0.1.58 and checked empty and active bounds, shared and distinct spells, combat transitions, party changes, pets and previews on 0.1.59. Live confirmation is still needed for native resizing and secure casts.

1. After `/reload`, close the layout preview. Check that healthy members have no dim labels, hover tips or click areas, both before and during combat.
2. With an enemy targeted, left-click **Cleanse Now**. Verify the correct party member receives the spell, the target stays unchanged and the click area disappears after the last matching debuff clears, even during combat.
3. Check paladin Cleanse with multiple ailments, separate druid cures, a party pet's target and heal clicks, and a member leaving. Confirm preview alerts are inert.

**Pending live check — MA Unit Frames 0.1.56 hawk timers**

The 0.1.55 handler ignored a successful Summon Hawk cast once either row had a slot. Stale or restricted timing then left the previous countdown running. Version 0.1.56 refreshes the oldest timer on a recast at capacity and reconciles the result with later slot updates. The original local simulation passed. Its harness is outside this repo.

1. Summon two hawks six seconds apart. When their timers read roughly **6s and 12s**, cast again. Expect **18s and 12s** in the same rows.
2. Six seconds later, recast again. Expect roughly **12s and 18s**. Check that a late update neither resets both rows nor rolls back a refreshed timer.
3. Right-click either hawk. Only that summon should disappear. Refill the vacant row, then dismiss the other hawk first. The last dismissal or expiry should hide the panel. The regular pet should be unaffected.
4. Repeat in combat and after `/reload`. Preview must remain display-only. Record the version, event order if known, expected result and actual result if any check fails.

### MA Inventory

- **Sorting and stacks.** [Sorting.lua](AetherInventory/Sorting.lua) is intentionally inactive. `sortBags`, `queueAutoSort` and `runQueuedAutoSort` in [UI.lua](AetherInventory/UI.lua) use Blizzard sorting. Keep the delay and avoid triggering sorts on hover. [Convenience.lua](AetherInventory/Convenience.lua) owns virtual grouping, smallest-stack selection, expansion, actual partial-stack merges and quick outfits. Free space always counts physical slots. Test Auto-Merge separately from Auto-sort.
- **Clicks and interactions.** [ItemButton.xml](AetherInventory/ItemButton.xml) inherits Blizzard's container button. Preserve native right-click use and secure scrolling. Keep bank purchases and vendor item use on native handlers. If a click is blocked, capture `/aiusecheck` and inspect `ItemUseDiagnostics.lua`. Check food, a recipe, a vendor visit, bank, auction house, mail and trade. Killing a mob alone should never open the bags.
- **Character pages.** `Stats.lua` owns stat values and hover details. `CharacterView.lua` controls model rotation and zoom. Test Gear → Stats → Reputation → Stats, closing and reopening, item locks across equip/unequip and search clearing on close.
- **Cleanup.** `JunkDeletion.lua` contains the manual review path. The client previously blocked `DeleteCursorItem()`. Keep background deletion disabled and avoid automatic retries. Use a non-destructive review when testing.

### MA Encounter and MA Maps

- **MA Maps 0.1.14 character quests.** Keep the default-on **Fill missing quest markers** filter (categories.questMap) separate from the optional **Quest givers (all levels)** atlas (categories.quest). QuestPriority.lua reads the current character's [quest locations](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedMapDataProviders/QuestDataProvider.lua) and [quest offers](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedMapDataProviders/QuestOfferDataProvider.lua). Prefer destinations to starting NPCs, skip hidden and completed offers, and yield to visible quest pins by ID or overlap. Never save live quest points in the shared settings. Map.lua keeps them separate from cached atlas projections. Core.lua queues quest changes for the open map. Data.lua retries an unavailable QuestieDB and listens for late loads and NPC corrections. Each rebuild publishes a complete NPC list and discards superseded batches.
- **Character switch check.** Simulations covered late or absent providers, per-character quest changes, delayed offers, focused quests, turn-ins, optional filters, overlapping pins, and replacing an in-flight index. In game, check two characters with different quests on the same zone map, including an immediate open after login. Confirm that accepting or turning in a quest updates the map, existing pins stay clickable, and toggling the fallback preserves all-level filters. Check /mamaps status with the map open. Questie and QuestieDB can be disabled per character. The fallback only draws locations WoW supplies.
- **MA Maps 0.1.13 quest priority.** In `Map.lua`, MA quest givers draw above dungeons, then other services. Leave the all-level quest giver filter optional. [QuestPriority.lua](MAMaps/QuestPriority.lua) reads visible quest objectives, offers, hubs, Questie placements and Shortest Path Forever quest stops. MA's overlay sits above the entire map, so it hides only overlapping MA buttons to let the original quest handle clicks. Keep the underlying records at their exact coordinates and accessible in **Browse this map**.
- **Overlap checks.** Simulated cases covered hidden or unavailable quest markers, Questie manual services, reused buttons, combat and restoring pins after zoom. A comparison with exhaustive overlap checks passed for 247 services and 92 quest markers at four zooms and four sizes. In game, check that an overlapping quest receives hover and click, that the covered service is still in Browse, and that zooming in or hiding the quest restores the service. Use `/mamaps status` to check the hidden count.

- **Plate geometry.** [NativeDetails.lua](AetherEncounter/NativeDetails.lua), `DebuffRow.lua` and `RaidMarker.lua` share limited space. Check selected and unselected players and enemies. Markers go above the arrow and any warning text. Keep **Ready to Attack You** in place. Check **AGGRO ON YOU** with zero and several debuffs, then check quest progress directly below it. Avoid measuring restricted native anchors.
- **Plate behavior.** `PlateClicks.lua` and `PlateMenu.lua` handle targeting and the native menu. Verify setting and clearing a marker. `QuestDrops.lua` uses quest data and native objective text. `SideDamage.lua`, `PvPBadge.lua` and `CurseWarning.lua` own their respective indicators. Use `/ae platecheck`, `/ae questcheck`, `/ae assistcheck`, `/ae damagecheck` or `/ae damagetest` for the affected feature.
- **Maps.** Preserve the independent overlay in [Map.lua](MAMaps/Map.lua). Let terrain wait for zoom data, keep pins available when the canvas is ready and pause overlays in combat and Edit Mode. Avoid changing Blizzard's provider list, pin pools or zoom tables. Check world, continent and zone views with and without the optional terrain add-on. Preserve [data credits](MAMaps/CREDITS.md) and the [skinning data notice](AetherEncounter/SKINNING-DATA-NOTICE.md).
- **MA Maps 0.1.12 travel markers.** Package [TravelIcons.tga](MAMaps/TravelIcons.tga) alongside `Map.lua`. Its four 64 × 64 tiles run left to right in boat, zeppelin, lift and tram order. `setTravelIcon` uses the boarding name because boats and zeppelins share a description in `TravelData.lua`. Other current travel records are lift endpoints, including Freewind Post. When reusing a button for another category, `setService` must reset its texture coordinates and hide the fallback letter.
- **Map verification.** Simulations covered all 41 transport records at all four sizes, filter changes, pin reuse and 42 built-in dungeon entrances. In game, use `/reload` and `/mamaps status` to check the version. Look for a sailboat at a dock, then switch to a map with a purple dungeon marker. Check that the artwork is visible, tooltips and waypoints work, and the icons survive zoom and filter changes. If only letters appear, check that the new texture was installed.

## Edit, verify and package from a fresh checkout

Run these commands in a terminal with Git. On an existing checkout, check for local edits and pull the intended branch with `git pull --ff-only` before starting. If you need to bring work back to this computer, pull the published changes in your existing checkout and copy the affected folder into the game.

```sh
git clone https://github.com/mialtamo/wow.git
cd wow
git status --short --branch
git log -1 --oneline
git grep -n -F 'CreateHawks' -- MAUnitFrames
git log -5 --oneline -- MAUnitFrames/Hawks.lua
```

1. **Preserve compatibility.** Use **MA** in player-facing text. Keep `AetherEncounter`, `AetherHunterTracker`, `AetherInventory` and `MAUnitFrames` as the actual folder names. Preserve existing database keys, per-character scope, bindings and media paths. Use the WoW Forever client target in each manifest (interface `16001` at import). Register new Lua/XML files in load order.
2. **Reuse the module's safeguards.** Check for secret values before comparisons, arithmetic or formatting. Keep unavailable data distinct from zero. Configure protected buttons outside combat and preserve secure click paths. Avoid writing to Blizzard action handlers. Test entering and leaving combat.
3. **Check the change.** Inspect `git diff` and `git diff --check`. If a compatible Lua compiler is installed, run `luac -p MAUnitFrames/Hawks.lua` for each changed Lua file, substituting its path. Syntax checks cannot validate WoW events or protected clicks. The source import verified 12 manifests, 46 file references and 44 Lua files. The original machine's test tools, saved settings and personal logs are outside the repository.
4. **Prepare a release.** Update the affected `.toc`, current version strings, [project directory](README.md#project-directory) and relevant change notes. Search for the previous version in that folder and keep historical changelog entries intact. Review `git diff --cached` before committing. Keep account data, `WTF`, logs, backups and local test captures out of this public repo.
5. **Make a ZIP from a commit.** The command below packages only the committed files in one project. Substitute the correct folder and version. Uncommitted edits are excluded.

```sh
git archive --format=zip --output=../MAUnitFrames-0.1.59.zip HEAD MAUnitFrames/
```

Extract into `World of Warcraft/_forever_/Interface/AddOns/`. Check for exactly one project folder around the manifest, for example `AddOns/MAUnitFrames/MAUnitFrames.toc`. Back up a locally modified installation before replacing it. For an already enabled add-on, use `/reload` and verify the displayed version. A GitHub update does not install itself on another computer.

## Leave the next chat a useful checkpoint

Update this handoff with the feature, affected files, decisions worth preserving, checks actually run and the next unverified step. When publishing changes for another computer, push the intended branch to GitHub and record the branch and commit in the next chat. Check that the remote branch contains the changes before switching computers. If a session only produced a local patch, say so explicitly.
