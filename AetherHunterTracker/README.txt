Aether Hunter Tracker 0.2.2
============================

WHAT IT DOES
------------
Shows nearby NPCs (including neutral and hostile creatures) whose type matches
your active Hunter tracking: Beasts, Humanoids, and Undead. Player characters
are not included. Click a listed creature to set the WoW map's native waypoint
when the client provides its position. Rare, elite, and boss classifications
are highlighted with bold orange text and a badge.

OPENING THE WINDOW
------------------
Type /aht or /huntertracker. Type the command again to toggle the window.
Drag the lower-right corner to resize it. Open Options to set the panel
opacity and switch to Minimal mode, which removes the decorative header and
frame while keeping the tracking status and creature list. Position, size,
opacity, and style are saved per account.

IMPORTANT LIMITATION
-------------------
WoW Forever exposes which tracking ability is active, but does not expose
the minimap's tracking blips as a list of creature names and coordinates.
This addon therefore lists matching creatures currently available as visible
nameplate units. Turn on enemy nameplates and bring the creature into view.
WoW Forever's exact distance API is group-only, so enemy NPC distance is shown
as unavailable instead of a misleading zero. The client's UnitPosition API is
also limited to the player and group members, so clicking an NPC may not have
a usable map position. The addon explains when it cannot place a waypoint; it
will not invent coordinates from a tracking blip.

INSTALLATION
------------
Extract the AetherHunterTracker folder into:
World of Warcraft\_forever_\Interface\AddOns\
Then enable Aether Hunter Tracker in the AddOns list or reload the UI.

COMMANDS
--------
/aht             Toggle the tracker
/aht show        Open it
/aht hide        Close it
/aht status      Report detected tracking and visible matches
/aht minimal     Toggle Minimal mode
/aht opacity 65  Set panel opacity to 65 percent
/huntertracker   Toggle the tracker
