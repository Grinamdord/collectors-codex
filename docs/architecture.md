# Architecture

## System Overview

Collector's Codex is a single World of Warcraft addon for WoW: Forever (12.x client, Lua 5.1). It has no server and
no build step: the game loads the files in `.toc` order into one shared namespace. It reads Global Alt Helper's saved
data and asks AllTheThings live, both only through one bridge file each, and never writes to either. Everything the
Codex owns lives in one account-wide saved table, `CollectorsCodexDB`. Grades, the Daily Commission and the hot zone
come from fixed hashes, so every client works them out the same way. The community runs between clients: users find
each other through a public channel's member list and exchange everything else by addon whisper through one slow
queue. The pure logic in each module is unit-tested under Node with fengari, and an optional pass runs the set
catalogue on the owner's real saved data.

---

## Modules

<!-- ARCH:modules:START -->
Files load in this order (from `CollectorsCodex.toc`); a module may use only those loaded before it at load time,
and any module when called later. Arrows show "uses".

```mermaid
flowchart LR
  Grades --> SetCatalogue
  TransmogSets --> SetCatalogue & GahBridge
  Album --> SetCatalogue & TransmogSets & AttBridge & GahBridge & Grades & Zones & Records
  Card --> Album & GahBridge & Grades & Records & Calendar & Season
  Roster --> GahBridge
  Here --> Album & SetPage & SetCatalogue & GahBridge & Zones & Records & Calendar
  Wardrobe --> Album & SetPage & GahBridge & Grades
  SetPage --> Album & SetCatalogue & Grades & Luck & Records
  Toast --> Album
  Luck --> GahBridge & Grades
  Tracker --> Album & Grades & Luck & Calendar & Season & Records
  CardView --> Comms & Card & Album & SetCatalogue & GahBridge & Grades
  Records --> Comms & Album & SetCatalogue & Grades & Season
  Community --> Comms & Records
  Season --> Comms & Records & Grades & Community
  Minimap --> Comms
  People --> Grades & CardRules
  CardRules --> Grades
  CardMatch --> CardRules & SetCatalogue
  CardOpponent --> CardMatch & CardRules & People & Album
  CardNpcs --> CardOpponent & CardMatch & CardTable & CardHand & Cards & Luck
  Cards --> Album & People & CardRules & CardTable & CardNpcs & CardHelp
  CardTable --> CardMatch & CardOpponent & CardNpcs & CardHand & Cards
  CardHand --> CardMatch & CardOpponent & CardTable & Cards
  CardHelp --> CardMatch & CardRules & CardOpponent
  CardDrop --> CardNpcs & CardOpponent & Cards & Luck & Album & Toast
  Toast --> Cards & People & CardDrop
```

Every page also uses Window.lua's page registry, and every file but the bridges, SetCatalogue.lua, TransmogSets.lua and
Zones.lua uses Core.lua's saved data, printing and shared helpers (ADR-019). SetCatalogue.lua and Zones.lua take only
the game's max level from Core.lua; Core's `/codex` command calls into most modules.
Besides Core, Calendar.lua, SetCatalogue.lua and Zones.lua use no other module, and Settings.lua uses only Core and
Window.

Two games, one addon: `ns.Game` in Core.lua is the only place that tells Forever from Retail (ADR-022).

Shared helpers, and where they live:

- **Core.lua:** `ns.C` (the dot, dash and gold colour), `Trim`, `PathParts` (" > " source paths), `SafeText` (text
  from other players), `Safe` (pcall that prints "<label> error"), `InCombat`, `ServerNow`, `Count`, `ClassName`,
  `Every` (a timer that runs while a frame shows), `UI.Border`/`UI.Paint`, `Need` (the "restart the game" check for a
  module that didn't load) and the settings list (ADR-020): `RegisterSetting`, `Setting`, `Settings` and
  `ChangeSetting`. It also has `ns.Game` (game, max level, an item's expansion, the realm key and the
  `/codex gameinfo` report), `RealmDB` (where the community's data is kept, ADR-026) and `RealmNow` (the realm clock).
  Core, Comms, CardView, Cards and Minimap each register their own settings, and the Settings page and the slash commands both
  change them through `ChangeSetting`.
- **Comms.lua:** `SendAll`, one message to every other Codex user, and `Qualify`, which makes a Retail name
  "Name-Realm" (ADR-027).
- **Album.lua:** `WhenReady`, which keeps work until the set list is built (ADR-024).
- **SetPage.lua:** `FillHeader` and `FillPieceIcon`, shared with the Wardrobe.

| File | Role |
|---|---|
| Core.lua | Saved-data setup (`InitDB`, `RealmDB`), game info (`ns.Game`), printing, the shared helpers, the `/codex` command, AddOns-menu hooks. |
| GahBridge.lua | The only reader of Global Alt Helper's saved data (alts, item scan, kills). |
| AttBridge.lua | The only caller of AllTheThings: counting mode and "is this look collected?". |
| SetCatalogue.lua | Builds the set list from GAH's items; a Lua copy of GAH's `web/sets.js` grouping. `Merge` adds the transmog sets. |
| TransmogSets.lua | The only reader of the game's transmog sets, for the set list; gives them scan-shaped pieces. |
| Grades.lua | Grade rolls (hash), bands, Masterwork, free roll, set grade and edition; the account's saved grades. |
| Zones.lua | Forever's zone level ranges, and the 10-level groups up to the game's max level. |
| Window.lua | The Codex window, its page/tab registry (`RegisterPage`, `ShowPage`, `RefreshOpenPage`) and the title bar's Settings gear. |
| Card.lua | The Collector's Card: score, rank and title, best sets, streak and season lines, chat summary. |
| Roster.lua | The alts list. |
| Album.lua | The set cards, filters, sorting and level groups; builds the set list over several frames and keeps it. |
| Here.lua | Sets with pieces in the current zone, and which alts to bring. |
| Wardrobe.lua | Browse sets on the character's model. |
| SetPage.lua | One set's pieces with the character wearing it (tabless page). |
| People.lua | Forever's set cards: which finished sets give one, and the person, line and painting each shows. |
| CardRules.lua | A card's cost, four numbers, armour rule and edition bonus; the abilities of character cards. No game calls. |
| CardMatch.lua | The match rules: the board, flips, abilities, zone rules, sudden death, saving and loading. No game calls (ADR-032). |
| CardOpponent.lua | The computer player: picks a hand, and plays an easy or a hard game (ADR-034). No game calls. |
| CardNpcs.lua | The list of NPCs who play, give a hint or drop their card; asking the target; the Opponents view. Forever only. |
| Cards.lua | The Cards tab: the cards won, the closest sets, and the shared drawing of a card. Forever only. |
| CardTable.lua | The match page; keeps the match through fights and reloads, and counts results. Forever only. |
| CardHand.lua | The page for choosing a hand within 15 points. Forever only. |
| CardHelp.lua | The rules page, written from the rules' own texts. Forever only. |
| CardDrop.lua | Notices a listed enemy's defeat, and shows a new card in its window: the enemy's, or a just finished set's. Forever only. |
| Toast.lua | The set-progress popup, with a line for a new card. Passes that card to CardDrop.lua's window. |
| Luck.lua | Luck for rare and boss drops; the Codex line on item tooltips. |
| Tracker.lua | Notices set pieces obtained, works out the source and rolls the grade. |
| Comms.lua | Channel roster, whisper handshake, message encoding and the send queue. |
| CardView.lua | Viewing another user's card; answering card requests. |
| Records.lua | Realm records, merging and the sync for newcomers. |
| Calendar.lua | Daily Commission, hot zone and streak; each game's frozen zone list. |
| Community.lua | The Community tab: noticeboard and the view switcher. |
| Season.lua | Monthly seasons, standings, Masterwork finds and the Hall of Fame. |
| Settings.lua | The Settings page: every registered setting under its group heading (tabless page). |
| Minimap.lua | The minimap button; registers the "Show minimap button" setting. |
<!-- ARCH:modules:END -->

---

## Data Sources

<!-- ARCH:data-sources:START -->
- **Global Alt Helper** (required dependency), read only in `GahBridge.lua`: the saved alts (level, class, armour,
  hidden flag), GAH's item scan (`itemDB.items`: name, slot, armour type, look, item level, quality, game set,
  ATT source paths) and looted kill counts. GAH saves these at logout; the Codex never scans on its own and never
  writes to GAH's data.
- **AllTheThings** (required dependency), asked only in `AttBridge.lua`: its counting mode (unique looks or every
  item), and whether a look is collected, including Forever's own appearance source numbers. Asked live, so a look
  learned while playing counts at once. The ATT source paths that GAH saves with each item give a piece's sources
  (Here page) and the size of a mob's loot list (luck's expected kills).
- **The game's transmog sets** (`C_TransmogSets`, `C_TransmogCollection`), read for the set list only in
  `TransmogSets.lua` (ADR-021). Each variant is its own set. Its pieces are checked with ATT and tried on by appearance
  source, because Retail variants can share an item number (ADR-023). An item the game hasn't loaded yet has no name or level;
  it is asked again after the build and each time a page opens. Forever's API lists no usable sets yet.
- **The game's levels and expansions**: the max level (60 on Forever, the game's cap on Retail), an item's expansion for
  the filter, and on Retail a zone's scaling range (`C_Map.GetMapLevels`) for the Here page.
- **The card game's own lists** (Forever): the NPCs in `CardNpcs.lua`, known by the number in their ID so that any language
  works (ADR-035), and the people in `People.lua`. The NPC numbers were collected by hand from the game's creature cache and
  other addons' data, and nothing is read from those at run time. An NPC is asked through the player's target, whose ID may be hidden in
  places. An enemy's defeat comes from `PARTY_KILL` or from looting the body (ADR-037).
- **The game's signals**: loot, quest, vendor and craft signals for the piece tracker (no combat log); realm date and time
  (`C_DateAndTime.GetCurrentCalendarTime`) for daily picks and seasons; server time (`GetServerTime`) for message
  dates; on Retail the connected-realm list for the realm key; the public channel roster and addon whispers for the community; `DressUpModel` for try-on.
<!-- ARCH:data-sources:END -->

---

## Saved Data

<!-- ARCH:saved-data:START -->
One account-wide saved variable, `CollectorsCodexDB`, created by `Core.InitDB`; each module adds its own table on
first use. On Retail, the tables marked "per realm" sit in `realms[key]` instead of the top level, one set for each
connected-realm group; `ns.RealmDB()` picks the right place (ADR-026). The key is the group's lowest realm name.
Everything else is per account in both games.

| Table | Owner | Holds |
|---|---|---|
| `created`, `version` | Core | When the Codex first ran; the version that last wrote the data. |
| `window` | Core | Window settings. |
| `sets` | Core, Album | `minPieces` (default 3), `threeReviewed` (the one-time move of a saved 4 to 3, ADR-018) and `gameNamesTold` (the one-time line about the game's set names). |
| `gameinfo` | Core | The last `/codex gameinfo` report, under the game's name. |
| `realms` | Core | Retail only: the per-realm tables below, under each realm key. |
| `community` | Core, Comms | `on`: the community switch. |
| `grades` | Grades | `account` (random 12-hex ID), `freeRollAt`, `freeRollScan` (the scan time the free roll used, ADR-025), `pieces[itemID]` = best roll, best real roll, source, first and best dates. |
| `luck` | Luck | Per-item luck results. |
| `album` | Album | Saved filters (including the expansion) and sort, shared with the Wardrobe. |
| `setPage` | SetPage | Set page settings. |
| `card` | CardView | `hidden` (card hidden from others). |
| `cards` | CardView | Saved copies of other users' cards. Per realm. |
| `records` | Records | The realm records known, per set. Per realm. |
| `streak` | Calendar | Daily streak count, best and last day. Per realm. |
| `board` | Community | Hunt notices and removal marks. Per realm. |
| `season` | Season | This month's own points, pieces, Masterworks, records counted and per-item points. Per realm. |
| `standings` | Season | This month's standings heard (per account). Per realm. |
| `hall` | Season | Past season winners (24 kept) and Masterwork finds (50 kept). Per realm. |
| `minimap` | Minimap | Button position and shown state. |
| `setCards` | Cards, CardTable, CardHand, CardNpcs | Forever's card game: `armor` and `sort` (the tab's filter and order), `quiet` (card messages off), `hand` (the last hand, as card keys), `match` (one unfinished match: its start and moves, ADR-033), `results` (wins and losses per opponent), `found` (opponents found), `hints` (hints heard, by NPC number) and `won` (character cards won). |

Set cards themselves are never saved: they are worked out from the finished sets each time (ADR-029).

The Settings page keeps nothing of its own: each setting's getter and setter read and write its owner's table above
(`sets.minPieces`, `community.on`, `card.hidden`, `setCards.quiet`, `minimap.hidden`).
<!-- ARCH:saved-data:END -->

---

## Piece Pipeline

<!-- ARCH:piece-pipeline:START -->
**Building the set list.** The tracker, the popup and every page need the set list first. The Album builds it as a
coroutine, about 8 ms per frame: GAH's items are grouped, the game's transmog sets are read, and a scan set whose looks
are all in one transmog set is left out (ADR-021, ADR-023). Sets with nothing to collect are dropped. Until it's done the
pages show "Building sets…", and other work waits in `Album.WhenReady` (ADR-024). A changed setting, item scan, ATT mode
or number of transmog sets starts a new build.

```mermaid
flowchart TD
  L["CHAT_MSG_LOOT line<br/>('You receive loot / item', 'You create')"] --> T[Tracker]
  Q[QUEST_LOOT_RECEIVED] --> T
  V["BuyMerchantItem hook<br/>(paired within ~2 s)"] --> T
  M["LOOT_READY source GUID (Luck)"] --> T
  T -->|"set piece? (SetCatalogue)"| F["Flush (after combat)"]
  F --> G["Grades.Obtain: hash roll,<br/>keep the better"]
  F --> LK["Luck.Record (rare/boss drops)"]
  F --> C["Calendar.OnPiece: Commission and streak"]
  F --> S["Season.OnRoll: points and finds"]
  F --> R["Records.Update (shortly after):<br/>new realm records -> whisper, Season.OnRecordsWon"]
  F --> P[Chat line with grade, band and source]
  TR[TRANSMOG_COLLECTION_SOURCE_ADDED] --> TO["Toast: compare set counts with the last snapshot"]
  TO -->|"set of 5+ items finished (Forever)"| CA["New card: chat line and popup line"]
```

- **Source:** drop, quest, craft or vendor, from the game's own loot lines paired with quest and vendor signals
  (ADR-007). The combat log is never used.
- **Grade:** a fixed hash of the account ID, item, source and time (ADR-006); a later copy keeps the better roll.
  Vendor rolls are capped. The one-time free roll grades everything already collected, once GAH has finished its
  first item scan (ADR-025), and counts for the card and set grades but not records or seasons.
- **Work after combat:** pieces queue while in combat and are handled when it ends. Each follow-on step runs in
  `pcall`, so an error in one never stops the grade being saved.
<!-- ARCH:piece-pipeline:END -->

---

## Community

<!-- ARCH:community:START -->
- **Finding users (ADR-012):** after login the Codex joins a public channel (`CollectorsCodex`, falling back to
  `CollectorsCodex2` and `3`) only to read its member list. It whispers each member a hello under the hidden prefix
  `CCodex`; a member counts as a Codex user once their Codex answers. Addon messages on custom channels are refused on
  Forever, so everything else is whispered.
- **One queue:** every message goes through one queue: one send per 1.5 s (well under the server's ~10 per 10 s), at
  most 50 waiting, duplicates merged, long messages split into parts. Nothing is sent in combat, in instances or
  during chat lockdown. The community can be switched off (`/codex community`).
- **Encoding:** a kind letter and `:`-separated, percent-escaped fields.
- **Sync for newcomers:** a new user asks two users for a sync (`W`). The answer is their records, and hooks then add
  live notices and season standings and finds.
- **On Retail:** every name is shown, sent and saved as "Name-Realm", made in one place (`Comms.Qualify`, ADR-027), so
  namesakes in a connected-realm group stay apart. What is heard is kept per realm group (ADR-026).

| Kind | Meaning | Module |
|---|---|---|
| `H` | Hello (version) | Comms |
| `A` | Answer to a hello: confirms a Codex user | Comms |
| `Q` | Ask for a card (or one set's pieces) | CardView |
| `C` | A card | CardView |
| `S` | One set's pieces, sent on click | CardView |
| `X` | Refusal: the card is hidden | CardView |
| `R` | Realm records | Records |
| `W` | Sync request | Records |
| `N` | A hunt notice | Community |
| `D` | Remove the sender's notice | Community |
| `P` | A season standing | Season |
| `F` | A Masterwork find | Season |

- **Merging:** records merge by higher grade, then earlier date (ADR-014). Notices are one per poster, newest wins
  (ADR-016). Standings are one per account per month, newest wins (ADR-017).
- **No messages needed:** the Daily Commission and hot zone are hashed from the realm date over a frozen zone list,
  so every client agrees without sending anything (ADR-015). Forever's list has 33 zones. Retail's has 92 from all
  expansions, and its hash also takes the realm key, so each connected-realm group has its own picks (ADR-028).
<!-- ARCH:community:END -->

---

## Pages

<!-- ARCH:pages:START -->
The window opens on the Card. Pages register with `ns.RegisterPage` and get tabs in load order; only the open page's
frame is shown, so a page's timers run only while it's open. The tabs are the same in both games, except Cards, which is on Forever only.

| Tab | Page | Notes |
|---|---|---|
| Card | Card.lua | The account's Collector's Card. |
| Roster | Roster.lua | The alts. |
| Album | Album.lua | Set cards by level group, up to the game's max level; expansion chips on Retail; click opens the set page. |
| Here | Here.lua | Follows the current zone; on Retail also the character's level. |
| Wardrobe | Wardrobe.lua | Shares the Album's filters, with one button for the expansion (ADR-010). |
| Cards | Cards.lua | Forever only. The set and character cards, with a switch to the Opponents view (CardNpcs.lua). |
| Community | Community.lua | Views: Noticeboard, Season, Hall of Fame (`Community.AddView`). |

Tabless pages (`noTab`): the **set page** (SetPage.lua, from the Album, Wardrobe, Here or the popup; ADR-005) and
**another player's card** (CardView.lua, from the right-click "View card" menu or `/codex card`) and **Settings**
(Settings.lua, from the gear in the title bar; ADR-020). Settings goes back to the page it was opened from.

The card game has three more, on Forever: **choosing a hand** (CardHand.lua), **the match** (CardTable.lua) and **the rules**
(CardHelp.lua). A fight closes the window when the match is open; the match is kept and can be continued from the Cards tab.

| Group | Setting | Owner | Also changed by |
|---|---|---|---|
| Sets | Smallest named set (2–10) | Core | `/codex setsize N` |
| Community | Community (on/off) | Comms | `/codex community` |
| Community | Hide my card from other players | CardView | `/codex hidecard` |
| Cards | Card messages (on/off, Forever) | Cards | — |
| Interface | Show minimap button | Minimap | `/codex minimap` |

Outside the window: the set-progress popup (Toast.lua), the window for a card won from an enemy or given by a finished set (CardDrop.lua), the item tooltip line (Luck.lua), the minimap button and the
AddOns menu entry.

The expansion filter shows on Retail, and on Forever only when sets come from more than one known expansion.
<!-- ARCH:pages:END -->

---

## Testing

<!-- ARCH:testing:START -->
- `node tests/run-all.js` runs every `tests/lua/test-*.lua` under fengari, several at once, each against its own addon file with
  fake game functions. Fengari is Lua 5.3 with 32-bit integers, so hash arithmetic that can pass 2^31 starts from a
  float to match the game's Lua 5.1 doubles.
- Every test starts from `tests/lua/harness.lua` (`dofile(TEST_DIR .. "harness.lua")`; `run.js` sets `TEST_DIR`). It
  holds `check` and the summary line, `Namespace`, stand-in frames (`Frame`, `Fake`, and `CardFrame`, which also
  keeps pictures and colours), a set maker for the card tests (`CardSet`), a value the game hides (`Hidden`), the chat
  and timer stubs Comms needs, and two sample item sets.
  - **A test's namespace must come from `Test.Namespace { ... }`**, which loads Core.lua and then copies the test's
    stand-ins over it. Pages read Core's helpers when they load, so a namespace built by hand fails.
- Each setting's owner test checks it is registered and that its setter works; `test-core` checks each slash
  command ends in the same setter, and `test-settings` checks the page's rows, limits and back button.
- **Both games:** the tests run as Forever unless they fake Retail. `test-retail` covers Retail's own behaviour,
  `test-realmdata` the data kept per realm, `test-transmogsets` the transmog-set reader, and `test-setbuild` that a
  build spread over frames gives the same sets as one in a single frame.
- **Two players:** `test-twoplayers` loads whole copies of the Codex as players on two connected realms, plus a newcomer,
  and passes their messages between them. Only the game is simulated. `run.js` gives it the addon's files as `TOC_FILES`.
- The same run loads every file the `.toc` lists and fails on any accidental global. It also fails if the version in
  Core.lua and the `.toc` differ.
- `--real` adds `tests/real-sets.js`: SetCatalogue.lua on this computer's saved Global Alt Helper data, compared set
  by set with GAH's own `web/sets.js` at sizes 3 and 4 in both counting modes (before transmog sets are merged in), plus the Album level groups, Here
  lookups and card numbers. One `runLua` runner loads the saved file and a namespace with Core.lua for each part.
- **The card game:** each of its files has a test, and `test-cardgame` loads the whole addon to check the messages and that Retail
  shows no trace of it. The run also checks that every painting the code names exists and that none is spare.
- **Difficulty** is measured by hand, not in the test run: `node tests/win-rates.js [matches] [name ...]` plays simulated
  players against the opponents with the addon's own rules. Run it after changing card numbers, match rules or an opponent.
- Pages and the piece tracker are checked in game (HITL). Two-player messaging has no in-game check yet.
<!-- ARCH:testing:END -->

---

## Known Limitations

<!-- ARCH:limitations:START -->
- **Two-player paths unverified in game:** the second-player side of #10–#15 (hello and answer between two players,
  viewing a card, records sync, notices, standings and finds) has only been tested with simulated players (`test-twoplayers`), on Forever and Retail. So has another player
  being told a card is hidden after the box is ticked on the Settings page (#37).
- **Not yet seen in game on Retail:** a newly obtained piece being graded with the real progress popup, Here's level range
  in an old zone and after a level-up, and how long the set build takes on a full scan (#44–#46). The check of owned
  pieces with ATT still runs in one frame, so it could cause a hitch.
- **A full Retail scan needs Global Alt Helper 0.6.0 or newer.** With an older version the scan can make GAH's saved
  file too big to load, which loses its data.
- **Card game opponents not yet seen in game** (#65, #68, #69): none of the 20 for levels 51-60, so their places, hints and refusals are
  unchecked, and High Overlord Saurfang's spot in Orgrimmar is unknown (his card says "In the city"). Also unseen: Zalazane's drop,
  and the first defeats of Whitemane, Mukla, Hexx and Ukorz. Their numbers come from data, not from meeting them.
- **The card game's difficulty is simulated.** The win rates come from simulated players, not real ones.
- **The card game is for Forever only,** and only against NPCs. Nothing about it is sent to other players.
- **The Daily Commission needs an English client:** zones are matched by their English names.
- **Retail's zone list leaves some zones out** (ADR-028): starting zones, cities, PvP zones, zones that may need a
  questline, and zones whose name is shared or uncertain.
- **A changed realm group can start fresh community data:** if Blizzard's connections change a group's lowest realm name,
  its key changes, and data under the old key is no longer shown.
- **Relayed data isn't signed:** a relayed notice, record, standing or find could be forged. Grades prove only
  consistency (the same inputs give the same grade), not that a drop happened. A removal applies only to the
  sender's own notice.
- **Each client keeps its own view:** past season winners come from the standings each client heard and aren't
  sent to newcomers, so two clients can list different winners.
- **Only online players, same realm (or connected realms on Retail) and faction:** a WoW limit.
- **Luck's expected number** is one item from the mob's loot list per kill (ADR-011), an estimate.
- **Season points count going forward:** loot from before an update isn't scored; a record's month is read from the
  computer's own clock.
- **The shared-helper refactor (#21–#34) is checked only by tests:** the tests and the real-data pass pass, but it
  hasn't been loaded in game with `/reload` and looked over page by page.
- **New files need a full client restart;** changes to existing files load on `/reload`.
<!-- ARCH:limitations:END -->

---

## Feature Inventory

<!-- ARCH:feature-inventory:START -->
| Feature | Files | ADRs |
|---|---|---|
| Set list (transmog sets, named sets of 3+, game sets) | SetCatalogue.lua, TransmogSets.lua, GahBridge.lua | ADR-001, ADR-018, ADR-021, ADR-023 |
| Set build over several frames | Album.lua, SetCatalogue.lua, TransmogSets.lua | ADR-024 |
| Forever and Retail support, `/codex gameinfo` | Core.lua (`ns.Game`) | ADR-022 |
| Community data per realm, realm-qualified names (Retail) | Core.lua, Comms.lua | ADR-026, ADR-027 |
| Collected check and counting mode | AttBridge.lua | ADR-002 |
| Album | Album.lua, Zones.lua | ADR-003 |
| Expansion filter | Album.lua, Wardrobe.lua, Core.lua | ADR-010 |
| Set-progress popup | Toast.lua | ADR-004 |
| Set page with try-on | SetPage.lua | ADR-005 |
| Grades, free roll, editions | Grades.lua, Album.lua | ADR-006, ADR-025 |
| Grading new pieces | Tracker.lua | ADR-007 |
| Collector's Card | Card.lua | ADR-008 |
| Here page | Here.lua, Zones.lua | ADR-009 |
| Wardrobe | Wardrobe.lua | ADR-010 |
| Luck score and tooltip line | Luck.lua | ADR-011 |
| Finding Codex users | Comms.lua | ADR-012 |
| Viewing another player's card | CardView.lua | ADR-013 |
| Realm records and sync | Records.lua | ADR-014 |
| Daily Commission, hot zone, streak | Calendar.lua | ADR-015, ADR-028 |
| Hunt noticeboard | Community.lua | ADR-016 |
| Monthly seasons and Hall of Fame | Season.lua, Community.lua | ADR-017 |
| Roster | Roster.lua | — |
| Minimap button | Minimap.lua | — |
| Settings page and gear | Settings.lua, Window.lua, Core.lua (settings list); Comms.lua, CardView.lua, Minimap.lua register theirs | ADR-020 |
| Set cards and their people (Forever) | Cards.lua, People.lua, CardRules.lua | ADR-029, ADR-030, ADR-031, ADR-039 |
| New card messages and closest sets (Forever) | Toast.lua, CardDrop.lua, Cards.lua | ADR-029 |
| Card Grid matches, hands and the rules page (Forever) | CardMatch.lua, CardTable.lua, CardHand.lua, CardHelp.lua | ADR-032, ADR-033 |
| Computer opponents (Forever) | CardOpponent.lua | ADR-034 |
| Finding opponents, hints and famous opponents (Forever) | CardNpcs.lua | ADR-035, ADR-038 |
| Character cards and enemy drops (Forever) | CardNpcs.lua, CardDrop.lua, CardRules.lua | ADR-036, ADR-037 |
| Addon icon | art/icon.svg, tools/build-art.ps1 | — |
<!-- ARCH:feature-inventory:END -->

---

## ADR Index

<!-- ARCH:adr-index:START -->
| ADR | Decision |
|---|---|
| [ADR-001](adr/ADR-001-set-list-copies-gah-sets-grouping.md) | The set list is a Lua copy of GAH's Sets page grouping. |
| [ADR-002](adr/ADR-002-owned-pieces-checked-live-in-att.md) | Owned pieces are checked live in ATT, and counting follows ATT's mode. |
| [ADR-003](adr/ADR-003-album-groups-sets-by-level.md) | The Album groups sets by level, one group per set. |
| [ADR-004](adr/ADR-004-set-progress-from-count-snapshots.md) | Set progress is found by comparing count snapshots. |
| [ADR-005](adr/ADR-005-set-page-is-a-tabless-page.md) | The set page is a page without a tab, reached by clicking a set. |
| [ADR-006](adr/ADR-006-grades-are-a-fixed-hash-of-four-inputs.md) | Grades are a fixed hash of four inputs. |
| [ADR-007](adr/ADR-007-piece-source-from-loot-lines-and-paired-signals.md) | A piece's source comes from loot lines and paired signals. |
| [ADR-008](adr/ADR-008-collection-score-and-rank-ladder.md) | Collection score from finished sets, editions and pieces, on a 12-title ladder. |
| [ADR-009](adr/ADR-009-here-page-matches-source-paths-and-world-drop-levels.md) | The Here page matches a zone by source-path names, then by world-drop level. |
| [ADR-010](adr/ADR-010-wardrobe-shares-album-filters-and-set-page-model.md) | The Wardrobe shares the Album's saved filters and the set page's model. |
| [ADR-011](adr/ADR-011-luck-expects-one-loot-list-item-per-kill.md) | Luck expects one item from the mob's loot list per kill. |
| [ADR-012](adr/ADR-012-community-channel-roster-whisper-handshake-one-queue.md) | Users are found through a channel roster and a whisper handshake, sending through one queue. |
| [ADR-013](adr/ADR-013-cards-are-asked-for-by-whisper-sets-on-click-saved-copies.md) | Cards are asked for by whisper, set pieces only on click, and viewed cards are saved. |
| [ADR-014](adr/ADR-014-realm-records-from-real-grades-merged-by-grade-then-date.md) | Realm records come from real grades on finished sets, merged by grade, then date. |
| [ADR-015](adr/ADR-015-daily-picks-hashed-from-realm-date-over-a-frozen-zone-list.md) | The Daily Commission and hot zone are hashed from the realm date over a frozen zone list. |
| [ADR-016](adr/ADR-016-hunt-notices-one-per-poster-whispered-to-users-and-synced.md) | Hunt notices are one per poster, whispered to every user, and brought to newcomers with the sync. |
| [ADR-017](adr/ADR-017-monthly-seasons-from-grade-points-counted-going-forward.md) | Monthly seasons score grade points counted going forward; each client keeps its own Hall of Fame. |
| [ADR-018](adr/ADR-018-named-3-piece-sets-included-default-minimum-3.md) | Named 3-piece sets are included: the default minimum is 3, and saved data is moved once. |
| [ADR-019](adr/ADR-019-shared-helpers-in-core-and-tests-load-core.md) | Shared helpers live in Core.lua, and every test namespace loads Core. |
| [ADR-020](adr/ADR-020-settings-registered-by-their-owners-one-setter.md) | Settings are registered by their owners in Core, with one setter shared by the page and chat. |
| [ADR-021](adr/ADR-021-sets-from-transmog-sets-and-gah-scan.md) | Sets come from Blizzard's transmog sets and GAH's item scan; a transmog set replaces a scan set it covers. |
| [ADR-022](adr/ADR-022-game-info-in-core-community-files-stop-on-retail.md) | Game info lives in Core. Its other half, the community files stopping at load on Retail, no longer applies (ADR-027, ADR-028). |
| [ADR-023](adr/ADR-023-covers-compares-looks-and-transmog-pieces-go-by-source.md) | "Covers" compares looks only, and transmog-set pieces are checked by source. |
| [ADR-024](adr/ADR-024-set-build-pauses-by-time-and-callers-wait.md) | The set build pauses by time spent, and work that needs the sets waits for it. |
| [ADR-025](adr/ADR-025-free-roll-waits-for-a-finished-scan.md) | The free roll waits for a finished item scan and records which one it used. |
| [ADR-026](adr/ADR-026-community-data-per-realm-under-the-lowest-connected-realm-name.md) | On Retail the community's data is kept per realm, under the group's lowest realm name. |
| [ADR-027](adr/ADR-027-retail-names-carry-their-realm-everywhere.md) | On Retail every community name is "Name-Realm", made in one place. |
| [ADR-028](adr/ADR-028-retail-daily-picks-from-a-frozen-named-zone-list-by-realm-key.md) | Retail's daily picks come from a frozen list of 92 zones, hashed with the realm key. |
| [ADR-029](adr/ADR-029-set-cards-are-worked-out-and-never-saved.md) | Set cards are worked out from finished sets of five or more items, and never saved. |
| [ADR-030](adr/ADR-030-cards-are-layers-of-stored-pictures-with-game-text.md) | A card is stored pictures in layers, with the text drawn by the game. |
| [ADR-031](adr/ADR-031-a-cards-numbers-add-up-to-a-fixed-total-for-its-cost.md) | A card's four numbers add up to a fixed total for its cost. |
| [ADR-032](adr/ADR-032-the-match-rules-are-one-module-without-game-calls.md) | The match rules are one module without game calls. |
| [ADR-033](adr/ADR-033-a-saved-match-is-its-start-and-its-moves.md) | A saved match is its start and its moves. |
| [ADR-034](adr/ADR-034-a-hard-opponent-searches-replies-and-stops-when-the-match-is-closed.md) | A hard opponent searches replies over frames, and stops when the match is closed. |
| [ADR-035](adr/ADR-035-npcs-are-one-list-known-by-number-and-asked-by-targeting.md) | The card game's NPCs are one list, known by number and asked by targeting. |
| [ADR-036](adr/ADR-036-a-character-card-has-a-key-but-no-set-and-only-its-owner-is-saved.md) | A character card has a key but no set, and only whose card was won is saved. |
| [ADR-037](adr/ADR-037-a-defeat-is-noticed-by-the-kill-message-or-by-looting-the-body.md) | A defeat is noticed by the kill message, or by looting the body. |
| [ADR-038](adr/ADR-038-a-famous-opponent-waits-for-a-win-in-the-group-and-cities-borrow-a-board.md) | A famous opponent waits for a win in the level group, and cities borrow a board. |
| [ADR-039](adr/ADR-039-most-sets-share-a-painted-person-chosen-by-a-hash-of-the-set.md) | Most sets share a painted person, chosen by a hash of the set. |
<!-- ARCH:adr-index:END -->
