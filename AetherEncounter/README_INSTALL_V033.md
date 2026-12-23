# Aether Encounter v0.3.3 for WoW Forever

Experimental, original EQ2-inspired ornate unit and nameplate visual addon.

## Install or update

Close WoW Forever. Extract the ZIP so that the folder `AetherEncounter` sits directly under:

`World of Warcraft\_forever_\Interface\AddOns\AetherEncounter\`

Then restart WoW Forever and ensure Aether Encounter is checked at character selection.

## Controls

- `/ae` or `/ae options`: Open the settings window (NEW).
- Nameplates > Overhead frames: toggle the ornate nameplates.
- Nameplates > Hide original nameplate art: hide native healthbar/name text when the ornate frame is attached.
- Overhead nameplate size: slider, from 0.40 to 1.20; default 0.58 (~170 UI px).
- Player and combat > Pulse edges during combat: on/off.
- Glow intensity: slider, 0 to 1.
- `/ae heads`: enable overhead frames and close the fixed target preview.
- `/ae friendly on`: add friendly player nameplates if enabled in Blizzard settings.
- `/ae platecheck`: diagnostic for attached overhead frames.
- `/ae test`: separate fixed-position sample frames.

Enable enemy nameplates with `V`; friendly with `Shift+V`.

## Testing

Stand near a hostile mob and a friendly player, and verify each unit has a single decorated nameplate, with no white rectangular artifacts. Enter combat to test pulsing glow. If artwork overlaps with native nameplates, try turning **Hide original nameplate art** off/on out of combat and send a screenshot. The overlay still depends on Blizzard's own visible nameplates.

Only Lua syntax and offline mock initialization/commands have been validated. Combat-nameplate rendering, visual layering, nameplate-scale units and 12.x secret restrictions need live-client testing. This addon does not change Blizzard's XP bar or SavedVariables stored by other addons.
