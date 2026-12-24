# PRD-001: Collector's Codex

**Status:** Complete
**Completed:** 2026-12-24
**Docs Updated:** 2026-12-24
**Date:** 2026-12-06
**Author:** Synthesized from design session with the project owner

---

## Problem Statement

Collecting appearances on WoW: Forever is a long, mostly solitary grind. AllTheThings (ATT) says what is missing,
and Global Alt Helper (GAH) says which alt holds what and where to go. Neither makes collecting *fun* to look at
or *social*. A finished set looks the same as any other ticked box, there is nothing to show other players, and
there is no reason to talk to the people farming the same zone.

Addons like The Fishing Log show the other way: invented, game-like flavour (a fish's weight) on top of a real
activity, cards to fill an album, and a realm-wide community found through a public channel rather than a guild.
The player wants the same for collecting: sets and alts.

## Solution

A new in-game addon, **Collector's Codex**, which needs ATT and GAH and reads GAH's saved data. It adds:

- **The Collector's Card** (the centrepiece; the window opens on it): one card per account. It shows a rank and
  title, the alts, the best sets with their grades, the realm records held, the season standing and the daily
  streak. It can be linked in chat as plain text, and other Codex users can view it.
- **Grades on set pieces:** every set piece collected gets a condition from 0 to 100 (from "Battered" to
  "Pristine"), with a small chance of a **Masterwork** roll, like the Fishing Log's fish weights. A set's grade is
  the average of its pieces' grades; an unfinished set shows a "so far" grade.
- **Set cards in an album:** one card per set, with an edition (Bronze, Silver, Gold, Masterwork) by grade band.
- **Zone pages:** for the current zone, the sets that have a piece there, where each piece comes from, who on the
  realm holds the best grade, and which of the player's alts should come for it.
- **Roster, Wardrobe and Album pages:** the alts (from GAH), the sets with try-on, and the card collection.
- **A realm-wide community:** Codex users on the same realm and faction find each other through a public channel
  and exchange cards, records and hunt notices by whisper. Shared daily and two-hourly goals give everyone the same
  thing to chase on the same day.

The first version includes all of it. The plan is to start big and cut back later.

## User Stories

### The Collector's Card
1. As a collector, I want the Codex window to open on my Collector's Card, so that my progress is the first thing I see.
2. As a collector, I want one card for my whole account, so that every alt's work adds to the same card.
3. As a collector, I want a rank and title on my card that grow with my collection, so that progress feels like levelling up.
4. As a collector, I want my best sets and their grades on my card, so that I can show off my finest work.
5. As a collector, I want the realm records I hold listed on my card, so that others can see what I lead in.
6. As a collector, I want my season standing on my card, so that I know how I'm doing this month.
7. As a collector, I want my daily streak on my card, so that I'm encouraged to come back each day.
8. As a collector, I want my alts listed on my card, so that the card reflects the whole account.
9. As a collector, I want to link my card in chat as plain text, so that I can share it without special links.
10. As a collector, I want to right-click a player and choose "View card", so that I can see another Codex user's card.
11. As a collector, I want to see when another player's card was last updated, so that I know how current it is.

### Grades
12. As a collector, I want each set piece I collect to get a condition grade from 0 to 100, so that every drop has a little surprise.
13. As a collector, I want the grade shown with a name (Battered to Pristine), so that it reads like an item description, not a number.
14. As a collector, I want a rare Masterwork roll, so that some pieces are special to brag about.
15. As a collector, I want a new copy of a piece to roll again and keep the better grade, so that farming a piece again can still pay off.
16. As a collector, I want grades from drops, quest rewards, crafting and vendor buys, so that every way of getting a piece counts.
17. As a collector, I want vendor buys capped lower than earned pieces, so that buying a set doesn't beat farming it.
18. As a collector, I want a one-time free roll for everything I had already collected when I installed the Codex, so that my past work isn't wasted.
19. As a collector, I want free-roll grades to count for my own card and set grades but not for realm records, so that records are earned after install.
20. As a collector, I want grades that others can check from the same inputs, so that the community can trust them.
21. As a collector, I want to see how a piece was obtained (drop, quest, craft, vendor, free roll), so that the grade has a story.
22. As a collector, I want a luck score for rare and boss drops (kills against the expected number), so that a lucky or cursed drop is remembered.

### Sets and the album
23. As a collector, I want sets made of at least 4 commonly named pieces, plus the game's own sets, so that the album holds real sets, not pairs.
24. As a collector, I want the minimum named-set size to be a setting, so that 3-piece sets can be tried out later.
25. As a collector, I want a set card for every set, like the Fishing Log's species cards, so that I have an album to fill.
26. As a collector, I want a set's grade to be the average of its pieces' best grades, so that every piece matters.
27. As a collector, I want an unfinished set to show a "so far" grade with how many pieces I have, so that I can see where it's heading.
28. As a collector, I want editions (Bronze, Silver, Gold, Masterwork) by grade band, so that improving a set has visible steps.
29. As a collector, I want to see each set's realm record (holder, grade, date), so that I know what to beat.
30. As a collector, I want to sort and filter the album (zone, armour type, edition, finished, missing), so that I can find what to chase.

### Zone pages ("Here")
31. As a collector, I want the Here page to follow my current zone, so that it's always relevant.
32. As a collector, I want to see every set that has a piece in this zone, so that I know what's worth doing here.
33. As a collector, I want each piece's source (mob, quest, vendor, recipe), so that I know how to get it.
34. As a collector, I want to see who on the realm holds the best grade for these sets, so that I know who I'm competing with.
35. As a collector, I want to see which of my alts should come here (by armour type and what they still miss), so that I bring the right character.
36. As a collector, I want the hot zone shown when I'm in it, so that I notice the bonus.

### Roster and Wardrobe
37. As a collector, I want a Roster page of my alts from GAH's data, so that I can see each one's collecting progress.
38. As a collector, I want the Roster to show which sets each alt can wear and still miss, so that I can plan.
39. As a collector, I want a Wardrobe page of sets with a try-on, so that I can see a set before chasing it.

### Community
40. As a collector, I want to find other Codex users on my realm without joining a guild, so that the community is realm-wide.
41. As a collector, I want other users' cards and records to reach me automatically, so that I don't have to ask.
42. As a newcomer, I want to ask for a sync when I first join, so that I get the realm's records straight away.
43. As a collector, I want record changes announced in a quiet way, so that I notice when someone beats my record.
44. As a collector, I want a Daily Commission (one set or zone to work on today), the same for everyone, so that we chase the same thing.
45. As a collector, I want a two-hour hot zone, the same for everyone, so that players gather in one place.
46. As a collector, I want a hunt-event noticeboard (e.g. "farming Hogger for gloves, join me"), so that I can find company.
47. As a collector, I want a Hall of Fame (record holders, Masterwork finds, season winners), so that big moments are remembered.
48. As a collector, I want monthly seasons with standings, so that new players have a fresh chance.
49. As a collector, I want the addon to stay quiet in combat and in instances, so that it never gets in the way.
50. As a collector, I want messages sent slowly in the background, so that the server's limit is never hit and chat is never disrupted.

### Settings and safety
51. As a collector, I want to turn the community features off, so that I can use the Codex alone.
52. As a collector, I want to hide my card from others, so that I control what I share.
53. As a collector, I want my grades kept in saved data per account, so that they survive reinstalling characters.

## Implementation Decisions

### Relationship to ATT and GAH
- Requires ATT and GAH (both listed as dependencies). Reads GAH's saved data read-only (alts, item scan, kills and
  drops, storage). Never writes to GAH's data.
- Collected or not comes from ATT, including Forever's own appearance source numbers (the check GAH 0.3.1 added).
- Its own folder and git repository; no code is copied from GAH beyond what's agreed, and none from The Fishing Log
  or Overlord ("All Rights Reserved"; ideas only).

### Grades
- Condition 0–100 with names by band (proposed: Battered 0–19, Worn 20–39, Sturdy 40–59, Fine 60–79,
  Superb 80–94, Pristine 95–100). Masterwork is a separate flag of about 1%.
- A grade is derived from fixed inputs (the account's player identifier, the item, the source type and the time of
  obtaining) through a hash, so the same inputs always give the same grade. Other users can recompute a shared grade
  from those inputs. This only proves consistency, not that the event happened.
- Rolled when a set piece is obtained; a later copy rolls again and the better grade is kept, with the first and best
  dates.
- Source types: drop, quest reward, crafted, vendor (capped; proposed max 60, no Masterwork), free roll.
- **Free roll:** once, at first install, for every set piece already collected. Marked as a free roll. Counts for
  the card and set grades; does **not** count for realm records, which start from the first real obtain after install.
- A set's grade = the average of its pieces' best grades. Finished set: the grade. Unfinished: a "so far" grade with
  "n of m pieces".
- Editions by set grade band (proposed: Bronze < 50, Silver 50–74, Gold 75–94, Masterwork 95+); thresholds tunable.
- Luck score for rare and boss drops: kills before the drop against the expected number. Kills come from GAH's kill
  counts; how the expected number is found is open (see Further Notes).

### Sets
- Sets = groups of at least N commonly named pieces (N a setting, default 3) plus the game's own sets (always
  included, whatever their size). On the owner's real data that's about 550 sets: 399 named sets of 4+ and the game's
  sets. The named 3-piece sets (65 then, 68 on 2026-12-23's data) were reviewed with the owner in #16 and all are
  included, so the default became 3 (it was 4); `/codex setsize N` still changes it.
- The grouping follows GAH's Sets page rules (same name stem, same look counting) so the two addons agree.

### Card
- One card per account. Rank and title from a collection score (sets finished, grades, records); the formula is a
  tunable table.
- Shared with others as a compact summary; full set details are sent only when someone opens the card.
- Linked in chat as plain text (no custom hyperlinks).

### Community transport
- Like The Fishing Log's approach (ideas only): join a public channel just to read who else uses the Codex, then talk
  to each user by addon whisper. Forever refuses addon messages on custom channels (The Fishing Log's finding; in
  #2's check a channel message did reach its own sender, so #10 re-tests this with two players; see Further Notes).
- One slow outgoing queue, well under the server's limit (about 10 messages in 10 seconds), shared fairly.
- Records merge on each client: highest grade wins, earlier date breaks ties. A newcomer asks one or two users for
  a sync.
- Daily Commission and the hot zone are derived from the server date and time by a hash, so everyone gets the same
  without messages.
- Limits that follow from WoW: only online players, same realm and faction, Codex users only.
- No sending in combat, in instances, or during chat lockdown; values the game marks as secret are ignored.

### Modules (proposed)
- **Grade engine** (pure): inputs → grade, band name, Masterwork flag; vendor cap; set average and edition.
- **Set catalogue** (pure): builds the set list from GAH's item data and ATT's sets, with the minimum-size setting.
- **Piece tracker:** notices a set piece being obtained and its source type; runs the one-time free roll.
- **GAH bridge:** reads alts, items, kills and storage from GAH's saved data.
- **Card model** (pure): score, rank, title, best sets, streak, season standing.
- **Records** (pure): merge rules, realm records, Hall of Fame, seasons.
- **Calendar** (pure): Daily Commission and hot zone from the date.
- **Comms:** channel roster, whisper queue, message encoding, sync.
- **Pages:** Card, Album, Here, Roster, Wardrobe, Community (noticeboard, Hall of Fame), Settings.

## Issues

| Status | # | Issue | Description | Blocked by |
|--------|---|-------|-------------|------------|
| ✅ | 001 | [#1](https://github.com/Grinamdord/collectors-codex/issues/1) | Addon shell and Roster page | — |
| ✅ | 002 | [#2](https://github.com/Grinamdord/collectors-codex/issues/2) | Check which WoW features work on Forever | — |
| ✅ | 003 | [#3](https://github.com/Grinamdord/collectors-codex/issues/3) | Set list and Album page | [#1](https://github.com/Grinamdord/collectors-codex/issues/1) |
| ✅ | 004 | [#4](https://github.com/Grinamdord/collectors-codex/issues/4) | Grades, free roll and editions | [#3](https://github.com/Grinamdord/collectors-codex/issues/3) |
| ✅ | 005 | [#5](https://github.com/Grinamdord/collectors-codex/issues/5) | Grade new pieces when obtained | [#2](https://github.com/Grinamdord/collectors-codex/issues/2), [#4](https://github.com/Grinamdord/collectors-codex/issues/4) |
| ✅ | 006 | [#6](https://github.com/Grinamdord/collectors-codex/issues/6) | Collector's Card page | [#4](https://github.com/Grinamdord/collectors-codex/issues/4) |
| ✅ | 007 | [#7](https://github.com/Grinamdord/collectors-codex/issues/7) | Here page for the current zone | [#3](https://github.com/Grinamdord/collectors-codex/issues/3) |
| ✅ | 008 | [#8](https://github.com/Grinamdord/collectors-codex/issues/8) | Wardrobe page with try-on | [#2](https://github.com/Grinamdord/collectors-codex/issues/2), [#3](https://github.com/Grinamdord/collectors-codex/issues/3) |
| ✅ | 009 | [#9](https://github.com/Grinamdord/collectors-codex/issues/9) | Luck score for rare and boss drops | [#5](https://github.com/Grinamdord/collectors-codex/issues/5) |
| ✅ | 010 | [#10](https://github.com/Grinamdord/collectors-codex/issues/10) | Find other Codex users | [#1](https://github.com/Grinamdord/collectors-codex/issues/1), [#2](https://github.com/Grinamdord/collectors-codex/issues/2) |
| ✅ | 011 | [#11](https://github.com/Grinamdord/collectors-codex/issues/11) | View another player's card | [#6](https://github.com/Grinamdord/collectors-codex/issues/6), [#10](https://github.com/Grinamdord/collectors-codex/issues/10) |
| ✅ | 012 | [#12](https://github.com/Grinamdord/collectors-codex/issues/12) | Realm records and sync | [#5](https://github.com/Grinamdord/collectors-codex/issues/5), [#10](https://github.com/Grinamdord/collectors-codex/issues/10) |
| ✅ | 013 | [#13](https://github.com/Grinamdord/collectors-codex/issues/13) | Daily Commission, hot zone and streak | [#6](https://github.com/Grinamdord/collectors-codex/issues/6), [#7](https://github.com/Grinamdord/collectors-codex/issues/7) |
| ✅ | 014 | [#14](https://github.com/Grinamdord/collectors-codex/issues/14) | Hunt noticeboard | [#10](https://github.com/Grinamdord/collectors-codex/issues/10) |
| ✅ | 015 | [#15](https://github.com/Grinamdord/collectors-codex/issues/15) | Hall of Fame and monthly seasons | [#12](https://github.com/Grinamdord/collectors-codex/issues/12) |
| ✅ | 016 | [#16](https://github.com/Grinamdord/collectors-codex/issues/16) | Review the 3-piece sets | [#3](https://github.com/Grinamdord/collectors-codex/issues/3) |
| ✅ | 017 | [#17](https://github.com/Grinamdord/collectors-codex/issues/17) | Addon icon (the Collector's Card) | — |
| ✅ | 018 | [#18](https://github.com/Grinamdord/collectors-codex/issues/18) | Minimap button | — |
| ✅ | 019 | [#19](https://github.com/Grinamdord/collectors-codex/issues/19) | Set-progress popup when a set appearance is learned | [#3](https://github.com/Grinamdord/collectors-codex/issues/3) |
| ✅ | 020 | [#20](https://github.com/Grinamdord/collectors-codex/issues/20) | Set page with the character wearing the set | [#3](https://github.com/Grinamdord/collectors-codex/issues/3), [#19](https://github.com/Grinamdord/collectors-codex/issues/19) |
| ✅ | 021 | [#21](https://github.com/Grinamdord/collectors-codex/issues/21) | [P2] One shared 1-pixel border helper — Album.lua, Card.lua, Toast.lua, SetPage.lua | — |
| ✅ | 022 | [#22](https://github.com/Grinamdord/collectors-codex/issues/22) | [P2] One sanitiser for text received from other players — Card.lua, Records.lua, Community.lua, Season.lua | — |
| ✅ | 023 | [#23](https://github.com/Grinamdord/collectors-codex/issues/23) | [P2] Move SendAll into Comms — Community.lua, Season.lua | — |
| ✅ | 024 | [#24](https://github.com/Grinamdord/collectors-codex/issues/24) | [P2] One safe-call helper for pcall-and-print — Tracker.lua, Records.lua, Comms.lua | — |
| ✅ | 025 | [#25](https://github.com/Grinamdord/collectors-codex/issues/25) | [P2] Share the set header and piece-row fill between Wardrobe and the set page — Wardrobe.lua, SetPage.lua | — |
| ✅ | 026 | [#26](https://github.com/Grinamdord/collectors-codex/issues/26) | [P2] A shared Lua test harness — tests/lua | — |
| ✅ | 027 | [#27](https://github.com/Grinamdord/collectors-codex/issues/27) | [P3] Fold the repeated restart-the-game check into one helper — Core.lua | — |
| ✅ | 028 | [#28](https://github.com/Grinamdord/collectors-codex/issues/28) | [P3] Fix stale comments about the set minimum and Redraw — SetCatalogue.lua, Wardrobe.lua, test-setcatalogue.lua | — |
| ✅ | 029 | [#29](https://github.com/Grinamdord/collectors-codex/issues/29) | [P3] Shared constants for the dot, dash and gold colour — page files | — |
| ✅ | 030 | [#30](https://github.com/Grinamdord/collectors-codex/issues/30) | [P3] Shared small helpers: combat check, server clock, key count, class-coloured name — several files | — |
| ✅ | 031 | [#31](https://github.com/Grinamdord/collectors-codex/issues/31) | [P3] One splitter for source paths — Luck.lua, Here.lua, Calendar.lua | — |
| ✅ | 032 | [#32](https://github.com/Grinamdord/collectors-codex/issues/32) | [P3] One minute ticker helper — Card.lua, Here.lua, Community.lua | — |
| ✅ | 033 | [#33](https://github.com/Grinamdord/collectors-codex/issues/33) | [P3] Small inconsistencies in the Album group name and the Here slot name — Album.lua, Here.lua | — |
| ✅ | 034 | [#34](https://github.com/Grinamdord/collectors-codex/issues/34) | [P3] One fengari runner in the real-data pass — real-sets.js | — |

## Testing Decisions

- Test external behaviour only: given inputs, the grade, set average, merged records and daily picks that come out.
- The pure modules (grade engine, set catalogue, card model, records, calendar, message encoding) get unit tests run
  under Lua 5.1 with fengari, as in GAH's tests.
- An optional pass on the owner's real saved data checks the set count and that every collected set piece gets a
  free roll.
- In-game checks (HITL) for the piece tracker, pages, and two-player community messaging.

## Out of Scope

- Grades for items that aren't set pieces.
- Cross-realm or cross-faction community (WoW doesn't allow it).
- Trading or transferring grades between accounts.
- A web dashboard page for the Codex (GAH's dashboard may show it later).
- Proving a grade was really earned (only consistency is checked).
- Guild-only features (the community is realm-wide by design).

## Further Notes

To check before or during the first issues:
- **12.x API checks:** done in #2, see below.

### 12.x API checks on Forever (#2, checked in game 2026-12-14/15)

Checked with a throwaway in-game probe (removed afterwards); open world, no instance, no combat lockdown seen.

**How a piece was obtained.** CLEU stays forbidden; these are enough without it:
- **Drop (use):** `CHAT_MSG_LOOT` with the game's `LOOT_ITEM_SELF` / `LOOT_ITEM_SELF_MULTIPLE` line ("You receive
  loot:"). `LOOT_READY` fires twice per corpse (before and after `LOOT_OPENED`), and `GetLootSourceInfo(slot)` gives the
  source GUID (`Creature-…-<npcID>-…`): the mob for the drop's story and #9's luck score. Works with autoloot on and
  off. A slot with no item link is money. An empty corpse gives `LOOT_READY` with 0 slots.
- **Quest reward (use):** `QUEST_LOOT_RECEIVED(questID, itemLink, quantity)` at the same moment as the
  `LOOT_ITEM_PUSHED_SELF` line ("You receive item:"), 3 of 3; `QUEST_TURNED_IN` comes just before or after.
- **Vendor buy (use):** `hooksecurefunc("BuyMerchantItem", …)` with `GetMerchantItemLink(index)` fires 0.2–0.8 s
  before the "You receive item:" line, inside `MERCHANT_SHOW` … `MERCHANT_CLOSED`; 5 of 5, quick repeat buys pair up
  one to one. Match by item link within about 2 s.
- **Crafted (use):** the `LOOT_ITEM_CREATED_SELF` line ("You create:") is enough on its own, 33 of 33. A player
  `UNIT_SPELLCAST_SUCCEEDED` comes 0–140 ms before it; `TRADE_SKILL_SHOW` fires when the profession window opens.
- **Other "You receive item:" lines:** items an NPC hands over (e.g. quest-start items) come with no quest or merchant
  signal. #5 decides whether they count.
- **Avoid:** `CRAFT_SHOW` / `CRAFT_CLOSE` (unknown on Forever); `TRADE_SKILL_CLOSE` as a "window closed" signal (it
  also fires at logout and `/reload`); `CHAT_MSG_LOOT`'s GUID argument (always the player's own, not the source).
  `ENCOUNTER_LOOT_RECEIVED` exists but wasn't triggered (no boss killed).
- **How to read the lines:** turn the client's `LOOT_ITEM_*` format strings into Lua patterns (escape, then `%s` →
  item link, `%d` → count) and try the `_MULTIPLE` forms first, or a single-item pattern swallows "x3". This works in
  any client language.

**Right-click "View card" (use `Menu.ModifyMenu`).** `Menu.ModifyMenu("MENU_UNIT_" .. which, fn)` adds a line, and a
click on it works. A target's portrait is `MENU_UNIT_PLAYER` (context gives `name` and `unit = "target"`);
`MENU_UNIT_TARGET` never fired. A name in chat is `MENU_UNIT_FRIEND` (`name` only). `server` is always nil (Forever has
no realm part). `PARTY`, `RAID_PLAYER` and `CHAT_ROSTER` weren't opened here; Olympus hooks them on Forever. Avoid the
old `UnitPopup` dropdowns (they taint).

**Try-on (use).** Confirmed in #20: a `DressUpModel` with `SetUnit("player")`, `Undress()` and `TryOn("item:ID")`.

**Public channel and addon whispers.**
- **Channel (use):** `JoinTemporaryChannel(name)` joins within 3 s. `GetChannelDisplayInfo(i)` finds its place in the
  list; `SetSelectedDisplayChannel(index)` (not blocked) and then `C_ChatInfo.GetChannelRosterInfo(index, k)` read
  the members. `CHANNEL_COUNT_UPDATE` / `CHANNEL_ROSTER_UPDATE` fire; `LeaveChannelByName` leaves. The Fishing Log
  reports the server sometimes refusing a channel name and a 10-channel limit, so #10 needs a fallback.
- **Addon message over the channel (unproven):** it returned `Success` and reached its own sender. The Fishing Log
  says Forever rejects these, so #10 tests it with two players before relying on it; plan on whispers.
- **Addon whispers (use):** `C_ChatInfo.SendAddonMessage(prefix, text, "WHISPER", name)` returns `Success` and arrived
  in about 260 ms (self-whisper). One account can't run two clients, so player-to-player delivery is #10's two-player
  test; The Fishing Log and Olympus whisper between players on Forever.
- **Character names (important):** Forever names are two-part ("First Last"). `UnitName("player")` returns only the
  first part, which can't be whispered ("No player named …"). Use `UnitFullName("player")` or
  `GetUnitName("player", true)`; senders arrive as "First Last". Compare names in that form everywhere.
- Check `C_ChatInfo.InChatMessagingLockdown()` before sending (false in the open world). No secret values were seen in
  the open world; guard with `issecretvalue` anyway, as ATT, Olympus and The Fishing Log do.
- **Luck score:** where the expected number of kills comes from (ATT's drop data, GAH's own drop rates, or a fixed
  guess per mob type).
- **3-piece sets:** decided in #16 (2026-12-23): all of them are included; the default minimum is 3.
- **Numbers to tune:** grade bands, Masterwork chance, vendor cap, edition thresholds, card score and titles.
- **Name:** pick the public channel's name and the addon message prefix.

## ADR References

* [ADR-001: The set list is a Lua copy of GAH's Sets page grouping](../../adr/ADR-001-set-list-copies-gah-sets-grouping.md)
* [ADR-002: Owned pieces are checked live in ATT, and counting follows ATT's mode](../../adr/ADR-002-owned-pieces-checked-live-in-att.md)
* [ADR-003: The Album groups sets by level, one group per set](../../adr/ADR-003-album-groups-sets-by-level.md)
* [ADR-004: Set progress is found by comparing count snapshots](../../adr/ADR-004-set-progress-from-count-snapshots.md)
* [ADR-005: The set page is a page without a tab, reached by clicking a set](../../adr/ADR-005-set-page-is-a-tabless-page.md)
* [ADR-006: Grades are a fixed hash of four inputs](../../adr/ADR-006-grades-are-a-fixed-hash-of-four-inputs.md)
* [ADR-007: A piece's source comes from loot lines and paired signals](../../adr/ADR-007-piece-source-from-loot-lines-and-paired-signals.md)
* [ADR-008: Collection score from finished sets, editions and pieces, on a 12-title ladder](../../adr/ADR-008-collection-score-and-rank-ladder.md)
* [ADR-009: The Here page matches a zone by source-path names, then by world-drop level](../../adr/ADR-009-here-page-matches-source-paths-and-world-drop-levels.md)
* [ADR-010: The Wardrobe shares the Album's saved filters and the set page's model](../../adr/ADR-010-wardrobe-shares-album-filters-and-set-page-model.md)
* [ADR-011: Luck expects one item from the mob's loot list per kill](../../adr/ADR-011-luck-expects-one-loot-list-item-per-kill.md)
* [ADR-012: The community finds users through a channel roster and a whisper handshake, sending through one queue](../../adr/ADR-012-community-channel-roster-whisper-handshake-one-queue.md)
* [ADR-013: Cards are asked for by whisper, set pieces only on click, and viewed cards are saved](../../adr/ADR-013-cards-are-asked-for-by-whisper-sets-on-click-saved-copies.md)
* [ADR-014: Realm records come from real grades on finished sets, and every client merges them by grade, then date](../../adr/ADR-014-realm-records-from-real-grades-merged-by-grade-then-date.md)
* [ADR-015: The Daily Commission and hot zone are hashed from the realm date over a frozen zone list](../../adr/ADR-015-daily-picks-hashed-from-realm-date-over-a-frozen-zone-list.md)
* [ADR-016: Hunt notices are one per poster, whispered to every user, and brought to newcomers with the records sync](../../adr/ADR-016-hunt-notices-one-per-poster-whispered-to-users-and-synced.md)
* [ADR-017: Monthly seasons score grade points counted going forward, and each client keeps its own Hall of Fame](../../adr/ADR-017-monthly-seasons-from-grade-points-counted-going-forward.md)
* [ADR-018: Named 3-piece sets are included: the default minimum set size is 3, and saved data is moved once](../../adr/ADR-018-named-3-piece-sets-included-default-minimum-3.md)
* [ADR-019: Shared helpers live in Core.lua, and every test namespace loads Core](../../adr/ADR-019-shared-helpers-in-core-and-tests-load-core.md)
