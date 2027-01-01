# Collector's Codex

A World of Warcraft addon for **WoW: Forever** and **Retail** that turns transmog collecting into a game. It works
alongside [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) and Global Alt Helper.

The addon:

- groups your appearances into sets;
- grades every set piece you obtain;
- gives you a Collector's Card to show off;
- connects you with other collectors on your realm;
- on WoW: Forever, turns your finished sets into cards for a game against the world's NPCs.

## Requirements

- WoW: Forever or Retail (12.x clients). On Retail the community is kept separately for each realm, and a group of
  connected realms counts as one. The Daily Commission can only be completed on an English game client, in either game.
- **AllTheThings**: tells the Codex which appearances you've collected.
- **Global Alt Helper**: supplies the item scan the sets are built from. On Retail, use 0.6.0 or newer before running
  `/gah scanitems`: with an older version a full scan makes its saved file too big to load, and its data is lost.

The Codex only reads the other two addons' data. It never changes it.

## Installing

1. Copy (or link) `addon/CollectorsCodex` into the `Interface\AddOns` folder of the game's `_forever_` or `_retail_`
   folder.
2. Restart the game fully. A `/reload` isn't enough to pick up a new addon or new addon files.
3. Open the Codex with `/codex`, or from the AddOns menu on the minimap.

## Using it

The window has seven tabs, or six on Retail:

| Tab | What it shows |
|---|---|
| Card | Your Collector's Card: rank and title, your best finished sets with grades and editions, the daily streak and Commission, and your season standing. |
| Roster | Your characters, with level, class and armour type. |
| Album | Every set, with progress and grades; click one for its pieces. |
| Here | Sets with pieces to find in the zone you're in. |
| Wardrobe | Browse sets on your character's model, one click per look. |
| Cards | WoW: Forever only: the cards your finished sets give, and the card game. |
| Community | The hunt noticeboard, the monthly season standings and the Hall of Fame. |

Useful commands:

| Command | What it does |
|---|---|
| `/codex` | Open or close the window. |
| `/codex today` | Today's Commission, the hot zone and your streak. |
| `/codex card First Last` | View another Codex user's card (`/codex card Name-Realm` on Retail). |
| `/codex post <text>` / `/codex unpost` | Put up or take down a hunt notice for your zone. |
| `/codex ask` | Ask the NPC you're targeting for a card game (WoW: Forever). |
| `/codex practice` | Play a practice card match anywhere, with no target and no reward (WoW: Forever). |
| `/codex records` | How many realm records you hold and know of. |
| `/codex setsize N` | The fewest pieces a named set needs (2 to 10; default 3). |
| `/codex community` | Turn the community features on or off. |
| `/codex hidecard` | Hide or show your card to other players. |
| `/codex minimap` | Hide or show the minimap button. |

## Screenshots

| | |
|---|---|
| ![The Collector's Card](art/screenshots/1-card.png) | ![The Album](art/screenshots/2-album.png) |
| The Collector's Card (alt names blurred) | The Album |
| ![A set page](art/screenshots/3-set-page.png) | ![The Wardrobe](art/screenshots/4-wardrobe.png) |
| A set page, with the character wearing the set | The Wardrobe |
| ![The Here page](art/screenshots/5-here.png) | |
| The Here page (alt names blurred) | |

## Current capabilities

<!-- README:current-capabilities:START -->
- Works on WoW: Forever and Retail.
- Sets built from your items, matching Global Alt Helper's Sets page.
- Blizzard's own transmog sets, on Retail.
- A grade from Battered to Pristine on every set piece, with rare Masterworks.
- A one-time free roll for everything you'd already collected.
- An album of set cards with Bronze to Masterwork editions.
- Filters for armour, level and progress, plus expansion on Retail.
- A set page and Wardrobe showing your character wearing the set.
- A popup when a new look moves a set forward.
- A Collector's Card with your rank, title, best sets and alts.
- A Here page listing what to chase in your current zone.
- Luck verdicts for rare and boss drops, shown in item tooltips.
- Find other Codex users on your realm or connected realms and view their cards.
- Realm records for every set, shared between users.
- A shared Daily Commission, a two-hour hot zone and a daily streak.
- A hunt noticeboard for finding farming company.
- Monthly seasons and a Hall of Fame.
- A Settings page, opened from the title-bar gear.
- On WoW: Forever, a painted card for every finished set of five or more items.
- On WoW: Forever, a card game against NPCs you find in the world, with hints to lead you.
- On WoW: Forever, 52 character cards to win from opponents and enemies, for levels 1-60.
<!-- README:current-capabilities:END -->

## AI-made pictures

The paintings on the cards were made with an AI image generator (Google Gemini). The texts on the cards were written with
AI help too.

## Development

- The addon is Lua 5.1 (the game's version). See `CLAUDE.md` for the project's rules.
- Run the tests from the repository root with `node tests/run-all.js`. They need [fengari](https://github.com/fengari-lua/fengari):
  run `npm install` once in `tests/`.
- `node tests/run-all.js --real` also builds the sets from this computer's saved Global Alt Helper data and checks
  that they match Global Alt Helper's own Sets page.
- To rebuild the icon from `art/icon.svg`, run `tools/build-art.ps1`.
- To build the release zip (`dist/CollectorsCodex-<version>.zip`, the version from the .toc), run
  `powershell -ExecutionPolicy Bypass -File tools\build-release.ps1`. The CurseForge page text is in
  [docs/curseforge-description.md](docs/curseforge-description.md).
- Design and history:
  - [docs/prd/](docs/prd/): what was planned.
  - [docs/adr/](docs/adr/): why it was built this way.
  - [docs/issues/](docs/issues/): the work items.
