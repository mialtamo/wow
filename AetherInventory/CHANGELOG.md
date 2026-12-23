# 0.5.101
- Replaced protected bag scrolling with secure mouse wheel and arrow controls. The bag view stays within its bounds as stacks expand in combat and regroup afterward.
- Skip unchanged scroll positions and avoid moving protected character or upgrade panels in combat.

## 0.5.100
- Group repeated blocked actions into one chat notice. Show the action name and retain the latest details for `/aiusecheck` even after routine bag events.
- Pause the affected automatic task if WoW reports a block during a sort or stack transfer. Keep saved settings and allow a manual retry.

## 0.5.99
- Added optional Virtual Stacking, per-stack expansion, smallest-stack-first item use and a separate Auto-Merge setting. Counts track actual general and specialty slots. Individual stacks appear during combat.

## 0.5.89
- Hide vendor-only carried bag windows synchronously on show to avoid flashing. Preserve explicit Open normal bags for the vendor session. No timer, global bag function hooks, or CloseAllBags calls.

## 0.5.88
- Replace unavailable secure-delegate vendor suppression with carried-bag frame hiding. Never calls CloseAllBags or alters bag opener state; excludes bank slots and skips combat/open bank.

## 0.5.87
- Correct vendor suppression when native bags have no merchant owner or were already open. Use delayed secure closure guarded against combat, closed vendors, and an open bank. Report failures instead of silently hiding them.

## 0.5.86
- Suppress vendor-owned native bags after MA Inventory opens using the client secure delegate. No insecure fallback, global bag hooks, or bank/AH/mail changes.

## 0.5.85
- Remove addon-driven CloseAllBags calls at bank, merchant, AH, mailbox and trade interactions. These calls taint native bag ownership state used during subsequent bank initialization. MA Inventory still opens; native bags retain their own lifecycle.
- Open normal bags uses a secure click relay to Blizzard's backpack button, with no addon ToggleAllBags call.
- Extend read-only diagnostics with native bag-owner and bank-purchase-handler security state. Reload required to clear existing session taint.

# 0.5.76
- Open MA Inventory at mailboxes and close only mailbox-owned native bags. Preserve manually opened inventory when leaving the mailbox.

# 0.5.75
- Frame the chat welcome and instructions with gold MA Inventory separator lines.

# 0.5.74
- Personalized gold-and-teal login greeting with player name and clear opening/setup/help commands.

# 0.5.73
- Turn Off restores and saves B to normal bags; restores C if owned by MA Inventory.
- Abort disabling if binding restoration fails.

# 0.5.72
- Center character tabs over the character pane.
- Add first-run welcome popup and login chat instructions; /ai welcome reopens setup.

# 0.5.71
- Move Combat/Fishing Equip and Save controls from Settings into the spaces beside the bottom gear slots.
- Controls appear only on Gear, with explanatory tooltips.

# 0.5.70
- Add a visible scrollbar to the character-tab content area, including Settings.
- Damaged equipped gear displays remaining durability percentage, with yellow below 50%, LOW at 20%, and BROKEN at zero.

# 0.5.69
- Filter refresh respects collapsed bag sections.
- Health/Mana use direct FontString formatting for restricted values without arithmetic.
- Independent MA tooltip panel preserves upgrade/quest explanations when native tooltips refresh; equipped upgrade slots show their suggested bag item.

# 0.5.68
- Vendor Buy Back control with last-item/price tooltip and item-change guard.
- General bag space warnings, separate from specialty slots.
- Search item type, stats, effects and required level.
- Save/equip Combat and Fishing sets through the native equipment manager when supported.
- Upgrade stat differences and linked quest statuses in item tooltips.
- Empty bag sections collapse; click headers to expand, or disable in Settings.
- Configurable 1/2/3/5-second auto-sort delay and vendor pause (default on).

# 0.5.67
- Orange Review badge and tooltip for known quest items whose links are all completed or previously active and now inactive.
- Active, repeatable and uncertain quest links suppress the warning. Activity history is separate per character.
- No automatic junk marking, selling or deletion.

# 0.5.67
- Orange Review badge and tooltip for known quest items whose links are all completed or previously active and now inactive.
- Active, repeatable and uncertain quest links suppress the warning. Activity history is separate per character.
- No automatic junk marking, selling or deletion.

# 0.5.66
- Auto-sort waits two seconds after the last bag change; further changes restart the delay.
- Rarity view also waits two seconds before repositioning items while clearing bags.
- Sort Once remains immediate.

# 0.5.65
- Keep rarity positions stable across tooltip/item-information refreshes; rebuild when physical bag contents change or rarity view is selected again.
- Avoid re-anchoring item buttons whose display positions have not changed.

# 0.5.64
- Reject secret API results before pet/player speed arithmetic and pet stat formatting.
- Unreadable pet health, damage, armor, attack power, resistance and XP show unavailable rather than interrupting inventory refresh.

# 0.5.63
- Restore Blizzard sorting for Sort Once and Auto-sort; remove MA sequential packing.
- Preserve linked rarity-view and Auto-sort controls.

# 0.5.62
- Rarity view enables Auto-sort; switching Auto-sort off restores physical slot order immediately.
- Keep both control labels and saved preferences synchronized, including existing rarity-view profiles.

# 0.5.61
- MA now packs each physical bag itself, preserving item order and moving empty slots to the end.
- Sequential moves are verified; stop on refused moves, combat, busy items or occupied cursor.
- Specialty bags remain separate; no selling, item use or stack merging.
- Rarity setting explicitly says display only.

# 0.5.60
- Sort Once waits for cursor/item movement and reports whether bag contents actually changed.
- Capture game error messages during sorting for diagnosis; /ai sortdebug includes the last result.
- Prevent overlapping sorting requests during the result-check window.

# 0.5.59
- Rename Clean Up to Sort Once, including the Settings explanation.
- Add /ai sortdebug to report native sorting exclusions and pending-sort state.

# 0.5.58
- Enabling auto-sort queues a sort of existing bag contents instead of only recording their layout.
- Pending sorts wait for combat, cursor items and game-locked moving items to clear.

# 0.5.57
- One-time welcome message explains /ai, Bind B / Bind C, and Settings.
- /ai help repeats the welcome tips whenever needed.

# 0.5.56
- Settings: saved Typical / Slightly larger bag icon size toggle. Typical remains the default.
- Slightly larger icons are 10% larger, with 13 slots per row; typical fits 14.
- Size changes are allowed out of combat, preserving secure item actions.

# 0.5.55
- Bag rows use the available panel width: 14 full-size slots per row at the current window size instead of 11.
- Larger bags wrap only when necessary; physical slot order and native item interactions are preserved.

# 0.5.54
- Apply approved typography: matching purple section bars, gold headings, white values and consistent spacing across character tabs.
- Brighten reputation gradients and alternating data rows; align numeric currency amounts to the right.
- White character class line, lavender guild name, and gold active-tab labels.
- Preserve native item interactions and stat tooltips.

# 0.5.53
- Matched Stats/Currency/Titles section typography to Reputation: same 13-point font, title case instead of oversized all caps. Body labels and values retain the shared 12-point face and semantic colors.
- Updated Skills/Reputation top headings to title case. No data or interaction changes.

# 0.5.52
- Rebuilt Stats as independent guarded rows: General, Primary Attributes, Weapons, Modifiers, Defense and Resistances. Uses effective resistance, full attack power bonuses and correct ranged-damage return positions.
- Gold left labels and right-aligned values with green bonuses, alternating plum rows and section headings. Removed text-height measurement from row rendering.
- Hover stat rows to invoke the client's native paper-doll stat updater and tooltip handlers on MA-owned frames; unavailable details are labeled honestly.
- Tests cover all 34 rows, missing/erroring APIs, numerical calculations and native tooltip dispatch. In-game layout/tooltips require confirmation.

# 0.5.51
- Reset all reusable page rows, labels and progress decorations before rendering a tab. Previous contents cannot remain if the next render is interrupted.
- Reset scroll position on tab changes, restore progress shine only for progress rows, and tolerate unavailable text-height measurements.
- Tested Skills/Stats/Reputation/Currency/Titles transitions and interrupted cleanup in a mocked UI; strict compilation and item-handler checks passed.

# 0.5.50
- Character identity header: larger gold name, class-colored level/class line, lavender guild line, dark inset and gold divider.
- Stats, Currency and Titles: larger section headings, gold labels, bright values and alternating plum row backgrounds. Titles omit the meaningless empty value dash.
- Syntax, strict compilation, capture-limit and inherited click checks passed. In-game visual verification required; interaction handlers unchanged.

# 0.5.49
- Fixed blank NEW badges: combat refresh could clear the text and later normal refresh would show the badge without restoring its label. Both paths now retain NEW and control visibility independently.
- Explicit badge drawing layers keep NEW/UP text above backgrounds and badge backgrounds above their borders.
- Item-use, bank/AH and Junk/Keep menu handlers are unchanged.

# 0.5.48
- Junk/Keep menu has an X to dismiss without changing the rule; right-clicking the same item's lock again also dismisses it.
- A checkmark and highlighted label identify the saved rule. Automatic is selected when no manual Junk/Keep rule exists.
- Native item-use and bank/AH handling are unchanged.

# 0.5.47
- Bank/AH default bags close through native CloseAllBags(owner), following the existing merchant approach. No individual CloseBag loop, forced update, or MA inventory refresh occurs inside the native bag-open hook.
- The native owner check preserves manually opened bags. Bank and auction panels remain available; combat avoids bag-close calls.
- Regression checks cover owner routing, manual-bag preservation, combat guards and unchanged item-click code. Live potion use after bank/AH visits still requires in-game verification.

# 0.5.46
- Regression isolation: removed 0.5.45 bank/AH CloseBag calls and inventory refresh from the OpenAllBags post-hook following reported blocked potion use. Retained preexisting merchant behavior and native item click handlers.
- Bank/AH auto-opening now runs after native event handlers. Default bags may remain visible alongside MA until suppression can be verified without compromising item use.
- Static and mocked lifecycle checks cannot establish whether the live taint issue is resolved. Reload and test potion use in-game.

# 0.5.45
- Bank and Auction House interactions open MA Inventory and close only default carried bags, preserving native bank/auction windows. Handles event ordering with an OpenAllBags post-hook and a deferred close pass.
- Automatically opened inventory closes with the interaction; already-open inventory remains open. Protected changes defer during combat.
- Mock interaction lifecycle, strict Lua compilation, capture limits and native item-action checks passed. Bank/AH behavior needs in-game confirmation.

# 0.5.44
- Category filters use explicit item classes, cached-data/localized-type fallbacks and known equipment slots rather than accepting every nonempty equipment-location value. Gray gear remains Equipment as well as eligible for the independent Junk filter.
- Item-quality borders remain visible on dimmed nonmatches in and out of combat.
- Category/fallback/filter-combination tests, strict compilation and native-click checks passed; in-game confirmation remains necessary.

# 0.5.43
- Compact inset Q quest markers with a dark center and thin gold border. Fixed the border drawing over the background as a solid yellow block. Single-letter Junk/Keep markers share the compact size; UP markers and item actions are unchanged.

# 0.5.42
- Fishing poles are excluded from combat upgrade suggestions by weapon subclass. Equipped profession tools are also excluded as combat comparison baselines, preventing misleading UP badges while fishing.
- Item use, equipping, dragging and lure attachment handlers are unchanged.

# 0.5.41
- Moved bag scrolling controls outside the bag viewport into a dedicated right-side rail. Gold double chevrons replace UP/DN text; hover hints explain mouse-wheel support.
- Gold Q badges identify quest-related items using the same classification as the Quest filter. Native quest tooltips/markers remain intact. Q takes precedence over NEW/J/K badges; their tooltip information remains.
- Syntax/strict compilation, capture limits and inherited item-action checks passed. Visual verification required in-game.

# 0.5.40
- Fixed an invalid Lua escape in the new character header font path that prevented UI.lua loading.
- Strict Lua compilation reproduces the failure on 0.5.39 and passes on 0.5.40; capture-limit and native-click checks pass.

# 0.5.39
- Gold corner accents and highlights for bag and equipment slots; gear edging matches the updated progress bars. Item-quality borders remain.
- Framed plum character area with centered name/level/class/guild above the model and a clickable pet portrait shortcut.
- Added equipped ammunition slot 0 beside the ranged weapon, with live count and the same secure equipment click/drag handling.
- Preserved native bag action scripts and the confirmed lure interaction. Syntax/capture checks, combat visual-only regression and skills/pet/reputation data tests pass. Visual placement and equipped-ammo behavior require in-game confirmation.

# 0.5.38
- Reputation rows show standing names and progress within the current standing bracket.
- Skills and reputation share taller gold-edged progress bars with dark inset tracks, subtle highlights, centered values and teal/purple gradients where supported.
- Verified relative faction thresholds and missing data, plus existing skills/pet data, syntax and native item click checks. In-game visual confirmation required.

# 0.5.37
- Collapse identical skill rows within each category while preserving distinct ranks and progress bars.
- Pet tab lists active pet spellbook abilities and reported ranks; modern and legacy spellbook support, duplicates removed, scroll height adjusts to content.
- Pet resistances use the effective third UnitResistance result, matching Forever's native paper doll, and Enum.Damageclass where available. Missing values remain unavailable rather than invented zeroes.
- Verified skill deduplication, pet spellbook paths, effective resistance values, Lua syntax/capture limits, and native bag click preservation. In-game confirmation still required.

# 0.5.36
- Brighter additive gold search/filter glow with a white base, avoiding the previous green color multiplication.
- New class-stat upgrade candidates pulse green; other new items blue. Active filters take gold priority and nonmatches remain dim.
- Combat refresh retains upgrade classification. Existing recent-item baseline/expiry and all native item clicks are unchanged.
- Local pulse priority, combat visual-only, native click preservation, syntax and capture-limit checks pass. Visual result requires in-game confirmation.

# 0.5.35
- Equipment buttons explicitly set secure target-slot1 and mouse-release timing for lure/enchantment targeting. Native bag handlers remain unchanged.
- Tested the official Forever secure action code with an item-target cursor and key-down setting enabled. In-game verification still required.

# 0.5.34
- Junk includes automatic gray items (with protections) plus manually marked items. Right-click the small lock icon for Junk / Keep / Automatic. Never auto-sells.
- Settings: saved window-position lock and rarity display order, highest quality first within each physical bag. Clean Up still uses the native bag sorter.
- Search/category/rarity matches pulse gold; recently acquired items pulse blue for the existing 90-second period. Reload does not mark all items new.
- Smaller 16px lock buttons. Sale protection blocks locked slots only while a merchant is open; close the merchant to equip/use/enhance. Other addons and Blizzard bags are outside this protection.
- Equipment left-clicks securely delegate to native character slot buttons, enabling lure/enchantment targeting without overriding native bag handlers.
- Checked Lua syntax/capture limits, combat visual updates, item-use handler preservation, rarity ordering, lock behavior and native equipment delegation in local tests. In-game lure application still needs verification.
## 0.5.33 - Gray and manually marked junk finder

- Junk includes poor-quality items and items explicitly marked by the user; no spare-gear or completed-quest review list.
- Right-click the small lock icon for Mark as Junk, Always Keep, or Automatic. Choices persist by item ID and apply to all copies. Ordinary item right-click still uses/sells through Blizzard's native handler.
- J badge identifies junk; K identifies a saved Keep choice. Tooltips explain classification and show known stack vendor value. These badges take priority over NEW.
- Locked items are excluded. Automatic classification also excludes detected quest-related items, profession tools, and possible upgrades. Explicit manual Junk can override automatic role checks; it never overrides a lock.
- Keep is a junk-filter exclusion, not sale protection: use the lock to prevent direct sales. No automatic selling or deleting is added.
- Works with search, categories, rarity, and combat visual refresh. Syntax/capture, native-click, combat, and junk-rule tests passed; live UI confirmation remains required.
## 0.5.32 - Rarity dropdown

- Add a dropdown beside the search box: All Rarities, Poor, Common, Uncommon, Rare, Epic, Legendary, Artifact, Heirloom.
- Rarity combines with name search and category filters, including the visual-only combat path. Choose All Rarities to clear it; the search X still clears text only.
- Physical slots remain in place and nonmatching items dim. The popup closes after selection or closing inventory.
- Lua syntax/capture, native-click regression, and mocked combined rarity/search/combat tests passed.

## 0.5.31 - Search clear button

- Parent the X button to the search box at a higher frame level so the EditBox no longer intercepts its clicks.
- Clicking X clears the query and releases keyboard focus; the existing text-change handler refreshes results in and out of combat. Category selection is preserved.

## 0.5.30 - Combat-safe bag searching and visual refresh

- Keep physical slot positions stable in all filter views. Search/categories dim nonmatches instead of hiding and compacting protected item buttons, allowing searches to reach all slots during combat.
- Add a visual-only combat refresh for item icons, counts, search/category emphasis, and equipped icons. No protected button movement, visibility, mouse state, or action-attribute changes in this path.
- Clicking a lock in combat queues the desired state, reports that current protection remains unchanged, and applies changes after combat. Repeated clicks toggle the queued intention. Pending locks tint amber.
- Native bag-item click handlers and secure inventory drag handlers are unchanged. Armor changes remain subject to the game's combat rules; permitted weapon swaps retain the existing secure drag path. Sorting, layout changes, and binding edits remain out-of-combat operations.
- Lua 5.1 syntax/capture limits, inherited-click regression checks, and mocked combat search/filter/count/new-slot/lock-queue tests passed. Live combat behavior still requires user confirmation.
## 0.5.29 - MA Inventory

- Disable unused native-template new-item glow layers on MA slots. MA NEW badges use stable item IDs and total quantity increases, so cache completion or sorting does not mark existing items new.
- Quest filter also includes bag-slot quest associations, including items categorized as materials or equipment.
- Remember explicit item-to-quest links reported by the client. Red borders indicate all recorded linked quests completed, only when those quests are confirmed inactive and nonrepeatable. This is a review hint, not proof an item is safe to discard; unknown associations are not invented. Broken-item red borders retain priority and tooltip descriptions distinguish them.
- Locked item buttons retain mouse hover and full tooltips while click actions stay disabled. Lock-icon tooltips also display the item details.
- The working native bag-slot right-click handler and secure bag identity setup are unchanged.
- Validation: Lua syntax/capture limits, native-handler regression checks, and mocked quest/filter/highlight/locked-hover behaviors passed. In-game confirmation remains required.
# Aether Inventory Changelog

## 0.5.28

- Add a gold separator between Health/Mana/Speed and Armor/attributes.
- Show the run, swim or flight speed stat for the active movement mode, including while stationary, instead of instantaneous velocity.
- Refresh displayed Gear, Stats and Pet values every second while open and out of combat.

## 0.5.27

- Move Stats / Gear construction into its own function to stay below WoW's 60-upvalue compiler limit and restore addon loading.

## 0.5.26

- Brand the window and addon listing as MA Inventory. Retain existing folder and saved-variable names for upgrade compatibility.
- Center the character and equipment group farther right in the character pane.
- Split Stats / Gear into stacked stats on the left and a separate upgrade pane on the right.
- Show every upgrade in a fixed-height list with its own scrollbar and mouse-wheel scrolling. Keep the total above the list.

## 0.5.25

- Fix an item-use taint source: stop assigning Blizzard's native bagID field from addon Lua. Initialize it through SetBagID and its native attribute handler instead.
- Read bag and slot identities through Blizzard's GetBagID/GetID methods for tooltips, locks and diagnostics.
- Correct the visible version label, which remained at 0.5.23 in the 0.5.24 package.
- In-game confirmation of food, potion, vendor and Feed Pet interactions is still required.

## 0.5.24

- Build bag slots as permanent Blizzard-native `ItemButton` frames using an XML template, matching the WoW Forever pattern used by Baganator.
- Stop adding secure drag handlers and custom bag/slot attributes to native item buttons; Blizzard now owns item use, drag, and vendor clicks.
- Keep each slot tied to one physical bag and slot for the life of the UI, and retain Aether lock protection by disabling input for locked slots.

## 0.5.23

- Prime the pre-created secure bag slots invisibly at login so the game initializes them before use.
- Keep the 0.5.20 inventory layout, colors and button construction.



## 0.5.20

- Use WoW Forever's native bag-item button behavior for right-clicking items to consume, feed pets, or sell at vendors.
- Preserve locked-item protection by disabling mouse actions on locked bag slots while leaving the lock control available.
- Correct the Pet tab's oversized food label.



## 0.5.19

- Fix the Pet tab food label rendering at oversized font; keep it compact and wrapped.


## 0.5.18

- Rebuild the Pet tab as a Blizzard-inspired companion sheet with a live model, grouped stats, six resistances, bond/diet details and pet XP when available.


## 0.5.17

- Replace the nonworking chat link with a popup containing the selectable Venmo URL.


## 0.5.16

- Make Donate via Venmo post a native clickable link in chat; the addon cannot open an external browser directly.



## 0.5.15

- Enlarge the main window and expand the character, gear, and bag viewing areas.
- Center the Stats / Gear heading and the quick-stat rows; keep upgrade details clear of the footer.



## 0.5.14

- Add an X button to clear bag-slot searches, shown only while a search is active.
- Make Donate via Venmo use WoW's URL link handler and replace its blank edit field with a visible clickable link fallback.
- Add the note "Donations help fund ongoing development" beside the Venmo button in Settings.
- Shorten the item search field to leave more room in the bag header area.
- Color quick-stat labels gold; show values white by default and green when the game reports an increase.
- Add Strength, Intellect, and Spirit to the Gear quick stats and show the upgrade count on its own line.



## 0.5.13

- Add a Donate via Venmo link to the bottom of the Settings tab.
- Space the quick-stat rows and move the upgrade detail text lower to improve readability.
- Center section headings inside their header bars.
- Use secure bag-slot item actions for right-clicking potions, usable health items, and food; vendor right-click sales continue using the container API.


## 0.5.12

- Add current Health, Mana, and Movement Speed to the Gear tab's Stats / Gear quick summary.
- Keep armor, Agility, Stamina, and upgrade count visible on the second summary line.

## 0.5.11

- Keep right-click vendor sales on the working container-item API, but route ordinary item use through SecureActionButtonTemplate to avoid the protected-action block.
- Resolve ordinary right-click use from the selected item's link; keep exact bag-slot secure actions for item-target spells such as Feed Pet.
- Disable secure use actions while a merchant is open and continue blocking locked items from sale or use.

## 0.5.10

- Route right-click use and vendor sale through `UseContainerItem`, matching Blizzard's bag-button behavior instead of the secure item-action parser.
- Route left-clicks to item-target spells through the same bag API, while preserving ordinary left-click and drag behavior.
- Keep locked items blocked from right-click actions and bag-slot dragging.

## 0.5.7

- Replace the ineffective right-click macro route with the secure item action's explicit bag/slot attributes.
- Register the bag slots for any mouse-button release so right-click use and vendor sale reach the secure action handler.
- Keep the secure item-target action on the same bag/slot attributes for Feed Pet and similar item-targeting actions.

## 0.5.6

- Fix right-click item use and vendor sale by routing both through a secure `/use bag slot` action.
- Prevent locked items from being dragged from Aether Inventory, including onto a vendor frame.
- Use the same secure container-slot action for item-targeting clicks such as Feed Pet.

## 0.5.5

- Fix the missing per-item lock controls by using the correct built-in lock texture paths and cropping their transparent button-sheet margins.
- Enlarge and brighten the lock control; unlocked items now show a visible gold lock, while protected items show a brighter green-gold locked state.

## 0.5.4

- Add a per-item padlock control to bag slots. Item GUIDs keep the lock attached as items move or auto-sort; item-link/ID fallback locks matching copies safely.
- Block vendor right-click sales and item-targeting actions such as salvage for locked items.
- Show the lock state in the slot and tooltip and persist it in SavedVariables.

## 0.5.3

- Remove the oversized footer backing and present capacity and currency as a compact outlined text row, repositioned clear of the decorative green flourish.

## 0.5.2

- Move the bag-capacity summary into a high-contrast footer plate in the left panel.
- Restore the carried gold, silver, and copper amount in a separate right-aligned field so it remains visible beside the summary.

## 0.5.1

- Rework category and search filtering into compact matching-item rows; hide empty bag sections in filtered views and show a clear no-results message.
- Preserve each filtered button's real physical bag and slot identity for drag, equip, use, and vendor actions.
- Reflow the footer into the left panel so bag capacity and currency no longer overlap the bottom controls.

## 0.5.0

- Split available capacity into general-bag and specialty-bag free slots, and label each specialty bag with the item families it accepts.
- Make category/search filters hide nonmatching items, and add a 90-second Recent filter with a NEW marker for newly acquired items or stack increases.
- Add visible progress bars to Skills and Professions rows.
- Expand the Pet tab with movement speed, armor, damage range, attack power, critical strike, and all six resistances when the client exposes those values.
- Improve auto-sort scheduling by watching bag updates, seeding the initial layout at login, and retrying safely while the cursor holds an item.

## 0.4.4

- Fix the malformed `Bindings.xml` root that caused the client to report “no element found” during addon loading.

## 0.4.3

- Close the Blizzard bags synchronously in the merchant open-bag post-hook, before a frame can be drawn, to remove the brief flash.

## 0.4.2

- Close Blizzard's native bags after WoW Forever's merchant frame opens them, leaving Aether Inventory as the visible bag window.
- Use a post-hook and close synchronously after the merchant's open-bag call completes; skip the close during combat or after the merchant window closes.

## 0.4.1

- Make Auto-sort an actual persisted Aether Inventory option: bag changes are coalesced and sorted after a short delay, out of combat and only when the cursor is clear.
- Track the sorted bag layout so the sort's own update events do not create a repeated sorting loop.
- Raise Aether Inventory over other windows when a merchant opens.

## 0.4.0

- Add red `BROKEN` and amber `LOW` durability markers to equipped gear and damaged items in the bags; low durability means 20% or less.
- Tint equipment outlines by condition, add durability details to item tooltips, and show a broken/low item count in Gear.
- Refresh durability warnings when the client reports durability changes.

## 0.3.9

- Automatically open Aether Inventory when a merchant opens, and close it afterward only if the merchant opened it.
- Keep normal vendor item-use/sell behavior by leaving Blizzard's own bag buttons and container frames untouched.

## 0.3.8

- Use the secure `item` attribute with an explicit `bag slot` item string for right-click actions, including quest-item use.
- Remove reliance on deprecated `bag` and `slot` action attributes while preserving merchant sale macros.

## 0.3.7

- Arm each bag slot's secure left-click item action only while the client reports an item-target spell is active, matching the Yum-then-food workflow.
- Keep normal left-click/drag behavior unchanged outside item targeting; preserve right-click use and merchant sale.
- Remove reliance on the previous static target-bag attributes, which did not work in the user's client.

## 0.3.6

- Match the in-game Feed Pet flow: activate the Yum ability, then left-click compatible food in an Aether Inventory slot.
- Add secure item-target bag/slot attributes to bag slots so the click can select the food for the active spell.
- Remove the extra addon Feed Pet button; keep the Pet page's food guidance and preserve right-click use/vendor selling.

## 0.3.5

- Trial right-click pet-food macro; superseded by the native Yum-then-food flow in 0.3.6.

## 0.3.4

- Use SecureActionButton's native item action for right-click use outside vendors; switch to Blizzard's container-slot macro path only while a merchant is open so gear sells instead of equipping.
- Use Forever's pet-exists conditional for Feed Pet, then the exact compatible food name; remove the incorrect `@pet` spell target.
- Combine armor, agility, stamina, and upgrade count on one stats line; move the upgrade list clear of the fixed footer.

## 0.3.3

- Replace the Feed Pet text macro with the secure spell action and an explicit target bag slot, using the client's native post-cast item-target path.
- Clear the secure spell and target attributes when no eligible food is available or feeding is unavailable.

## 0.3.2

- Restore B to the backpack and C to the character panel when unbinding has no recoverable saved action, including older addon settings that stored an empty action.

## 0.3.1

- Fix the Feed Pet action to use WoW Forever's pet-targeted spell and exact food-name macro syntax. Avoid numeric bag-slot `/use`, which can equip items instead of feeding.

## 0.3.0

- Add a Pet tab to the character panel with current pet name, family, level, health, happiness, loyalty, and diet where available.
- Add a secure Feed Pet button that selects compatible bag food through WoW Forever's pet-info API; disable it without a living pet or compatible food and while a merchant is open.
- Keep the inventory registered for Escape-to-close.

## 0.2.9

- Add the named inventory window to WoW's Escape-close list so Escape closes it like the default character and bag windows.

## 0.2.8

- Use a secure `/use bag slot` action for right-clicks so merchant-open clicks sell items just like the original bags, while preserving item use/equip behavior elsewhere.

## 0.2.7

- Make the X close control and B/C key toggles use secure click handlers so the window can open/close without blocked addon actions.
- Skip protected bag-slot layout refreshes during combat and refresh again when combat ends.

## 0.2.6

- Persist selected B/C toggle keys in addon settings and recreate the named click target on login, then reapply the keys after reload.
- Make the Bind B/C controls switch to Unbind B/C after assignment; unbinding restores the key's previous action when available.

## 0.2.5

- Add a Settings tab with WoW's RGB color picker for the window artwork tint, bag-section background, bag header, and item-slot background.
- Save color and opacity choices per character and add a one-click reset to the original purple palette.

## 0.2.4

- Remove the solid footer backing and move the bag-space text above the gold divider.

## 0.2.3

- Bind B/C through direct click bindings so the selected key toggles the window without the unsupported legacy XML binding declaration.
- Compare generic one-handed weapons only against the main hand; exclude Skinning Knives and Mining Picks from gear-upgrade scoring.
- Add a dark gold-edged backing behind the bag-space footer for readability.
- Read armor from WoW Forever's `UnitArmor` API, with legacy `GetArmor` fallbacks.

## 0.2.2

- Fixed a Lua syntax error in the Currency page that prevented the addon UI script from loading and left `/ai` unavailable.

## 0.2.1

- Added Gear, Stats, Reputation, Skills, Currency, and Titles pages to the character panel, with scrollable lists for long pages.
- Added Clean Up using WoW Forever's native bag sorting, plus a toggle for the client's backpack auto-sort setting.
- Replaced unsupported scroll arrow symbols with readable UP and DN labels.
- Corrected upgrade comparisons so empty equipment slots do not create upgrade suggestions; items are only compared against equipped gear.
- Refreshes character pages from stat, reputation, skill, currency, title, equipment, and bag update events when available.

## 0.2.0

- Added secure drag-and-drop between physical bag slots and equipment slots, including moving equipped items back into bags.
- Right-click bag items to use/equip them or sell them while a merchant is open.
- Added Use B and Use C controls that save the addon toggle in the current keybinding set.
- Added the WoW: Forever reagent bag to the inventory view.
- Display actual bag names when `C_Container.GetBagName` provides them.
- Replaced the unreadable arrow glyphs with `UP` badges and green item/equipment-slot outlines.
- Kept the original purple-and-gold visual design and bag layout.

## 0.1.0

- First experimental build, separate from Aether Encounter.
- Character model, equipped gear slots, and physical-bag grid in one window.
- Free-slot indicators, live search, category filters, and advisory gear scoring.
- Secure right-click item action, plus the native bag window as the movement fallback.
