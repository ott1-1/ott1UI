# Changelog

## 8.4.1 — 2026-12-18

- The second prompt also applies the Blizzard Edit Mode layout named ott1UI and the Blizzard Cooldown Manager layout for your current spec.

## 8.4.0 — 2026-12-18

- On a new character, ott1UI shows a prompt titled ott1UI that asks "Enable Addons?" with Yes and No.
- Yes enables BigWigs, Northern Sky Raid Tools (including Kit, Loot Council, and UI), Baganator, Syndicator, the EllesmereUI modules used by ott1UI, and all ott1UI modules. EllesmereUI Bags is turned off so it does not conflict with Baganator.
- After that reload, a second prompt asks you to reload again. That reload applies the ott1UI profiles, including the EllesmereUI profile named ott1.
- No is remembered for that character, and the prompt does not come back.

## 8.3.4 — 2026-12-17

- Friend groups now stay with the same people after a full game restart. Battle.net account IDs change every session, so membership is stored by BattleTag instead. Groups assigned before this update need to be set again.
- The footer now reads "Guild: x/y" and "Friends: a/b", separated by a vertical line.

## 8.3.3 — 2026-12-16

- Added an ignore list for viewing, adding, and removing ignored players.
- Moved the friends window to the left side of the screen.
- The footer now shows guild and friends online counts, separated by a vertical line.

## 8.3.2 — 2026-12-16

- Added a Who tab search for players by name, guild, or zone, with results showing level, class, and zone.
- Added the addon version to the friends list footer.
- Refined the alignment of the group expand, collapse, and delete controls.
- Performance improvements.

## 8.3.1 — 2026-12-15

- Made ott1UI Friends more aesthetically pleasing.

## 8.3.0 — 2026-12-15

### Addon updates

- Created ott1UI Friends to reskin and extend the friends list, including friend groups, game details, and a raid roster view.
- Improved friend and group sorting, and shortened long game details with ellipses.


## 8.2.0 — 2026-12-15

### Addon updates

- Added Blizzard Cooldown Manager import support for all 40 specializations. The installer imports layouts for the class currently being played, applies them to the matching specializations, and includes them in **Import Everything**.
- Added a prompt when a class is missing its Cooldown Manager layouts. **Yes** imports that class’s layouts; **No** remembers the choice for that class. Successful imports close the prompt without reloading the game.
- Added a confirmation prompt to `/nuke`. Confirming deletes all saved Cooldown Manager layouts without reloading.
- The Cooldown Manager import button greys out after a successful import.
- Updated addon chat messages to use consistent success and error prefixes.
- Refreshed the installer window: moved the Profiles and CVars tabs into the header, removed the header strip’s title and background while keeping the close button, and set the main window background to 80% opacity.
- Set the Cooldown Manager prompts to match the installer’s styling, use the class color in the missing-layout message, pulse smoothly when shown, and allow them to be dragged.
- Updated all addon `.toc` versions to `8.2.0`.

### UI profile updates (not addon changes)

- **EllesmereUI:** Enabled Cast Bars in Mythic+ Tools.
- **EllesmereUI:** Updated the Focus Cast Bar color.
