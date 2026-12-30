# Collector's Codex 0.3.0 (beta)

**The Codex now works on Retail.** This is the first update since 0.1.0.

## Before you update

- **Restart the game fully** after installing. A `/reload` doesn't load the new files.
- **On Retail, update Global Alt Helper to 0.5.4 or newer before you scan.** With an older version, a full Retail scan makes its saved file too big for the game to load, and its saved data is lost.
- **New on Retail?** Type `/gah scanitems` once. The Codex needs that scan to show your sets.

## New on Retail

- **Every page works on Retail:** the Card, Roster, Album, Here, Wardrobe and Community, plus grades, the set popup and the item tooltips.
- **The sets from the Collections window's Sets tab are in the Album.** Each variant (Normal, Heroic, Mythic and so on) is its own set. If a set from your scan has only looks that a Sets tab set also has, only the Sets tab one is listed.
- **Sets for every level** up to the game's maximum.
- **An expansion filter** in the Album and the Wardrobe. Sets whose expansion isn't known are under "Other".
- **Here follows your level.** It lists sets with pieces from your zone, then world-drop sets close to your level, within the levels the zone scales to.
- **A community for each realm.** Connected realms count as one. Each realm has its own records, seasons, hunt notices, Hall of Fame and streak, and names are shown with their realm.
- **A Daily Commission and hot zone for Retail,** picked from 92 zones across the expansions, from Classic to Midnight.

## Changes in both games

- **Sets are built a little at a time,** so a large collection shouldn't freeze the game. Pages show "Building sets…" until they're ready.
- **The free roll waits for Global Alt Helper's item scan to finish.** Until then, a chat line tells you what it's waiting for.

## Fixes

- **Free roll:** in 0.1.0 it could run before the item scan had finished and grade nothing. If that happened to you, it runs again. Grades you already have don't change.
- **Album:** sets with nothing to collect, shown as "0 / 0", are no longer listed.
- **Card:** a long realm records line no longer overlaps the daily streak.

## Good to know

- The features between players have been tested with simulated players, but not yet with many real players on a live realm. Please report anything odd on [GitHub](https://github.com/Grinamdord/collectors-codex/issues).
- A Daily Commission can only be completed on an English game client.
- Only WoW: Forever and Retail are supported. The Classic versions listed in 0.1.0 have been removed.
