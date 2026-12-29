MA Unit Frames 0.1.3
/mauf automatically opens draggable layout samples over live frames. Live mode stays enabled. Close settings to lock layout and hide samples. Layout editing closes on combat entry.
Player/pet XP and native frame replacement retained.

0.1.4: Larger portrait, fuller health/power bars with values, unit level, compact XP placement. Cast text below the frame; aura row moves down while casting.

0.1.5: Player and pet XP labels include rounded percentage beside current / required XP.

0.1.6: Display restricted aura icons directly; legacy buff/debuff fallback. Up to 12 buffs and 12 debuffs in compact rows below each frame.

0.1.7: Live buffs/debuffs use Blizzard CustomAuraContainerTemplate for secure combat updates, with native cooldown sweeps and stack counts. Preview remains sample data. Aura rows leave space for cast text.

0.1.7: Live buffs/debuffs use Blizzard CustomAuraContainerTemplate for secure combat updates, with native cooldown sweeps and stack counts. Preview remains sample data. Aura rows leave space for cast text.

0.1.8: Larger spaced aura icons, small duration labels below icons, separate debuff rows. Native countdown overlay disabled; secure duration bindings retained.

0.1.9: Aura row sits directly below the frame and shifts down only for active cast text.

0.1.10: Player unit names display Name | Class; non-player units retain their names.

0.1.11: Name | Class | GS. MA score sums item levels of 17 combat equipment slots (no shirt/tabard/ammo); two-hand weapons count twice. Not class-weighted or a standard third-party GearScore. Other players require inspection; cache expires after 2 minutes.

0.1.12: MA weighted GS = sum(item level x quality multiplier x slot weight). Quality: poor .5, common .75, uncommon 1, rare 1.2, epic 1.4, legendary/artifact 1.6, heirloom 1. Major armor 1; shoulders/belt/boots/gloves .75; jewelry/bracers/cloak .55; trinkets .7. Weapons 1 each, two-hand 2; ranged .6. Hunters: melee .6 each, ranged 2. Empty slots zero. Not a class-stat or dungeon-readiness rating. Auto-inspection limited to visible player frames outside combat, one request per five seconds, ten-second timeout; manual inspection takes priority; cache two minutes. No automatic ClearInspectPlayer calls.

0.1.13: /mauf click ability accepts exact spell name or ID. Save/Clear outside combat. Secure left-click spell action on target/focus-related frame units. Bound strip stays visible even when no cast is active, preserving secure combat interaction. Preview samples do not cast. Pet ability targeting follows native spell behavior.

0.1.14: Match Forever native CanInspect(unit,true); retry scoring received gear while item details load. /mauf gsdebug reports inspection state.

0.1.15: Tighten aura icon spacing from 10 to 5 pixels while keeping duration text below icons.

0.1.16: Reduce aura icon gaps to 3 pixels.

0.1.17: Separate player-heal and own-pet-frame heal spell settings. Secure health-bar left-click heals assistable units; hostile/unbound clicks target normally. Name/portrait clicks unchanged. Blank input clears a binding. Configure outside combat; preview does not cast.

0.1.18: Cast progress meter with remaining seconds; channels drain. Restricted duration values go to native widgets. Existing secure click button remains above the visual meter.

0.1.19: Four matching party frames with portraits, class/GS, health/power, cast timers and native auras. Drag any party preview in /mauf to move the entire group; one shared saved position. Party frames use secure visibility and hide in raids, leaving raid UI unchanged. Health-click uses the configured player heal. Party frames do not bind the offensive cast-area ability. Native party frames restored when live mode is off.

0.1.20: Individual party frames glow red below 30% health, clearing at 30% or above and at zero health. Native health color curves support restricted combat values; safe public-health fallback. Party 2 demonstrates the warning in /mauf. The shared group anchor never glows.

0.1.21: Replace hard low-health outlines with a feathered rounded halo, pulsing every 1.2 seconds. Only the affected party member halo animates; text and bars remain steady. Party 2 preview demonstrates it.

0.1.22: Separate health visibility on the halo parent from animated child opacity. Healthy frames remain invisible throughout every pulse; new halo parents start transparent.

0.1.23: Reduce native buff/debuff icons from 24 to 20 pixels, retaining readable duration text and three-pixel gaps across all unit frames.

0.1.24: Pet happiness icon beside the level in the pet header. Native happy/content/unhappy icons with mood and damage tooltip; hides when happiness is unavailable. Preview shows Happy.

0.1.25: XP-bar hover tooltip reuses Blizzard exhaustion/XP tooltip builder where available, with safe fallback, XP remaining and banked rested XP. Pet XP shows pet progress only.

0.1.26: Player XP bar shows a blue rested-XP extension from current XP to current+banked rested XP, capped at this level, with an endpoint tick. Preview demonstrates the extension. Pet XP is unchanged.

0.1.27: Right-click a removable buff below your player frame to cancel it using Blizzard native aura handling. Left-click does not cancel buffs. Debuffs and other units are not configured for cancellation.

0.1.55: Hunters can right-click a hawk icon or its timer next to the live player frame to dismiss just that hawk. Each icon uses the corresponding Blizzard summon button. Preview and estimated timers without a verified button are display-only.

0.1.56: Recasting Summon Hawk with both hawks active refreshes the oldest timer in place. MAUF checks the game's remaining time and uses an 18-second estimate when the update is delayed or restricted. Each hawk keeps its own right-click control.

0.1.57 brings Cleanse Now beside the party plate. The alert and its click area hide together when the ailment clears. Hover for the debuff. Party pets have their own space below the cleanse controls.

0.1.58 restores the direct party click for Cleanse Now. During combat or restricted debuff visibility, a dim spell label marks each usable click area. A bright alert indicates a matching debuff. Hover to see the spell. Each distinct cure has one button.

0.1.59 removes idle cleanse labels. Cleanse Now and its click area follow the matching debuff, including during combat. A shared cure stays available until its last matching debuff clears.
