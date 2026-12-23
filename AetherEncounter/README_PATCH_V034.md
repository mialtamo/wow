# Aether Encounter v0.3.4: original nameplate bleed-through

## Installation
Close WoW. Extract the AetherEncounter folder into `_forever_/Interface/AddOns/`, replacing the existing folder. Launch WoW again. The addon should print `v0.3.4 loaded`.

## Validation
1. Go to a hostile creature, enable enemy nameplates with V.
2. Use `/ae heads`, then `/ae` and enable *Hide original nameplate art*.
3. Run `/ae platecheck` near the enemy.
4. Look at *ACTUAL native hidden*, *still visible* and *failed suppression*.
5. During combat observe whether the original yellow bar reappears behind the ornate artwork.
6. Target and click enemies to ensure click-to-target still works.

## Escape hatch
`/ae clean` restores the original Blizzard nameplate visuals. `/ae` lets you disable *Overhead frames* completely.

A nonzero failed-suppression count in combat suggests the client rejected opacity changes to protected frames. Do not assume an addon can bypass Blizzard's restrictions.
