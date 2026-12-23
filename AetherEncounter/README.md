# MA Encounter 0.3.140

## Damage beside enemy nameplates

Physical hits appear orange, Nature hits such as Serpent Sting appear green, and Arcane hits appear blue. Other ordinary hits appear ivory. These colors apply to all players and pets.

Across all schools, critical hits appear red, large hits appear purple, and large critical hits use a larger, vivid red number with a thick outline and a stronger pop. Once five readable noncritical hits land on a nameplate, a hit at least 1.75 times the rolling average counts as large. When WoW restricts the amount, critical hits can still appear red.

Target a visible enemy and use `/ae damagetest` to preview the colors. Look for an orange **123**, green **88**, blue **222**, red **456**, purple **350**, and bold red `*700*`. Adjust **Damage number size** in `/ae`.

Simplified 1, 2, and 3 keep their own frame artwork and use a brighter, proportional halo made from each style's exact silhouette: cyan for other players, orange for group members, and red for hostile NPCs. Glow intensity and the Simplified frame glow toggle still apply.

The nameplate options include a toggle for the skinning marker. It marks only NPC IDs in the bundled list; broad creature-family guesses are disabled because not every animal in a family is skinnable. The client does not expose the server's skinning-loot field or current corpse loot state. The marker's border is green when your Skinning rank meets the Classic creature-level requirement, red when it is too low, and gold when the client cannot read the skill or level. Hostile creatures stay red regardless of level; neutral creatures are green. The client does not expose a reliable aggro-radius prediction to addons.

The movable PvP awareness indicator reports your PvP flag and the zone's PvP status. It is an advisory based on client APIs, not a guarantee of every server-specific combat rule.

The movable PvP awareness indicator reports your PvP flag and the zone's PvP status. It is an advisory based on client APIs, not a guarantee of every server-specific combat rule.

## 0.3.56

- Move guild labels above player frames and aura icons below Fancy frames.
- Clean up Simplified frame edges and add a matching color-coded halo.

## 0.3.55

- Extend Simplified 2's fill almost to the inner capsule ends while preserving cyan border clearance.

## 0.3.54

## 0.3.53

## 0.3.52

## 0.3.51

## 0.3.50

- Restore the native casting display while keeping the Simplified cast/debuff layout work.

## 0.3.49

- Render debuffs in the Simplified custom row and suppress Blizzard's duplicate aura and cast rows while Simplified is selected.
- Keep the cast bar beside the class label and the debuffs below it.

## 0.3.48

- Hide Blizzard's native aura row in Simplified styles, leaving the custom debuff icons beneath the frame; Fancy restores the native row.
- Fill Simplified 2's glass health rail more completely with a rounded health texture.

# Aether Encounter 0.3.47 (WoW Forever)

Experimental **EQ2-inspired fantasy unit frames** with crown and double-chevron rank icons, luminous borders, and optional overhead enemy nameplate art. Fancy keeps the original ornate frame. Simplified 1, 2, and 3 use transparent artwork matched to the approved mockups, with live name, level, health, debuff icons, enemy cast timers, and elite/world-boss crown indicators rendered separately.

## 0.3.47

- Move simplified cast bars into their own row below health; preserve class labels beside them and debuffs underneath.

## 0.3.46

- Fix the player/pet classification helper lookup that stopped nameplate updates.

## 0.3.45

- Refresh active overhead plates immediately when changing the style in settings.

## 0.3.44

- Ensure player and pet nameplates never use NPC crown badges; blend the Simplified 2 trough into its teal rail.

## 0.3.43

- Round Simplified 2's health fill and center the trough so it no longer leaves a dark strip below the frame.

## 0.3.42

- Align Simplified 2's title backing and health trough edges.

## 0.3.41

- Align Simplified 2's health rail, keep guild labels above the frame, and put casts beside class names with debuffs below.

## 0.3.40

- Make Simplified 2 flatter and reduce its extra glow to clean up the capsule outline.

## 0.3.39

- Center Simplified 2's level badge, remove the oversized low-health overlay from simplified frames, and correct cast timer data. Debuffs and casts now have clear rows below simplified artwork.

## 0.3.38

- Refine Simplified 2's purple name rail and dark teal health trough; inset Simplified 3's bar to clear its end ornaments.

## 0.3.37

- Give Simplified 1 a solid deep-purple name rail and a health-rail backing coordinated with the live health disposition.

## 0.3.36

- Match the approved artwork for all three simplified styles while keeping live name, level, health, debuffs, casts, and rank markers above the artwork.
- Add the Wrath-era UnitDebuff path for WoW Forever and animate cast progress/remaining time on overhead frames.
- Preserve Fancy's separate original ornate render path and correct the style selector wrap.
## 0.3.34

- Fix the nameplate style selector wrapping: after Simplified 3 it now selects Fancy and renders the ornate frame instead of mislabeling Simplified 3 as Fancy.
- Sanitize the saved style index so the on-screen label always matches the rendered style.

## 0.3.33

- The nameplate selector calls the original ornate option **Fancy**.
- Simplified 1 follows the slim gold/silver frame mockup; Simplified 2 is the teal-edge glass panel; Simplified 3 keeps a transparent bar with small end runes.
- The simplified color wheel recolors each frame treatment without overriding hostile, neutral, tapped, or trivial health colors.

## 0.3.23

- Party and raid nameplates use the same ornate art with its blue/cyan glow recolored orange. No rectangular outline is added.
- Group membership is determined from the nameplate unit and party/raid unit tokens.

## 0.3.22

- Strengthen party/raid nameplate detection and use a clear orange edge around group-member plates.
- Friendly nameplates must be enabled in the client and with `/ae friendly on`.

## 0.3.21

- Party and raid players receive a warm orange silhouette outline on their overhead nameplates. Their class colors remain on the class tag.
- To see friendly nameplates, enable the client's friendly nameplates (often `Shift+V`) and turn on `/ae friendly on`.

## 0.3.20

- Hostile mobs that the client marks as trivial for the player's level use an amber health bar. This signals reduced aggro range as you outlevel them; it does not guarantee they cannot attack at close range.
- Red remains hostile, green remains neutral, and gray remains tap-denied.

## 0.3.19

- Keeps the custom cast window available when Blizzard's cast-bar widget is shown but idle.
- Centers the ornate health fill more closely in its shell.

## 0.3.18

- Fix missing nameplate debuffs and cast visuals by no longer fading the complete Blizzard UnitFrame.
- Suppress only duplicate name, health, raid marker, classification, and level-difference decorations; keep native aura/cast containers and click targets intact.
- Avoid combat-restricted aura/cast data reads for the primary visuals; Blizzard's native UI remains responsible for those indicators.
- Preserve safe alpha restoration when native decoration suppression is turned off.

Player overhead nameplates show guild names directly beneath the character names. NPC health bars use red for hostile/unfriendly mobs, amber when a hostile mob is trivial by the player's level threshold (reduced aggro range, but still able to attack at close range), and green for neutral mobs. Gray tap-denied bars keep their existing priority. Player and pet plates retain their original ornate fill. This also fixes an earlier texture/tint interaction that made hostile bars look black.

## Install

1. Quit World of Warcraft.
2. Extract the `AetherEncounter` folder from the ZIP directly into your active WoW Forever `Interface/AddOns` directory. For many installs this is `World of Warcraft/_forever_/Interface/AddOns/`. Earlier Forever beta builds may use `_classic_beta_`. The folder should contain `AetherEncounter/AetherEncounter.toc`.
3. Start the game and ensure Aether Encounter is enabled in the AddOns menu.
4. **Important distinction:** `/ae test` shows fixed-position sample HUD panels, not in-world frames. Type `/ae lock` to exit sample mode.
5. To get overhead frames that follow **each creature's actual head**, type `/ae heads` and press `V` to show enemy nameplates. This also hides the fixed-screen target HUD, so you are not fooled by the demo floating over your character.
6. To decorate *other players* when Blizzard exposes their nameplates, type `/ae friendly on`. Enable friendly nameplates with `Shift+V` if needed. This addon never makes forbidden instance nameplates available.
7. To restore the fixed-screen target panel separately, type `/ae hud on`.
8. Type `/ae player` and `/ae pet` to display optional matching HUD player and pet panels.

**Important for existing Forever Frames users:** Aether Encounter does NOT hide or move your current Blizzard or Forever Frames. It also leaves the original Status Bar 1 and XP system untouched. Enabling optional player/pet panels can produce **duplicate frames** until you separately disable or reposition the others. Our custom player panel has its own XP strip, toggled with `/ae xp`.

## Rank recognition

- Normal, trivial and minion: **steel frame + double downward chevrons**.
- Rare: **teal frame + diamond gem**.
- Elite and rare-elite: **gold frame + crown**.
- World boss: **purple/gold frame + large crown**.
- Additional purple boss art exists in `/ae style boss` preview, but WoW's ordinary classification API does not distinguish EQ2-style boss / Epic x2 / Epic x4 classifications. No unsupported automatic Epic x2/x4 labels are displayed.

## Commands

| Command | Behavior |
| --- | --- |
| `/ae test` or `/ae unlock` | Show movable preview panels, including enemy, implied, player, pet and nearby-enemy list |
| `/ae style normal` | Switch the preview target to the normal style. Also supports `rare`, `elite`, `boss`, `epic` |
| `/ae lock` | Hide previews, save positions and use live game unit data |
| `/ae heads` | Enable in-world nameplates, exit demo, and hide the fixed target HUD |
| `/ae plates` | Toggle overhead nameplate artwork, exiting the screen-fixed demo |
| `/ae friendly on` | Decorate nearby other player nameplates where allowed |
| `/ae hud on/off` | Show or hide the separate fixed-screen target and implied-target panels |
| `/ae platecheck` | Show diagnostic count of attached overlays and preview mode |
| `/ae platescale 0.9` | Set overhead nameplate art scale (0.6 to 1.5) |
| `/ae text on/off` | Enable or disable native floating damage, pet damage, misses, parries, blocks, and related combat feedback |
| `/ae player` | Toggle additional, ornate player frame (OFF by default) |
| `/ae pet` | Toggle additional, ornate pet frame (OFF by default) |
| `/ae xp` | Toggle custom player frame XP strip (does not control Blizzard Status Bar 1) |
| `/ae implied` | Toggle target-of-target frame |
| `/ae list` | Toggle visible-nameplate nearby-enemy panel |
| `/ae glow` | Enable/disable brief frame flashes on health changes |
| `/ae ambient` | Enable/disable continuous elite/boss frame glow |
| `/ae low` | Enable/disable low-health red warning glow |
| `/ae badges` | Enable/disable crown, chevron and rare badges |
| `/ae intensity 0.7` | Set ambient glow strength from 0 to 1 |
| `/ae scale 1.0` | Set independent movable-panel scale (0.6 to 1.5) |
| `/ae demo` | Toggle demo values without entering drag mode |
| `/ae reset` | Restore layout positions and scales; other settings are preserved |

## What v0.3 can do

- Target window showing real enemy name, portrait, level, health, percent, classification, optional cast name, and hit flashes.
- Implied target window showing the current target's target, e.g. Sam when an enemy attacks your cat.
- Optional matching player/pet windows with real health, power and optional XP strip.
- Optional floating overhead nameplate *artwork*, anchored directly to each Blizzard nameplate UnitFrame while keeping Blizzard click-to-target surfaces intact.
- A separate up-to-five-enemy list based on visible hostile nameplate units. This is NOT EQ2 linked-encounter detection, and the list is display-only, not clickable targeting buttons.
- Glowing tier artwork, animated ambient light for elites/bosses, and brief flashes when a visible unit's health changes.
- Low-health warnings implemented with safe color curves where provided by the client. This is a cosmetic indicator, not an automation or combat decision maker.
- Native floating combat text uses Forever's CVar switches for damage, misses, parries, blocks, and pet damage. It is enabled by default by this addon and can be changed in `/ae options` or with `/ae text on/off`.
- Drag positions and settings saved per WoW account in SavedVariables.

## Limits and known gaps

- **No real-client validation yet.** The Forever API changes frequently and some frame hooks may need adjustment after an actual in-game screenshot/error report.
- In v0.3.2, custom overhead nameplate art is parented to the outer nameplate. When the custom frame is attached outside combat, it attempts to make only Blizzard's original UnitFrame art transparent using `SetAlpha(0)` (not `Hide()`), preserving click-to-target. It restores native alpha on removal. If client restrictions prevent transparency, the default nameplate remains visible as a fallback. This needs in-game testing.
- Never use this alongside a second nameplate replacement without checking for overlapping visuals. Test with other nameplate addons disabled first.
- The event-driven glow signifies a *health change*, not proven damage. WoW Forever hides certain combat values from addons, so the addon cannot always distinguish damage from healing.
- Cast names may be unavailable when Blizzard marks values as secret in restricted combat.
- The portrait + tier frame are not secure unit click buttons; click targets remain Blizzard's default UI and mouse nameplates.
- Player and pet frames are decorative **additional** frames and do not forcibly hide Forever Frames; switching them on can duplicate information.
- No raid/party replacement, threat calculations, linked encounter system, interactive graphics options menu, or custom encounter spell alerts in v0.3. These remain later implementation phases.

## Troubleshooting

- Enable Lua errors with `/console scriptErrors 1` then `/reload`.
- Start with `/ae test`. Check that you see the full portrait frames and normal/elite/epic badge styles with `/ae style ...`.
- Before enabling `/ae plates`, try with Plater or other nameplate replacement addons disabled.
- Press `V` for hostile nameplates. If nothing changes, turn plates off (`/ae plates`) and send the exact Lua error plus a screenshot.
- Any build with another interface number may mark the addon out of date. Check the current interface with `/dump select(4, GetBuildInfo())` and verify against the `## Interface` field.
- To roll back instantly: uncheck Aether Encounter at character selection. It makes no persistent changes to your Blizzard/Forever Frames or XP manager.

## Artwork preview

`PREVIEW_v03.png` is a composited design preview using the **included** TGA frame textures plus simulated names, portraits and health bars. It is not a screenshot of the addon running in WoW.

Fan-made concept. Not affiliated with Blizzard or Daybreak.

## v0.3.2 in-world placement fix

- In v0.3.0, the fixed HUD target preview (`/ae test`) could remain visible when overhead art was enabled. That is a screen-fixed panel, not a moving nameplate.
- In v0.3.2, `/ae heads` closes that preview, enables overhead art, and hides the fixed target HUD. The art attaches directly to the individual nameplate UnitFrame rather than being parented to its outer container.
- Optional `/ae friendly on` decorates other players when their nameplates are available. Friendly nameplates inside restricted instances remain Blizzard-controlled.
- The addon does not and cannot assign arbitrary 3D world coordinates to frames; it depends on Blizzard's nameplate positions.

## v0.3.2 follow-up for reported bugs

- Hostile Strigid Owls showed only the original bar: attachment now retries every 0.3 seconds, including previously missed tokens, and does not discard enemies when attackability is a protected value.
- Friendly players displayed duplicate names: Aether's artwork is now a sibling of Blizzard's native UnitFrame so native visual alpha can be suppressed without hiding the custom artwork or native click-target hit tester.
- Confirm `/ae heads`, `/ae friendly on`, then `/ae platecheck`. Suppression count should rise along with attached overlays when outside combat. Check that clicking a decorated enemy still targets it.
- To revert safely, use `/ae plates` to toggle off overhead overlays; if native names are not restored, `/reload` restores the Blizzard UI.





Skinnable creature markers use 833 NPC IDs with skinning loot in the CMaNGOS Classic-DB baseline distributed by WoW Forever Friends. This broad reference covers the Classic dataset; it is not a guarantee of each NPC's current Forever server behavior. See SKINNING-DATA-NOTICE.md and LICENSE-SKINNING-DATA.txt.
