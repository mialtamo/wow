# 0.3.140
- Large critical hits now appear between asterisks, like `*700*`, with the existing bold red style. Longer numbers stay on one line.

# 0.3.139
- Physical hits now appear orange. Critical hits appear red and large hits appear purple across all schools. Large critical hits use vivid red, a thick outline, larger type and a stronger pop.
- Updated `/ae damagetest` and increased spacing for the larger numbers.

# 0.3.138
- Pure Arcane damage appears in blue. Large and critical Arcane hits keep their size and animation. Use `/ae damagetest` to preview the blue 222.

# 0.3.137
- Serpent Sting and other pure Nature damage appear in bright green beside enemy nameplates. Critical and large hits keep their size and animation.
- Target an enemy and use `/ae damagetest` to preview the green 88 alongside the four previous styles.

# 0.3.104
- Increased default side damage size by 30%. Added saved Damage number size slider (0.75–2.00) beside the side damage toggle. Updates active numbers immediately and scales spacing with the text.

# 0.3.103
- Larger side damage: 28 normal, 32 large, 36 critical, 40 large critical; quick pop, outward/upward drift, longer highlight lifetime.
- Ivory normal, cyan large, gold critical, pink large critical. Large means >=1.75x recent normal-hit average after five readable samples per nameplate. Restricted amounts are never compared; their critical styling still works when the flag is public.
- /ae damagetest previews all four styles.

# 0.3.102
- Replaced native sideways preset with custom all-source damage numbers anchored to the right of Fancy and all Simplified frames.
- Secret damage amounts pass directly to text widgets. Bounded six-row display, cleanup on plate removal, and no target-token duplicate events.
- Native outgoing numbers disabled while side display is active; restored when off. /ae damagetest previews placement; /ae damagecheck reports received/rendered events.
- Corrected TOC version reporting.

# 0.3.101
- Corrected native damage-text style selection to Retail (1), matching the Forever-specific reference implementation.
- Added /ae damagecheck to report actual client settings versus the preset. Native movement still does not guarantee fixed left/right placement.

# 0.3.100
- Added Sideways damage numbers, enabled by default, using native directional movement and offset. Applies across all nameplate styles. Direction remains controlled by the game.
- Turning the option off restores prior movement settings, without overwriting later external changes.

# 0.3.99
- Try every verified tank target alias: focustarget, targettarget, and party/raid target. An existing but unreadable group token no longer prevents checking another route.
- Prefer public identity matches; pass restricted comparisons directly to native display evaluation.
- /ae assistcheck reports each available route and the combined match. Target the selected tank and /focus to keep the focus route available while fighting.

# 0.3.98
- Normalize public legacy 1/nil predicate results before opacity evaluation; never pass nil to the boolean-only native helper.
- Diagnostics report whether matching, attackability or death checks return public, unavailable or restricted values.

# 0.3.97
- Assign the MT Assist font before setting its text, fixing the Font not set error during label creation.

# 0.3.96
- MT Assist uses native boolean-to-opacity evaluation for combat-restricted identity, attackability and alive state. Public GUID matching is no longer required to render the marker.
- Separate label frame supports all styles; readiness is suppressed on the tank target. Diagnostics distinguish public matches from native marker configuration.

# 0.3.95
- Match tank targets using public GUIDs as well as UnitIsUnit; try equivalent target/focus target aliases when group target token is unavailable.
- /ae assistcheck reports selected/resolved tank, target availability, matching nameplates and label checks without inspecting secret data.

# 0.3.94
- Tank assist controls at the bottom of /ae options: select a targeted group player or clear to automatic.
- Selected tank is saved by GUID across reloads and takes priority over group roles; absent selected tank does not silently switch. Selection does not change group roles or require leadership.
- Options window fits the available screen height.

# 0.3.93
- Hide Ready to Attack once the enemy is in combat.
- Blue MT Assist on the living attackable target of the single assigned main tank, or sole Tank-role member. Works in Fancy and Simplified 1/2/3, including untargeted plates.
- No guessed tank when assignments are ambiguous; unknown combat state does not show readiness.

# 0.3.92
- Targeted hostile NPCs show READY TO ATTACK YOU above the arrow.
- Untargeted hostile NPCs show a smaller amber Ready to Attack above their frame/rank marker.

# 0.3.91
- Preserve false API results so the KILL ON SIGHT NPC/alive checks can pass.

# 0.3.90
- Add bold red-orange KILL ON SIGHT above the selected hostile NPC target arrow in all frame styles. Neutral, friendly, player-controlled, dead, and unknown-reaction units are excluded. This indicates hostility, not measured aggro range.

# 0.3.89
- Names remain opaque with white text, thick outlines and a black shadow on Fancy and all Simplified plates.
- Preserve artwork transparency and target pulse, with a gentler name pulse for readability.

# 0.3.88
- Removed screen-coordinate arithmetic from combat threat layout. Uses visible row counts and known spacing, with a compact no-details offset.
- Isolated threat errors so native-art suppression continues even if the warning encounters unavailable data. This addresses a suspected source of duplicate native level/art after 0.3.87; live confirmation required.
- Strict compilation and restricted-coordinate regression tests passed.

# 0.3.87
- Aggro warning follows the lowest visible class/cast/aura detail; no empty aura-row spacing. Label positioning updates in combat without moving native frames. Shared by all styles and preview.
- Strict Lua compilation and geometry checks passed; live positioning needs confirmation.

# 0.3.86
- Visible native aura icons use a shared wide row in debuff/buff/crowd-control order, wrapping after ten. Layout changes remain out of combat only.
- Threat warning centered immediately beneath the aura rows. Preview uses the same layout.
- Fancy casts moved below the class label; Simplified cast placement retained.
- Mock layout checks cover width usage, Fancy class clearance, threat placement, restoration and combat restrictions. In-game verification required.

# 0.3.85 — Interactive settings preview
- Settings button opens an isolated movable preview with Fancy and all three Simplified styles using the actual plate factory/art and shared native-detail layout.
- Sample health, shield/healing segments, class/guild, rank crown, target arrow, raid skull, skinning marker, buff/debuff/CC icons with timers/stacks, cast/channel/shielded/interrupted modes and aggro warning.
- Pause/resume, restart, close/Escape; style selection affects the preview only. Synthetic values are labeled and do not validate live protected-client data.
- Local syntax/capture-limit and preview lifecycle/style/mode checks pass. In-game visual verification required.

# 0.3.84 — Native combat details on every style
- Fancy and Simplified 1/2/3 preserve native raid-target markers, buffs, debuffs, crowd-control displays, cast/channel feedback, healing predictions and absorb overlays.
- Native raid markers sit left of the plate, separate from rank crowns and the target arrow. Debuffs, buffs and crowd control have separate rows below it; cast bars sit beside the class row.
- Added HIGH THREAT / AGGRO ON YOU labels from public threat information, independent of player/group/enemy border colors. Unknown or restricted threat is not guessed.
- Suppression hides individual redundant health decorations instead of the health container. Native configured aura filtering, timers, cast shields and combat updates remain Blizzard-owned.
- No native scripts, parent relationships, or protected click regions are replaced. Layout changes defer during combat; removed plates restore saved points, sizes and frame levels after combat when necessary.
- Validation: Lua 5.1 syntax/capture limits and mock lifecycle tests for all four styles, protected-combat layout, preserved native regions, cast deduplication, threat states and restoration pass. An older general regression test fails its guild-clearance assertion on both 0.3.83 and 0.3.84; this update does not change guild/target-arrow placement. In-game visual confirmation is still required.
- Native client settings and available data still control which effects, cast warnings and health overlays are populated. No fabricated missing values.
## 0.3.83 - Stronger target arrow

- Double the target chevron dimensions to 92x48, raise it above the frame, and retain spacing above guild labels and rank badges.
- Full-bright silver/white idle arrow and brighter gold in combat; arrow does not inherit plate opacity.
- Applies to Fancy and all three Simplified styles. Lua syntax/capture checks passed; appearance requires in-game confirmation.

## 0.3.82 - Current/maximum nameplate health

- Fancy and Simplified 1/2/3 overhead health labels show current/maximum health (100/200) for players and enemies instead of percentages.
- Center labels and expand their available width to accommodate larger totals.
- Send health values directly to the font widget without arithmetic or comparisons on protected combat values. HUD and nearby-list percentage formats are unchanged.
- Lua syntax/capture and existing regression checks passed; actual health precision depends on values reported by the client.
## 0.3.81 - Simplified 2/3 identity edge layering

- Simplified 2 and 3 now render the colored edge in a dedicated child frame above the health widgets, below label layers, instead of the base artwork frame.
- Preserve the working Fancy/Simplified 1 render path. Switching back reparents the edge and hides the unused layer.
- Existing blue player, orange group, red enemy rules, glow toggles, intensity, and independent opacity remain unchanged.
- Lua syntax/capture and mocked identity-color, style-switch/layer, group-detection and target checks passed. In-game appearance needs confirmation.
## 0.3.80 - Group identification and visible identity edge

- Render the colored frame silhouette above the baked teal artwork so the existing artwork does not cover the relationship color.
- Group detection compares public GUIDs against existing party/raid units as a fallback when nameplate membership and UnitIsUnit checks fail. No display-name guessing or dependency on subgroup counts.
- Refresh on group roster changes. Added /ae groupcheck for target and selected-nameplate membership diagnostics.
- Blue remains other friendly players; orange group members; red hostile enemies. Existing target, opacity, and stacking features retained.
- Lua syntax/capture checks and mocked group GUID matching, unrelated player rejection, identity colors, and pulse tests passed. Live game confirmation remains necessary.
## 0.3.79 - Clearer player and enemy edge colors

- Blue for friendly/non-attackable players, orange for party/raid members, red for hostile NPCs and attackable players. Neutral and tapped NPC cues remain green and gray.
- Desaturate the silhouette before tinting so baked cyan does not muddy red. Use saturated blended edges rather than additive light that washes out on bright scenery.
- Identity edge ignores parent opacity, preserving the cue on faded unselected plates. Simplified edges follow each frame's artwork; Fancy uses its own edge mask. Existing glow toggles and intensity remain supported.
- No text tags added. Target arrow, name pulse, compact sizing, stacking and health colors retained.
- Lua syntax/capture and mocked identity colors/toggle/target lifecycle tests passed. In-game appearance needs confirmation.
## 0.3.78 - Stronger clutter reduction and stacking

- Compact mode now uses 75% of the saved overhead size, uniformly preserving artwork alignment. It was 88% in 0.3.77.
- Default non-target opacity is now 40%. The prior 65% default migrates once; other customized values are preserved. Selected plates stay fully opaque.
- Stack overlapping plates enables the native nameplateMotion stacking mode outside combat. The previous mode is saved and restored when the option or overhead overlays are disabled, unless another setting already changed it.
- New stacking checkbox sits below the size/opacity sliders. Target arrows, name pulses, rank symbols, casting bars and auras remain intact.
- Syntax, capture-limit and mocked size/opacity/stacking restore/combat-deferral tests passed. Native stacking still depends on the client's available screen space; visual results require in-game confirmation.
## 0.3.77 - Reduce nameplate clutter

- Compact nameplates are enabled by default: all artwork, health fills, labels, and attached indicators scale uniformly to 88% of the saved overhead size. The saved size slider is preserved.
- Unselected overhead plates default to 65% opacity; the current target remains fully opaque with its arrow and name/frame pulse. Applies to Fancy and Simplified 1/2/3, including player plates.
- Settings add Compact nameplates and Other plates opacity (35%-100%). Disabling Compact and setting opacity to 1 restores previous appearance.
- Native hitboxes and stacking behavior are unchanged. This reduces visual obstruction but cannot eliminate overlapping units.
- Lua 5.1 syntax/capture and mocked selection, scale, opacity, restoration, and pulse checks passed. Visual tuning requires in-game confirmation.
## 0.3.76 - Selected name pulse and universal target arrow

- The selected player or enemy name gently pulses between 65% and full opacity, alongside the existing frame pulse, on Fancy and Simplified 1/2/3.
- A separate double-chevron target arrow appears for every selected unit, including dungeon elites and raid bosses. Rank diamonds/crowns remain visible underneath it. Guild names receive clearance.
- The arrow retains the previous silver idle / gold in-combat colors. Clearing or switching targets stops the old name pulse, restores its opacity, and removes its arrow immediately.
- Lua 5.1 syntax/capture checks and mocked selection, style switching, marker positioning, and reset checks passed. In-game appearance requires user confirmation.
## 0.3.75 - MA Encounter

- Crowns identify rares, rare elites, world bosses, and units identified by the client's boss tokens. Ordinary elites use a smaller diamond; normal selected enemies retain their chevrons.
- Current-target plates pulse with a gold highlight following the active Fancy or Simplified 1/2/3 artwork. Selection alone activates it, independent of combat and idle-glow settings. Target swaps update both renderers immediately.
- User-facing branding is MA; addon folder, saved settings, and /ae commands remain compatible.
- Validation: Lua 5.1 syntax/capture limits and mocked classification/target pulse lifecycle checks passed. Visual behavior still requires in-game confirmation. Unknown named creatures are not guessed to be bosses.
# Aether Encounter 0.3.74

## 0.3.74
- Replace the 9-entry skinnable list with 833 NPC IDs whose Classic database records have skinning loot, including Felslayer (3774).
- Add a source and license notice; Forever-specific availability can differ from the Classic baseline.


## 0.3.73
- Space the HUD frame size control below the nameplate size control and extend the settings panel to prevent overlap.


## 0.3.72
- Add NPC 3816 (Wild Buck) to the explicit skinnable-creature marker list.

# Aether Encounter 0.3.71

## 0.3.71
- Use each Simplified style's exact frame artwork as the glow mask, with an even 2-pixel wrapper so the glow stays proportional to the frame.
- Brighten the cyan player, orange group, and red hostile-NPC cues without adding a second capsule outline.

## 0.3.70

## 0.3.70
- Strengthen the Simplified 1, 2, and 3 halo while preserving each frame's own silhouette.
- Make the halo clearly cyan for other players, orange for group members, and red for hostile NPCs, while retaining separate neutral and tapped cues.

## 0.3.69
- Color the skinning marker border green when your Skinning rank meets the creature-level requirement, red when it is too low, and gold when the client cannot read either value.
- Read Skinning rank from Forever's C_SkillInfo table with a legacy skill-list fallback; refresh marker colors when skill lines change.

# Aether Encounter 0.3.68

## 0.3.68
- Read creature template IDs from the sixth field of public Creature/Vehicle unit GUIDs. The previous explicit-ID check called `UnitCreatureID`, which the Forever client does not expose.
- Keep the conservative NPC whitelist; Forest Lurker (NPC 1195) is not included because its Classic reference record has no skinning-loot entry.

# Aether Encounter 0.3.67

## 0.3.67
- Stop guessing skinning eligibility from broad creature families. Unknown NPC IDs are not marked; only the bundled explicit NPC-ID list shows the icon.
- The client does not expose the server's per-creature skinning loot record, so the indicator represents bundled known data rather than current corpse lootability or the player's Skinning skill.

# Aether Encounter 0.3.66

## 0.3.66
- Fix the skinnable-mob icon drifting away from the nameplate by parenting it to the active Fancy or Simplified frame so it inherits the correct scale.

# Aether Encounter 0.3.65

## 0.3.65
- Add a saved settings toggle and a small pelt icon for known skinning-capable creature families, plus selected NPC-ID entries.
- Keep the skinning marker independent of corpse loot state and the player's current Skinning skill.
- Remove the level-trivial amber aggro guess. Hostile NPC bars remain red at every level; neutral NPC bars remain green because level alone cannot establish safe aggro range.

# Aether Encounter 0.3.64

## 0.3.64
- Read Forever's PvP ruleset flag so the panel can distinguish Normal from PvP rules when zone classification is absent.
- Include the active ruleset in `/ae pvpcheck` diagnostics.

# Aether Encounter 0.3.63

## 0.3.63
- Show the player's own unflagged state when the zone API returns no territory classification, while keeping the zone danger explicitly unknown.
- Add `/ae pvpcheck` to report the zone API, PvP flag, FFA flag, and current zone text for troubleshooting.

# Aether Encounter 0.3.62

## 0.3.62
- Fix the PvP awareness panel's missing saved-position anchor so it appears on screen and can be dragged.

# Aether Encounter 0.3.61

## 0.3.61
- Add a compact movable PvP awareness indicator for the player's PvP flag and zone-reported status.
- Distinguish flagged, free-for-all, battleground, sanctuary, friendly, contested, and enemy-controlled states.
- Add a settings toggle; move the indicator with `/ae unlock` and `/ae lock`.

# Aether Encounter 0.3.60

## 0.3.60
- Tighten the simplified-frame glow so it hugs the frame more closely across all three styles.

# Aether Encounter 0.3.59

## 0.3.59
- Extend Simplified 1's plum name field under the level jewel to remove the uncovered gap.
- Tint Simplified 1's health trough to match its live health disposition, including hostile red, trivial amber, neutral green, and default teal.

# Aether Encounter 0.3.58

## 0.3.58
- Make the simplified-frame halo independent from the damage-flash toggle.
- Increase halo visibility while preserving each simplified style's silhouette and the group, hostility, and rarity color rules.
- Add a dedicated Simplified frame glow option; retain the shared Glow intensity slider.

# Aether Encounter 0.3.61

## 0.3.61
- Add a compact movable PvP awareness indicator for the player's PvP flag and zone-reported status.
- Distinguish flagged, free-for-all, battleground, sanctuary, friendly, contested, and enemy-controlled states.
- Add a settings toggle; move the indicator with `/ae unlock` and `/ae lock`.

# Aether Encounter 0.3.56

# Aether Encounter 0.3.57

## 0.3.57
- Shape Simplified 1 and 3's color-coded halo with each style's own artwork so it no longer adds a rounded capsule outline.
- Keep the rounded glow treatment on Simplified 2, whose artwork is a capsule by design.
- Keep the guild-name positions and styles unchanged.

## 0.3.56
- Move guild labels above Fancy and Simplified player nameplates, aligned with the character name and styled for better legibility.
- Move Fancy aura icons below the frame so they no longer sit beside the guild label.
- Remove legacy square panel spill from Simplified styles and keep health trough backing within the health rail.
- Add a color-coded simplified-frame halo following group, hostility, trivial-hostile, neutral, tapped, rare, elite, and boss color cues.

## 0.3.55
- Extend Simplified 2's health fill almost to the inner cyan rail ends, preserving the reduced height and rounded cap.

## 0.3.54

## 0.3.53

## 0.3.52

## 0.3.51

## 0.3.50
- Restore Blizzard's native cast display; 0.3.49 suppressed it before the replacement cast meter was reliably visible.
- Keep the Simplified custom cast row and the custom debuff-row changes.

## 0.3.49
- Pass aura texture handles directly to icon widgets so protected combat values do not prevent debuffs from appearing in the custom row.
- Suppress Blizzard's aura and cast containers in Simplified styles; Fancy restores native visuals.
- Keep the debuff row below the class/cast row, with cast information beside the class label.

## 0.3.48
- Hide Blizzard's native aura row in Simplified styles so the custom debuff icons are visible below the frame; restore the native row in Fancy style.
- Reapply native visual suppression when switching styles on active plates.
- Expand Simplified 2's health fill to the full glass rail and keep its fill rounded, including when reaction data is unavailable.

## 0.3.47

## 0.3.47
- Reserve a taller simplified overlay area while keeping the art top fixed.
- Place simplified enemy cast bars on a dedicated row below the health bar for all three styles; keep them beside class labels when present and debuffs beneath.

## 0.3.46
- Fix a nil SafePublicCall reference in player/pet plate classification by declaring the shared helper before use.

## 0.3.45
- Reapply the chosen nameplate style to already-attached plates when settings refresh, even if the latest unit-token scan missed them.

## 0.3.44
- Force actual players and player-controlled units to use their player/pet tier so they cannot inherit NPC crowns.
- Replace Simplified 2's near-black health trough backing with the frame's dark teal tone.

## 0.3.43
- Use rounded ends for the Simplified 2 live health fill.
- Move the health bar up slightly and shrink its backing to the bar's exact trough so no black strip hangs below the frame.

## 0.3.42
- Align Simplified 2's purple title backing with the widened health trough so both rails share the same left and right edges.

## 0.3.41
- Widen Simplified 2's live health bar and trough to align with the capsule edges.
- Draw guild labels above health bars and frame artwork so they remain legible.
- Place cast bars to the right of class labels and harmful-aura icons below them; keep the class visible during casts.
- Always render the custom simplified-frame debuff icons from unit aura data.

## 0.3.40
- Flatten Simplified 2's glass capsule and health rail to better match its slim reference proportions.
- Reduce the extra diffuse glow so its cyan trim reads as a cleaner single frame.

## 0.3.39
- Center Simplified 2's level text in its gold badge.
- Stop the oversized legacy low-health glow from spilling outside Simplified frames.
- Correct the cast API return-value positions so enemy cast timers receive the icon and start/end times.
- Give debuff icons and cast bars dedicated rows beneath simplified artwork; ignore hidden native aura placeholders when deciding whether custom icons are needed.

## 0.3.38
- Refine Simplified 2 with a deep-purple name field and a coordinated dark teal health trough.
- Inset Simplified 3's health bar so it no longer runs beneath the gold end ornaments.
- Align Simplified 3's name rail with the inset bar for a cleaner compact layout.

## 0.3.37
- Make the Simplified 1 name rail an opaque deep purple matched to the approved reference.
- Tint the rail backing behind its health bar toward the live health-bar disposition color while retaining the separate live bar.

## 0.3.36
- Replace the approximate simplified drawings with transparent artwork matched to the approved three-frame reference; live names, levels, and health remain separate overlays.
- Add Wrath-era UnitDebuff support so harmful aura icons can display when the modern C_UnitAuras API is absent.
- Keep custom debuff icons visible when Blizzard's aura container exists but has no rendered aura icons.
- Refresh enemy cast progress and remaining time during active casts, and preserve elite/world-boss crown indicators across Fancy and all simplified styles.
## 0.3.35
- First pass of custom simplified frame art and per-style health-rail positioning.

## 0.3.34
- Fix the style selector wrap bug: moving from Simplified 3 now correctly selects Fancy (style 0). Normalize saved style values to 0–3 so the label and rendered style stay in sync.
## 0.3.33
- Rename the style option formerly called Ornate to Fancy.
- Rebuild all three simplified frames from the approved concepts: slim gold/silver trim, teal-edge glass panel, and minimal rune-corner bar.
- Make the three treatments distinct while keeping live unit text, level, health, cast, aura, guild, and class information on the nameplate.
- Keep the Fancy/original ornate render path unchanged; the simplified color wheel now labels and colors the frames rather than only an accent.

# Aether Encounter 0.3.32

## 0.3.32
- Rebuild Simplified 1 as a compact plum-glass card with gold frame and a color-wheel accent.
- Rebuild Simplified 2 as a tinted glass strip with a bold colored edge and divider.
- Keep Simplified 3 as a transparent rail design with its lower rail close to the health bar.
- Preserve the original Ornate render path and keep disposition health colors independent of the chosen frame color.

# Aether Encounter 0.3.31

## 0.3.31
- Tighten the lower rails in Simplified 3 so the border ends just below the health bar instead of leaving a detached bottom bracket.
- Keep `/ae platecheck` diagnostics for visible simplified siblings and tracked native visual parts.

# Aether Encounter 0.3.30

## 0.3.30
- Fix `/ae platecheck`: count the visible simplified sibling overlays and inspect the saved native visual parts rather than the parent UnitFrame alpha.

## 0.3.29
## 0.3.29
- Put simplified styles in a sibling overlay instead of inside the ornate frame, leaving the 0.3.23 ornate rendering path untouched.
- Preserve the tier/target badge in simplified styles and re-create stale plate frames cleanly after an addon update/reload.

## 0.3.28
- Add three separate portrait-free simplified plate layers; keep the ornate artwork and native nameplate suppression path intact when Ornate is selected.
- Add the saved accent color wheel back to `/ae options`.
- Move the custom enemy cast timer 13 UI units right and 7 down while leaving friendly cast timers in place.

## 0.3.27
- Roll back to the 0.3.23 nameplate implementation to restore the known-good ornate enemy plates and native suppression behavior.
- Remove the 0.3.24 simplified-style refactor and the 0.3.25–0.3.26 nameplate/anchor changes while the shared plate system is stabilized.

## 0.3.23

- Recolor the existing blue/cyan player-frame glow to orange for party and raid members, using matching group variants of the ornate frame and combat glow textures.
- Remove the rectangular orange border; group membership is now shown through the frame glow itself.

## 0.3.22

- Improve party and raid detection by comparing visible nameplate units against group unit tokens when the direct membership APIs do not resolve them.
- Replace the subtle glow-only cue with a clearly visible orange outline around group nameplates.

## 0.3.21

- Add a warm orange silhouette outline to party and raid player nameplates, retaining class-colored labels and native plate interactions.
- Keep the outline limited to group members and refresh it as group membership changes.

## 0.3.20

- Add an amber health-bar tint for hostile mobs that are trivial by WoW Forever's level threshold, indicating reduced aggro radius as the player outlevels them.
- Keep hostile mobs red, neutral mobs green, and tapped mobs gray; amber is a reduced-aggro cue, not a safety guarantee.

## 0.3.19

- Keep the custom cast timer visible based on public cast API data instead of hiding it whenever Blizzard's cast-bar widget reports shown; the native cast bar remains available as a fallback.
- Safely check cast names before using them so restricted/secret values do not suppress the custom display.
- Move the ornate health fill up three UI units to center it better in the frame artwork.

## 0.3.18

- Fix missing nameplate debuffs and cast visuals by no longer fading the complete Blizzard UnitFrame.
- Suppress duplicate native nameplate decorations while leaving aura and cast containers visible.
- Preserve native nameplate click targets and safely restore alpha when cleanup is turned off.

## 0.3.17

- Tint the normal-target chevron silver while out of combat, then gold when the player or pet is engaged.
- Add harmful-aura icons and live cast-name/progress visuals to ornate overhead nameplates, including aura and cast-change refreshes.
- Restore Forever floating combat text by enabling its master switch plus damage, periodic, pet-damage, miss/parry/dodge, and damage-reduction options. Add a settings checkbox and `/ae text on/off` command.
- Preserve v0.3.16 player guild labels, hostile/neutral health colors, tap-denied styling, and ornate frame art.

## v0.3.16
- Show player guild names directly below player names on overhead nameplates, in a small gold-accented line that matches the ornate frame.
- Move the health bar slightly lower to make room while keeping the existing class tag below the bar.

## v0.3.15
- Fix hostile red and neutral green nameplate fills by switching to a solid white fill texture before applying disposition colors; the old ornate health texture rendered the hostile tint nearly black.
- Preserve the original ornate texture for players, pets, and unknown reactions, and retain the gray tapped state.

## v0.3.14
- Color enemy nameplate health fills red for hostile/unfriendly NPCs and green for neutral NPCs, using WoW Forever's player-relative UnitReaction data.
- Leave friendly players/pets and unknown reactions at the existing default bar color.
- Preserve the gray tapped-by-another-player appearance ahead of the new disposition tint.

## v0.3.13
- Make player class tags brighter and easier to read: translucent class-tinted fill, a small lower rule, and a stronger class-color accent.
- Move the tag 4 UI units lower, increase its height/width, and use slightly larger thick-outlined text.
- Preserve the existing nameplate art, health bars, labels, and other behavior.

## v0.3.12
- Gray bars for tap-denied enemies based on UnitIsTapDenied.
- Class-colored labels for player nameplates.
- Both features toggled in /ae settings.
- Expanded options layout without cutting off sliders/footer.

## v0.3.11
- Render all percentage labels in a dedicated overlay above health-bar fill textures.
- Improve outlined percentage contrast over saturated health colors.
- No changes to art, sizes, anchors, glows, or enemy selection.

## v0.3.10
- Normal hostile, friendly player, friendly pet, rare, and elite cinematic frame textures now have distinct palettes.
- Retains violet/gold dramatic boss theme and combat glow.
- Changed text colors for friendliness and difficulty readability.
- No changes to nameplate anchoring or indicator targeting.

# Aether Encounter v0.3.9

## Nameplate marker alignment and selection behavior

- Centered overhead chevron/crown badge anchor over the plate, removing the +60 UI-unit horizontal offset.
- Restricted the normal enemy double-chevron to the currently selected target. Two normal creatures with the same name will no longer both show the chevron just because of their name.
- Preserved rare/elite/boss difficulty badges on those enemies, regardless of target selection.
- Refreshes badge visibility immediately when your target changes, as well as during routine nameplate updates.
- Uses WoW's target nameplate frame identity first, with a secret-safe unit-token fallback.
- Kept nameplate artwork, sizing, portraits, glow behavior, GUI settings, and position/attachment logic unchanged.

*In-client testing needed: this package has been syntax- and logic-checked offline, but has not been run in WoW Forever.*

# Aether Encounter v0.3.8

## Alignment-only update

- Moved the overhead portrait center to the actual circular opening in the cinematic art, approximately (51,31) in the 294x75 unit-frame coordinate space.
- Increased portrait size from 41 to 45 UI units and kept the circular mask synchronized.
- Anchored the overhead enemy/player level number in a centered 24x16 text area over the right medallion.
- Moved and shortened the name area to reduce collisions with the portrait and level plaque.
- Preserved existing artwork, nameplate tracking, themes, combat glow, scale controls, and saved settings.

**Testing:** Source alignment verified against the cinematic TGA layout, Lua source syntax checked. Still needs in-client visual validation.

# Aether Encounter v0.3.7

## Cinematic frame artwork test

- Added a new set of original, generated transparent TGA skins with forged-metal engravings, layered purple and gold accents, more substantial portrait rings, and a dark inset nameplate body.
- Added cinematic skins for normal, rare, elite, boss, world boss, player, and pet frames. The WoW classification API decides which one appears; the game has no EQ2 Epic x4 encounter classification.
- Added matching silhouette-aware edge glow and ambient aura textures. Existing combat animation logic remains unchanged.
- Added a **Cinematic frame artwork** toggle under `/ae`. Turn it off to compare v0.3.6 silver styling in the same game session.
- No crowns are embedded in the new texture. The existing **Difficulty crowns / chevrons** control still manages its separate indicators.
- Retained previous hostile and friendly plate attachment, native suppression, and saved positions to reduce regression risk.
- The package name uses only product and version: `AetherEncounter-0.3.7.zip`.

## In-game verification needed

1. Disable BetterNameplates, replace the addon, and `/reload`.
2. Check `/ae` displays Version 0.3.7, with Cinematic frame artwork checked.
3. Target a normal enemy and an elite, observing the ornate body, portrait opening, and status bar alignment.
4. In `/ae`, uncheck Cinematic frame artwork: the prior silver design should return immediately; check it again to restore the new design.
5. Check pulsing energy glows during combat. Check whether any textures cover your name or bar.
6. This build has not been executed in the actual WoW Forever client. If it creates an unreadable plate, disable the Cinematic artwork option.



