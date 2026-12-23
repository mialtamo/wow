MA DPS 0.1.0 — WoW Forever (16001)

Install the MADPS folder in Interface/AddOns, then restart WoW if this is a new addon.
Enable MA DPS in the AddOns list. /madps opens the meter; /madps help lists commands.

Features
- Eleven native meter modes; current, overall and available prior fight selection.
- Up to four independent windows, optional attachment to the first window.
- Class colors/icons, totals, per-second values, public contribution percentages.
- Click player rows or Me for spell totals; pet names are displayed where supplied.
- Native pet accounting is preserved: no speculative merging or extra pet totals.
- Post-combat personal ability comparisons; up to 20 character-local summaries.
- User-previewed top-five chat reports; no automatic sending.
- Solo/party/raid previews, resizable windows, scale/fonts/opacity, minimal theme.
- Position locking, display rules, character-local layout profile, visible scrollbars.
- No combat-log dependency and no dependency on other MA addons or Details.

Data limitations
Live restricted values are passed to UI widgets without arithmetic. Percentages,
reports, comparison history and spell lookup require accessible data. There are
no fabricated crit counts, cast counts, buff uptime, inferred pet ownership or
historical DPS graphs. Deaths is the native meter view, not a death timeline.
The native service owns fight retention and resets. Clearing MA history does not
reset other meters. A native reset clears MA history to prevent session-ID reuse.
Reports and comparisons need post-combat data; previews cannot be reported.

Validation required in client
Compare current/overall damage and healing with Blizzard/Details, including a
hunter and pet, target changes, combat transitions, dungeon fights and /reload.
Inspect 1/5/20-row previews, resizing, scrolling and multiple windows.
