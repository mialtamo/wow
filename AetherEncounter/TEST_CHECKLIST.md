# First in-game acceptance test for v0.3.1

**Not yet completed in a real WoW Forever client.** Use the steps below and report issues before treating it as a finished addon.

1. Enable addon. Confirm you see `Aether Encounter: v0.3.1 loaded` in chat.
2. `/ae test` and drag sample panels. Check that actual ornate art renders and the sample portraits, health bars and badge shapes align.
3. `/ae style normal`, `/ae style rare`, `/ae style elite`, `/ae style boss`, `/ae style epic` and verify tier icons and themes.
4. `/ae lock`, target any monster. Verify target name/level/health and classify normal vs elite correctly.
5. Send pet to attack a monster. Confirm implied target becomes your pet when the monster targets it. It may be unavailable for some enemies.
6. `/ae glow` toggles flashes when health changes. Check that the flash is brief; ambient and low-health cues should not obstruct health text.
7. With your existing Forever Frames enabled, verify Blizzard XP bar and existing target/player frames are not hidden by Aether Encounter.
8. Turn off another full nameplate replacement if installed, press V, then `/ae plates`. Check that Aether artwork follows floating enemies and click-targeting still works.
9. `/ae plates` again and verify the original nameplates remain intact.
10. `/ae player` and `/ae pet` to see matching additional frames, then turn them off to remove duplicates.
11. Reload the UI. Check drag positions and toggles persist.
12. If any Lua error occurs, enable `/console scriptErrors 1` and capture the exact error text and a screenshot.

## Specific v0.3.1 regression test

1. `/ae test` places five sample HUD windows at fixed positions; they are **not** mob overhead nameplates.
2. Type `/ae heads`; HUD sample windows should immediately disappear.
3. Press V and walk past two separate hostile mobs, then move the camera. Each Aether frame must track its own mob overhead, independently.
4. Use `/ae platecheck` and verify its visible-token count and attached-overlays count.
5. For other players outdoors use `/ae friendly on` and enable friendly nameplates; no overlay should be attached to your own personal resource display.
6. Retarget enemies and fight; portrait/HP should update but no frame should teleport over your player.
7. `/ae hud on` should bring back a separate fixed-screen target HUD, without changing overhead placements.
8. Disable `/ae plates` and confirm that Blizzard's clickable nameplates are intact.

## v0.3.2 reported bugs

1. Stand near a hostile Strigid Owl. With `V` and `/ae heads` enabled, wait up to 1 second. Confirm the owl receives an ornate frame.
2. Stand near a friendly player with `/ae friendly on`. Check that Blizzard's native display name and original health bar do not bleed through the ornate overlay.
3. Check `/ae platecheck` shows a native-suppressed count matching overlays attached outside combat.
4. Click the enemy's new custom overhead plate. Confirm target selection still works.
5. Enter and leave combat; confirm no Lua errors and all enemy health bars remain visible.
6. `/ae plates` disables overlays, and the original Blizzard nameplate graphics return.
7. Verify the full RP/display name is used when Blizzard exposes it; if only base character name is available, do not invent a name.
8. Test with another nameplate addon disabled, to isolate conflicts.
