# Aether Encounter v0.3.12

## Tap denied health bars

- Hostile mobs that WoW Forever reports as `UnitIsTapDenied(unit) == true` now have gray health fills instead of turquoise/green. This means the tap belongs elsewhere and this character is not eligible for normal kill/loot credit.
- Shared-credit mobs remain normally colored when the API indicates they are not tap-denied.
- Friendly players, player-controlled units and pets are not grayed out.
- Color automatically returns to normal when a unit is no longer tap-denied, including recycled nameplates.
- Implemented for overhead plates, fixed-target health, and nearby enemy list using `bar_tapped.tga`.

## Player class tags

- Actual player nameplates receive a compact purple translucent plaque under the left side of the health bar, showing the localized class name.
- The class text and accent use Blizzard's default class colors: Druids orange, Mages light blue, Warlocks purple, etc.
- NPCs and pets get no class plaque.

## New controls

- `/ae` options: `Player class labels` and `Gray mobs tapped by others`, both enabled by default.
- Quick toggle: `/ae classlabels on|off` and `/ae tapgray on|off`.
- Raised the options window height and moved the bottom sliders to prevent overlap.

## Testing

Disable BetterNameplates before testing. Compare an untapped mob to one tagged by another player. Then approach a friendly Druid and confirm the label reads `Druid` in orange over a dark-purple tag. Neither behavior has yet been checked in the live WoW Forever client. If `UnitIsTapDenied()` returns a protected value, the gray logic conservatively leaves the standard color.
