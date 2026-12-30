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
  Album --> SetCatalogue & AttBridge & GahBridge & Grades & Zones & Records
  Card --> Album & GahBridge & Grades & Records & Calendar & Season
  Roster --> GahBridge
  Here --> Album & SetCatalogue & GahBridge & Zones & Records & Calendar
  Wardrobe --> Album & SetPage & GahBridge & Grades
  SetPage --> Album & SetCatalogue & Grades & Luck & Records
  Toast --> Album
  Luck --> GahBridge & Grades
  Tracker --> Album & Grades & Luck & Calendar & Season & Records
  CardView --> Comms & Card & Album & SetCatalogue & GahBridge & Grades
  Records --> Comms & Album & SetCatalogue & Grades & Season
  Community --> Comms & Records
  Season --> Comms & Records & Calendar & Grades & Community
  Minimap --> Comms
```

Every page also uses Window.lua's page registry, and every file but the bridges, SetCatalogue.lua and Zones.lua
uses Core.lua's saved data, printing and shared helpers (ADR-019); Core's `/codex` command calls into most modules.
Besides Core, Calendar.lua, SetCatalogue.lua and Zones.lua use no other module, and Settings.lua uses only Core and
Window. SetCatalogue.lua stays free of Core so
the real-data pass can load it alone, beside GAH's `web/sets.js`.

Shared helpers, and where they live:

- **Core.lua:** `ns.C` (the dot, dash and gold colour), `Trim`, `PathParts` (" > " source paths), `SafeText` (text
  from other players), `Safe` (pcall that prints "<label> error"), `InCombat`, `ServerNow`, `Count`, `ClassName`,
  `Every` (a timer that runs while a frame shows), `UI.Border`/`UI.Paint`, `Need` (the "restart the game" check for a
  module that didn't load) and the settings list (ADR-020): `RegisterSetting`, `Setting`, `Settings` and
  `ChangeSetting`. Core, Comms, CardView and Minimap each register their own settings, and the Settings page and the
  slash commands both change them through `ChangeSetting`.
- **Comms.lua:** `SendAll`, one message to every other Codex user.
- **SetPage.lua:** `FillHeader` and `FillPieceIcon`, shared with the Wardrobe.

| File | Role |
|---|---|
| Core.lua | Saved-data setup (`InitDB`), printing, the shared helpers, the `/codex` command, AddOns-menu hooks. |
| GahBridge.lua | The only reader of Global Alt Helper's saved data (alts, item scan, kills). |
| AttBridge.lua | The only caller of AllTheThings: counting mode and "is this look collected?". |
| SetCatalogue.lua | Builds the set list from GAH's items; a Lua copy of GAH's `web/sets.js` grouping. |
| Grades.lua | Grade rolls (hash), bands, Masterwork, free roll, set grade and edition; the account's saved grades. |
| Zones.lua | Zone level ranges. |
| Window.lua | The Codex window, its page/tab registry (`RegisterPage`, `ShowPage`, `RefreshOpenPage`) and the title bar's Settings gear. |
| Card.lua | The Collector's Card: score, rank and title, best sets, streak and season lines, chat summary. |
| Roster.lua | The alts list. |
| Album.lua | The set cards, filters, sorting and level groups; the set list cache. |
| Here.lua | Sets with pieces in the current zone, and which alts to bring. |
| Wardrobe.lua | Browse sets on the character's model. |
| SetPage.lua | One set's pieces with the character wearing it (tabless page). |
| Toast.lua | The set-progress popup. |
| Luck.lua | Luck for rare and boss drops; the Codex line on item tooltips. |
| Tracker.lua | Notices set pieces obtained, works out the source and rolls the grade. |
| Comms.lua | Channel roster, whisper handshake, message encoding and the send queue. |
| CardView.lua | Viewing another user's card; answering card requests. |
| Records.lua | Realm records, merging and the sync for newcomers. |
| Calendar.lua | Daily Commission, hot zone and streak. |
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
- **The game**: loot, quest, vendor and craft signals for the piece tracker (no combat log); realm date and time
  (`C_DateAndTime.GetCurrentCalendarTime`) for daily picks and seasons; server time (`GetServerTime`) for message
  dates; the public channel roster and addon whispers for the community; `DressUpModel` for try-on.
<!-- ARCH:data-sources:END -->

---

## Saved Data

<!-- ARCH:saved-data:START -->
One account-wide saved variable, `CollectorsCodexDB`, created by `Core.InitDB`; each module adds its own table on
first use.

| Table | Owner | Holds |
|---|---|---|
| `created`, `version` | Core | When the Codex first ran; the version that last wrote the data. |
| `window` | Core | Window settings. |
| `sets` | Core | `minPieces` (default 3) and `threeReviewed` (the one-time move of a saved 4 to 3, ADR-018). |
| `community` | Core, Comms | `on`: the community switch. |
| `grades` | Grades | `account` (random 12-hex ID), `freeRollAt`, `pieces[itemID]` = best roll, best real roll, source, first and best dates. |
| `luck` | Luck | Per-item luck results. |
| `album` | Album | Saved filters and sort (shared with the Wardrobe). |
| `setPage` | SetPage | Set page settings. |
| `card` | CardView | `hidden` (card hidden from others). |
| `cards` | CardView | Saved copies of other users' cards. |
| `records` | Records | The realm records known, per set. |
| `streak` | Calendar | Daily streak count, best and last day. |
| `board` | Community | Hunt notices and removal marks. |
| `season` | Season | This month's own points, pieces, Masterworks, records counted and per-item points. |
| `standings` | Season | This month's standings heard (per account). |
| `hall` | Season | Past season winners (24 kept) and Masterwork finds (50 kept). |
| `minimap` | Minimap | Button position and shown state. |

The Settings page keeps nothing of its own: each setting's getter and setter read and write its owner's table above
(`sets.minPieces`, `community.on`, `card.hidden`, `minimap.hidden`).
<!-- ARCH:saved-data:END -->

---

## Piece Pipeline

<!-- ARCH:piece-pipeline:START -->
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
```

- **Source:** drop, quest, craft or vendor, from the game's own loot lines paired with quest and vendor signals
  (ADR-007). The combat log is never used.
- **Grade:** a fixed hash of the account ID, item, source and time (ADR-006); a later copy keeps the better roll.
  Vendor rolls are capped. The one-time free roll grades everything already collected, once GAH has finished its
  first item scan, and counts for the card and set grades but not records or seasons.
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
  so every client agrees without sending anything (ADR-015).
<!-- ARCH:community:END -->

---

## Pages

<!-- ARCH:pages:START -->
The window opens on the Card. Pages register with `ns.RegisterPage` and get tabs in load order; only the open page's
frame is shown, so a page's timers run only while it's open.

| Tab | Page | Notes |
|---|---|---|
| Card | Card.lua | The account's Collector's Card. |
| Roster | Roster.lua | The alts. |
| Album | Album.lua | Set cards by level group; click opens the set page. |
| Here | Here.lua | Follows the current zone. |
| Wardrobe | Wardrobe.lua | Shares the Album's filters (ADR-010). |
| Community | Community.lua | Views: Noticeboard, Season, Hall of Fame (`Community.AddView`). |

Tabless pages (`noTab`): the **set page** (SetPage.lua, from the Album, Wardrobe, Here or the popup; ADR-005) and
**another player's card** (CardView.lua, from the right-click "View card" menu or `/codex card`) and **Settings**
(Settings.lua, from the gear in the title bar; ADR-020). Settings goes back to the page it was opened from.

| Group | Setting | Owner | Also changed by |
|---|---|---|---|
| Sets | Smallest named set (2–10) | Core | `/codex setsize N` |
| Community | Community (on/off) | Comms | `/codex community` |
| Community | Hide my card from other players | CardView | `/codex hidecard` |
| Interface | Show minimap button | Minimap | `/codex minimap` |

Outside the window: the set-progress popup (Toast.lua), the item tooltip line (Luck.lua), the minimap button and the
AddOns menu entry.
<!-- ARCH:pages:END -->

---

## Testing

<!-- ARCH:testing:START -->
- `node tests/run-all.js` runs every `tests/lua/test-*.lua` under fengari, each against its own addon file with
  fake game functions. Fengari is Lua 5.3 with 32-bit integers, so hash arithmetic that can pass 2^31 starts from a
  float to match the game's Lua 5.1 doubles.
- Every test starts from `tests/lua/harness.lua` (`dofile(TEST_DIR .. "harness.lua")`; `run.js` sets `TEST_DIR`). It
  holds `check` and the summary line, `Namespace`, stand-in frames (`Frame`, `Fake`), the chat and timer stubs Comms
  needs, and two sample item sets.
  - **A test's namespace must come from `Test.Namespace { ... }`**, which loads Core.lua and then copies the test's
    stand-ins over it. Pages read Core's helpers when they load, so a namespace built by hand fails.
- Each setting's owner test checks it is registered and that its setter works; `test-core` checks each slash
  command ends in the same setter, and `test-settings` checks the page's rows, limits and back button.
- The same run loads every file the `.toc` lists and fails on any accidental global.
- `--real` adds `tests/real-sets.js`: SetCatalogue.lua on this computer's saved Global Alt Helper data, compared set
  by set with GAH's own `web/sets.js` at sizes 3 and 4 in both counting modes, plus the Album level groups, Here
  lookups and card numbers. One `runLua` runner loads the saved file and a namespace with Core.lua for each part.
- Pages, the piece tracker and two-player messaging are checked in game (HITL).
<!-- ARCH:testing:END -->

---

## Known Limitations

<!-- ARCH:limitations:START -->
- **Two-player paths unverified in game:** the second-player side of #10–#15 (hello and answer between two players,
  viewing a card, records sync, notices, standings and finds) has only been tested with fakes. So has another player
  being told a card is hidden after the box is ticked on the Settings page (#37).
- **Relayed data isn't signed:** a relayed notice, record, standing or find could be forged. Grades prove only
  consistency (the same inputs give the same grade), not that a drop happened. A removal applies only to the
  sender's own notice.
- **Each client keeps its own view:** past season winners come from the standings each client heard and aren't
  sent to newcomers, so two clients can list different winners.
- **Only online players, same realm and faction:** a WoW limit.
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
| Set list (named sets of 3+, game sets) | SetCatalogue.lua, GahBridge.lua | ADR-001, ADR-018 |
| Collected check and counting mode | AttBridge.lua | ADR-002 |
| Album | Album.lua, Zones.lua | ADR-003 |
| Set-progress popup | Toast.lua | ADR-004 |
| Set page with try-on | SetPage.lua | ADR-005 |
| Grades, free roll, editions | Grades.lua | ADR-006 |
| Grading new pieces | Tracker.lua | ADR-007 |
| Collector's Card | Card.lua | ADR-008 |
| Here page | Here.lua, Zones.lua | ADR-009 |
| Wardrobe | Wardrobe.lua | ADR-010 |
| Luck score and tooltip line | Luck.lua | ADR-011 |
| Finding Codex users | Comms.lua | ADR-012 |
| Viewing another player's card | CardView.lua | ADR-013 |
| Realm records and sync | Records.lua | ADR-014 |
| Daily Commission, hot zone, streak | Calendar.lua | ADR-015 |
| Hunt noticeboard | Community.lua | ADR-016 |
| Monthly seasons and Hall of Fame | Season.lua, Community.lua | ADR-017 |
| Roster | Roster.lua | — |
| Minimap button | Minimap.lua | — |
| Settings page and gear | Settings.lua, Window.lua, Core.lua (settings list); Comms.lua, CardView.lua, Minimap.lua register theirs | ADR-020 |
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
<!-- ARCH:adr-index:END -->
