MA Pet Bar 0.1.46
Optional replacement, disabled initially. /mapet on enables; /mapet off restores Blizzard's original bar. /mapet unlock permits dragging by the title; /mapet lock fixes its position; /mapet refresh rebuilds outside combat.
First row: ten standard pet actions; existing Blizzard keybindings remain associated with those original actions. Right-click toggles autocast for spells on that row. Second row: up to ten learned non-passive pet abilities not already in the first row, automatically populated when the pet spellbook API supports it. Extra abilities are click-to-cast and have no new keybindings or drag-and-drop configuration in this version.
Changes defer until combat ends. No pet means the replacement is hidden. Possession bars are left to the game. Separate addon: disable it and reload to restore the original UI if needed.
Local tests passed; pet spell execution and native bar compatibility require in-game validation on WoW Forever. This addon does not add abilities the pet has not learned.

0.1.2: Compact buttons. /mapet unlock shows a dedicated purple drag handle above the bar; /mapet lock hides it. Movement is available outside combat.

0.1.4: /mapet unlock enters layout editing. Drag icons onto each other to swap their displayed positions. /mapet lock returns to casting. Native action slots and key bindings are unchanged. Edit overlays hide automatically in combat. Temporary empty icon updates no longer clear existing textures.

0.1.5: Standard slots forward clicks to native pet buttons. Plain action buttons avoid automatic checkbutton toggling. /mapet check reports click routing.

0.1.6: Right-click extra abilities to toggle autocast when supported. AUTO text and green border indicate confirmed enabled state. /mapet check reports each ability autocast status. No automatic changes to pet autocast preferences.

0.1.7: Free slots include known Call Pet, Dismiss Pet, Mend Pet, Revive Pet, Feed Pet, Beast Lore and Eyes of the Beast. Pet abilities take priority. Care buttons remain accessible without a summoned pet. Feed Pet requires selecting suitable food after clicking. No care spells have autocast.

0.1.8: Adds known Beast Training before optional Beast Lore and Eyes of the Beast utilities.

0.1.9: Adds known Intimidation and Bestial Wrath before care/utility spells, with cooldowns and manual casting.

0.1.10: Hold Shift and drag icons onto one another while locked to swap their displayed positions outside combat. Normal unmodified clicks still cast; the bar position remains locked.

0.1.11: Drop detection uses the frame IsMouseOver method, with guarded legacy/geometry fallbacks; fixes missing MouseIsOver on Forever.

0.1.12: Full native ability tooltips for pet action slots, extra pet spells and hunter abilities, in locked and editing modes. Includes autocast status and rearranging hints.

0.1.13: Supports up to three compact rows. A third row appears only when occupied slots need it, preserving combat abilities and pet-care utilities together. Existing positions and icon order are retained.

0.1.14: Active stances/commands have a solid gold outline and ON marker, plus SELECTED in the tooltip. Green AUTO remains the separate autocast indicator.

0.1.15: Player ability cooldowns use native duration objects when available, with direct numeric fallback. Countdown numbers, swipe and edge are enabled explicitly.

0.1.16: Mounted standard slots use secure pet actions rather than clicking native buttons that may be disabled while mounted. Extra pet spells reuse a matching existing Blizzard action slot when available. Unmounted casting and autocast stay unchanged. No dismount command or global dismount setting changes.

0.1.17: /mapet mountcheck records two minutes of before/after click routes, mount changes and client errors; run again to report. Last 16 records saved through reload. This diagnostic update does not change casting.

0.1.18: Shift-held edit overlays survive pet refreshes; modifier changes update overlays outside combat; drops use cursor geometry before mouse-capture-dependent queries.

0.1.44 - Right-click Bite once to toggle autocast. Native pet slots keep their Blizzard right-click. Extra Bite icons use one toggle with the pet's learned rank, even in combat. No copy on another bar is required. Shift-right-click still hides an icon outside combat. Run /mapet bite after a click to see the command, spell ID, and AUTO readings.

0.1.45 - Mend Pet dims when your pet moves out of healing range, even while you target an enemy. The icon returns to full brightness when your pet comes back or the game cannot report range.

0.1.46 - The pet bar, drag handle and summon or revive buttons now sit below the world map. Opening the map while moving an icon cancels the move.
