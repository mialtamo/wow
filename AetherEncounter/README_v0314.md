# Aether Encounter v0.3.14

## Hostile versus neutral mob cue

- Overhead NPC nameplate health bars are tinted red when WoW Forever reports the mob as hostile or unfriendly to the player.
- Neutral NPC bars are tinted green.
- Friendly player and pet plates keep their established colors; unknown reactions keep the default bar tint.
- Gray bars for mobs tapped by another player remain gray and take priority over this cue.

The classification uses `UnitReaction("player", unit)`. This reflects the mob's current faction reaction; unusual NPC behavior may not perfectly match its actual aggro rules. Verify with hostile and neutral NPCs in game.

## Install

Replace the existing `AetherEncounter` folder with the one from `AetherEncounter-0.3.14.zip`, then reload the interface. No game UI was used to validate this build.
