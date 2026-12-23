# Aether Encounter v0.3.11

## Health percentage visibility

- The health-percentage label in overhead nameplates is now drawn in a dedicated frame above the filled health bar. It should remain visible whether the bar is full, partially filled, or almost empty.
- Increased percentage text outline to remain readable over bright green/cyan fills.
- Applied the same draw-order correction to fixed target/player/pet HUD bars and encounter-list bars.
- Retained all existing frame art, difficulty colors, dimensions, portraits, target chevrons, and position logic.

## Verify in WoW Forever

Keep BetterNameplates disabled. Overwrite the current AetherEncounter files, run `/reload`, and verify `/ae` says Version 0.3.11. Target an enemy at both full and partial health, and check the percentage is always on top of the bar fill.

This build was checked with static Lua parsing and layout assertions, but still needs visual validation in the actual game client.
