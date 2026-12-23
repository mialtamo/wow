# MA Group Finder 0.1.0

Enhances WoW Forever's native Looking for Group browser.

- Hover a listing: every displayed member now has an explicit class and level beside their name, followed by Blizzard's existing role icon.
- Group listings show a compact leader class/level label beside the playstyle line.
- Uses server-provided LFG member data; unavailable values read Class unknown / Lvl ?. Never guesses class from role.
- Preserves native selection, roles, invites, messaging, comments, activities and delisted warnings. Does not send messages or queries, or modify inventory handlers.
- `/malfg` displays status; `/malfg on` and `/malfg off` enable/disable. Reopen the browser to refresh labels.

Install the MAGroupFinder folder alongside other addons. A newly added addon may require returning to character selection or restarting WoW before it is discovered. Enable MA Group Finder in the AddOns list.

The native tooltip only lists individual members for groups of up to ten; this version preserves that behavior. This addon does not supply a separate group finder or auto-invite functionality.

Source reference: https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_Browse.lua

Validation: Lua syntax/strict compilation and mocked tooltip/listing lifecycle checks. Live layout requires in-game confirmation.
