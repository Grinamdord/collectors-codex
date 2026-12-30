# PRD-003: Retail support

**Status:** Complete
**Completed:** 2026-12-29
**Docs Updated:** 2026-12-29
**Date:** 2026-12-26
**Author:** Synthesized from design session with the project owner

---

## Problem Statement

Collector's Codex only works on WoW: Forever. Retail players who use AllTheThings and Global Alt Helper can't use it.
Five things stop it:

- The set list comes only from GAH's scan grouping. That grouping was built for Forever's ~11,000 items, and GAH has
  no Sets page on Retail.
- Levels stop at 60, so the Album's level groups and the set levels are wrong past 60.
- Here's world drops rely on Forever's fixed zone level ranges. Retail zones scale to the player's level.
- The daily Commission and the hot zone use a frozen list of classic zones.
- The community treats each game as one realm-wide channel. Retail has many realms and connected-realm groups.

Retail players also expect the sets that Blizzard shows in the Collections window's Sets tab. The Codex doesn't show
those sets in either game today.

## Solution

The Codex runs in both games. ADR-021 describes the set list:

- **Sets from two sources in both games.** Transmog sets come from the game's Sets tab, wherever the game has them.
  Scan sets come from GAH's item scan, grouped the same way as today. When a transmog set covers a scan set's looks,
  only the transmog set is shown. A scan set that only partly overlaps a transmog set stays.
- **Album on Retail:** 10-level groups up to the game's max level, plus an expansion filter.
- **Here on Retail:** sets with a piece sourced from this zone, plus world-drop sets that fit the character's current
  level.

Retail ships in two releases:

- **Release 1 (solo):** sets, the Album, grades and the free roll, the Card, Here, the Wardrobe, the set page, the
  set-progress popup and tooltips. The community is off on Retail.
- **Release 2 (community):** the community on Retail, kept separately per realm, where a connected-realm group counts
  as one realm. It also adds Retail's own daily Commission and hot zone, drawn from a frozen list of outdoor zones
  from every expansion.

The `.toc` lists Forever's and Retail's interface numbers only. Classic, TBC, Wrath, Cata and MoP are dropped.

## User Stories

### Retail: release 1

1. As a Retail player, I want the Codex to load on Retail, so that I can use it with ATT and GAH there.
2. As a Retail player, I want a clear one-line message when I log in before Retail support is finished, so that I
   know it isn't broken by mistake.
3. As a Retail player, I want the sets from the Collections window's Sets tab in my Album, so that the sets I already
   know are there.
4. As a Retail player, I want named sets from GAH's scan as well, so that matching gear without a Blizzard set still
   shows up as a set.
5. As a player in either game, I want a set the game already lists to appear only once, so that I don't see the same
   pieces twice or count them twice.
6. As a player in either game, I want a scan set that only partly overlaps a transmog set to stay, so that its extra
   pieces aren't lost.
7. As a Retail player, I want each Heroic or Mythic look of a transmog set to be its own set, so that each set matches
   one entry on the Sets tab.
8. As a Retail player, I want a transmog set's pieces to count as owned exactly when ATT says they are, so that the
   Codex agrees with ATT, as it does on Forever.
9. As a Retail player, I want sets for every level up to the max level, so that the Album isn't capped at 60.
10. As a Retail player, I want the Album's level groups to run in 10s up to the max level, so that I can browse sets
    by level as on Forever.
11. As a Retail player, I want to filter the Album by expansion, so that I can find the sets from the content I'm
    playing.
12. As a player, I want a set the Codex can't place in an expansion to appear under "Other", so that it's never
    hidden.
13. As a Retail player, I want each transmog set to show the armour type of its class, so that the Album's armour
    filter works on Blizzard's sets.
14. As a Retail player, I want my collected set pieces graded by the free roll on first use, as on Forever, so that my
    collection is graded from the start.
15. As a Retail player, I want pieces I obtain later graded as I obtain them, so that the Card and the Album stay
    current.
16. As a Retail player, I want my Collector's Card with my score, rank and best sets, so that I have the same card as
    Forever players.
17. As a Retail player, I want the Here page to list the sets with pieces sourced from the zone I'm in, so that I know
    what to farm here.
18. As a Retail player, I want Here to list world-drop sets that fit my character's current level, so that scaled
    zones still get useful suggestions.
19. As a Retail player, I want the Wardrobe and the set page to work as on Forever, so that I can see a set's pieces,
    sources and grades.
20. As a Retail player, I want the set-progress popup after loot, so that I see a set get closer to finished.
21. As a Retail player, I want the item tooltip lines (grade, set, luck) on Retail items, so that I see them while
    playing.
22. As a Retail player, I want the Community tab, realm records, seasons and the daily Commission hidden or marked
    "not on Retail yet" in release 1, so that nothing pretends to work.
23. As a Retail player, I want the first scan and set build to stay responsive, so that a much larger item list
    doesn't freeze the game.
24. As a Retail player, I want the Settings page to show only the settings that apply on Retail, so that I don't
    change something that does nothing there.

### Forever

25. As a Forever player, I want transmog sets wherever Forever's Sets tab has them, so that both games follow one rule.
26. As a Forever player, I want a finished scan set that a transmog set replaces to keep its pieces' grades, so that
    nothing I earned is lost.
27. As a Forever player, I want to be told once that some sets now use the game's own names, so that a set's new name
    isn't a surprise.
28. As a Forever player, I want everything else to behave exactly as before, so that Retail support doesn't break my
    game.

### Retail: release 2

29. As a Retail player, I want to join my realm's collectors' community, so that I can see other collectors' cards,
    records and hunts.
30. As a Retail player on a connected realm, I want my connected-realm group to count as one realm, so that I meet
    collectors I can actually play with.
31. As a Retail player with alts on several realms, I want realm records, seasons, hunts and the roster kept separately
    per realm, so that one realm's data never mixes into another's.
32. As a Retail player, I want my own season points counted per realm, so that standings compare players on the same
    realm.
33. As a Retail player, I want a daily Commission and hot zone drawn from outdoor zones of every expansion, so that the
    daily picks fit Retail.
34. As a Retail player, I want each zone on that list to belong to an expansion and a level, so that a Commission
    names sets I can actually get there.
35. As a Retail player, I want Retail names shown and whispered with their realm, so that I can tell same-named players
    apart across a connected-realm group.

### Owner and maintainer

36. As the owner, I want the `--real` check to compare only the scan sets with GAH's `web/sets.js`, before the merge, so
    that the copy of GAH's grouping is still checked exactly.
37. As the owner, I want the "covers its looks" rule to be one fixed rule, so that records and seasons agree between
    players.
38. As the owner, I want transmog-set pieces and the game-info answers covered by tests with the game faked, so that
    the Retail logic is checked without logging in.
39. As the owner, I want the release zip and the CurseForge page to list Retail once release 1 ships, so that Retail
    players can find and install it.
40. As the owner, I want every new game API checked against the 12.x restrictions, so that nothing touches the combat
    log or a secret value.

## Implementation Decisions

### Game info (new module)

- A small new module answers what the game is:
  - which game is running (Forever or Retail);
  - the max level;
  - an item's expansion.
- Every other module asks this module and never checks the client version itself. The Forever-or-Retail check is in
  one place, so it can be faked in tests.
- The max level comes from the game on Retail and is 60 on Forever.
- An item's expansion comes from the game's item info. It is unknown (shown as "Other") when the game hasn't loaded
  the item yet or doesn't say.

### Transmog-set reader (new module)

- Reads the Collections window's sets from the game's transmog-set API and turns them into plain sets.
  - Each transmog set gets a key of its own kind (`tmog:<set id>`), so it never clashes with a scan set's
    `set:` or `stem:` key.
  - It also gets a name, the game's expansion, an armour type taken from the set's class, a level and its pieces.
- Each piece carries its item number, slot, appearance (look), quality and levels: the same fields a scan piece has.
  Grades, the Card, the set page and the tooltips then work on transmog sets unchanged.
- Each variant (Normal, Heroic, Mythic and so on) is a separate transmog set, as on the Sets tab.
- If the game has no transmog sets, or the API is missing, the reader returns an empty list. In that case the set list
  is exactly the scan sets, as today.
- Like the other bridges, the reader is read-only and only reads the game.

### Set catalogue

- **The merge:**
  - The scan sets are built exactly as today (ADR-001). The merge then removes every scan set that a transmog set
    covers.
  - **Covers** means every look in the scan set is also one of the transmog set's looks. A scan set with one or more
    looks outside the transmog set stays.
  - The rule compares appearance numbers only, never names. It gives the same answer on every client with the same
    game data.
  - The merge is a pure function of the scan sets and the transmog sets. It doesn't read the game, so it can be tested
    alone.
- Piece levels are clamped to the game's max level, not to 60.
- Each set gets an expansion:
  - a transmog set takes the game's;
  - a scan set takes the most common expansion among its pieces;
  - with no expansion known, a set falls under "Other".
- The `--real` check compares the scan sets before the merge. It still matches `web/sets.js` exactly.

### Album

- The level groups are 10-level ranges from 1 up to the max level, taken from game info. Forever keeps 1–10 … 51–60.
- New filter: expansion, a chip row like the existing filters.
  - It shows only on Retail, or wherever sets come from more than one expansion.
  - It saves its choice like the other filters, and the Wardrobe shares it (ADR-010).
- The cache key also includes the transmog-set count, so new transmog sets after a patch rebuild the list.

### Here

- On Forever, Here is unchanged: zone sources plus world drops by the zone's level range (ADR-009).
- On Retail it shows:
  - sets with a piece sourced from this zone, using the same source-path match as today;
  - world-drop sets whose level fits the character's current level, since Retail zones scale.

### Grades, Card, records

- A transmog set is a set like any other:
  - its set grade and edition come from its pieces, as today;
  - its key is what records and seasons use.
- On Forever, a finished scan set that a transmog set replaces disappears. Its pieces keep their grades, and its set
  grade, edition and any realm record move to the transmog set once. A one-time chat line says some sets now use the
  game's names.

### Release 1: community off on Retail

- On Retail the community is off and can't be turned on:
  - no channel is joined, no whispers are sent;
  - the Community tab and the Commission show "Not on Retail yet";
  - the Card shows no records or season lines.
- The Settings page hides the settings that have no effect on Retail.
- Until release 1's issues are done, a Retail login prints one line: Retail support is in progress. After that it
  loads normally.

### Release 2: community per realm on Retail

- On Retail, the community's saved data is kept under a realm key, one key for each connected-realm group: realm
  records, seasons and own season points, hunts, the roster, the Hall of Fame and the streak.
- Forever's saved data stays as it is.
- The realm key comes from the game's connected-realm list. It is the same on every client in the group, for example
  the group's lowest realm name.
- Names include their realm on Retail when shown and whispered (Comms already handles Forever's two-part names).
- Retail's Commission and hot zone use a frozen list of outdoor zones from every expansion, each with its expansion
  and level range. A new Codex version extends the list when an expansion arrives.
  - The picks are still hashed from realm and date (ADR-015), so everyone on a realm gets the same picks.

### .toc and release

- The Interface line lists Forever's and Retail's numbers only.
- The CurseForge page and the release zip list Retail from release 1 on.
- GAH stays a required dependency in both games.

### 12.x restrictions

- Every new API must be checked against the 12.x restrictions: the transmog-set calls, the connected-realm list, the
  max level and the item's expansion.
- No combat log, and no secret values are copied into saved data or messages.

## Issues

| Status | # | Issue | Description | Blocked by |
|--------|---|-------|-------------|------------|
| ✅ | 001 | [#39](https://github.com/Grinamdord/collectors-codex/issues/39) | Check Retail and Forever facts in game, and set the .toc Interface line | — |
| ✅ | 002 | [#40](https://github.com/Grinamdord/collectors-codex/issues/40) | Game info, and Retail runs in solo mode | — |
| ✅ | 003 | [#41](https://github.com/Grinamdord/collectors-codex/issues/41) | Levels up to the game's max level | [#40](https://github.com/Grinamdord/collectors-codex/issues/40) |
| ✅ | 004 | [#42](https://github.com/Grinamdord/collectors-codex/issues/42) | Transmog sets in the set list, merged with scan sets | [#39](https://github.com/Grinamdord/collectors-codex/issues/39), [#40](https://github.com/Grinamdord/collectors-codex/issues/40) |
| ✅ | 005 | [#43](https://github.com/Grinamdord/collectors-codex/issues/43) | Expansion filter in the Album | [#42](https://github.com/Grinamdord/collectors-codex/issues/42) |
| ✅ | 006 | [#44](https://github.com/Grinamdord/collectors-codex/issues/44) | Here on Retail: world drops by the character's level | [#40](https://github.com/Grinamdord/collectors-codex/issues/40) |
| ✅ | 007 | [#45](https://github.com/Grinamdord/collectors-codex/issues/45) | Set build spread over frames for large scans | [#42](https://github.com/Grinamdord/collectors-codex/issues/42) |
| ✅ | 008 | [#46](https://github.com/Grinamdord/collectors-codex/issues/46) | Ship Retail release 1 | [#41](https://github.com/Grinamdord/collectors-codex/issues/41), [#42](https://github.com/Grinamdord/collectors-codex/issues/42), [#43](https://github.com/Grinamdord/collectors-codex/issues/43), [#44](https://github.com/Grinamdord/collectors-codex/issues/44), [#45](https://github.com/Grinamdord/collectors-codex/issues/45) |
| ✅ | 009 | [#47](https://github.com/Grinamdord/collectors-codex/issues/47) | Community data kept per realm on Retail | [#46](https://github.com/Grinamdord/collectors-codex/issues/46) |
| ✅ | 010 | [#48](https://github.com/Grinamdord/collectors-codex/issues/48) | Community on in Retail, with realm-qualified names | [#47](https://github.com/Grinamdord/collectors-codex/issues/47) |
| ✅ | 011 | [#49](https://github.com/Grinamdord/collectors-codex/issues/49) | Retail daily Commission and hot zone | [#47](https://github.com/Grinamdord/collectors-codex/issues/47) |
| ✅ | 012 | [#50](https://github.com/Grinamdord/collectors-codex/issues/50) | Ship Retail release 2 | [#48](https://github.com/Grinamdord/collectors-codex/issues/48), [#49](https://github.com/Grinamdord/collectors-codex/issues/49) |
| ✅ | 013 | [#52](https://github.com/Grinamdord/collectors-codex/issues/52) | Items the game loads late keep a placeholder name and level | — |

---

## Related Open Issues

None. `docs/issues/` has no open issue files, since PRD-001's and PRD-002's issues are all archived.

## Issue Consolidation Notes

None. There are no open issues to group or merge.

## Testing Decisions

- **What a good test is:** it calls a module's public functions with plain tables and a faked game, and checks what
  comes back. It never checks internal state. This is the same discipline as the existing fengari suite.
- **Tested modules:**
  - **Set merge and the covers rule:**
    - a fully covered scan set is removed;
    - a partly overlapping one stays;
    - the result doesn't depend on input order;
    - no transmog sets leaves the scan sets unchanged;
    - the scan sets before the merge still match `web/sets.js` in `--real`.
  - **Transmog-set reader** (the game's transmog-set API faked in the harness):
    - sets and variants become plain sets with `tmog:` keys and scan-shaped pieces;
    - a missing API gives an empty list.
  - **Game info and Here:**
    - Forever and Retail are detected from a faked client;
    - the max level and an item's expansion come back right, with "Other" when unknown;
    - on Retail, Here's world drops follow the character's level, and on Forever the zone's range.
  - **Album groups and the expansion filter:**
    - the groups run up to the max level;
    - the expansion filter keeps only matching sets and keeps "Other" reachable;
    - Forever's groups are unchanged.
  - **Release 2 modules:** the existing community, records, season and calendar tests are extended. Data is kept per
    realm key, two realms never mix, and the Retail zone list picks the same zone for a given realm and date.
- **Prior art:**
  - existing `tests/lua/test-*.lua` files: for example the set catalogue, Album and Here tests, and the bridge tests
    that fake ATT and GAH;
  - the harness's faked game globals;
  - the accidental-globals check;
  - the `--real` comparison against GAH's `web/sets.js`.
- **In game, not in tests:**
  - whether Forever's Sets tab has transmog sets at all;
  - the real Retail scan size and build time;
  - the real connected-realm names.

## Out of Scope

- Classic, TBC, Wrath, Cata and MoP clients: they're dropped from the `.toc`.
- Running without GAH on Retail. GAH stays required.
- Reading GAH's Sets page or changing GAH in any way. GAH stays read-only, through its bridge.
- Cross-realm community: one realm (or connected-realm group) only.
- Moving Forever's existing community data under a realm key.
- Retail-only collectibles that aren't gear sets: mounts, pets, toys, illusions and ensembles beyond what the Sets tab
  lists.
- Automatic CurseForge upload. The owner still uploads by hand.

## Further Notes

- **Checked in game (#39, 2026-12-29, with `/codex gameinfo`):**
  - **Interface numbers:** Forever 16001 (client 1.60.1.71619); Retail 120107 (client 12.1.7.71586). The `.toc` lists
    these two only. Retail's max level is 90.
  - **Forever has no Sets tab** in Collections. Its transmog-set API is there, but `GetAllSets` lists one set only: a
    cosmetic set from a later expansion, hidden until collected, with no base sets. So the reader should leave out a set
    that is hidden until collected and not collected, as the Sets tab does. On Forever that leaves no transmog sets, and
    the set list stays exactly the scan sets.
  - **Retail:** `GetAllSets` lists 3,518 sets. `GetBaseSets` gives 167, and `GetVariantSets` on the first set's base
    gave none: both seem to cover only the logged-in character's class. So the reader should take every set from
    `GetAllSets` and group variants by their `baseSetID`.
  - **Calls:** `C_TransmogSets.GetAllSets`, `GetBaseSets`, `GetSetInfo`, `GetVariantSets`,
    `GetSetPrimaryAppearances`, `GetAllSourceIDs`, `GetSourcesForSlot` and `C_TransmogCollection.GetSourceInfo` all
    exist and work on both games under 12.x. None returned a secret value.
  - **What they give:**
    - A set has `setID`, `baseSetID`, `name`, `label`, `description` (the variant, e.g. "Combatant I"), `expansionID`,
      `classMask`, `requiredFaction`, `patchID`, `uiOrder`, `collected` and `hiddenUntilCollected`. It has no level, so
      a set's level comes from its pieces' items.
    - A piece's source has `sourceID`, `itemID`, `invType` (slot), `visualID` (look), `isCollected` and `sourceType`.
      No quality was returned, so quality comes from the item.
    - Primary appearances are `{ appearanceID, collected }`, where `appearanceID` is a source number.
- **Retail scan size:**
  - On Retail, GAH's item scan reads every item ATT knows, many times Forever's ~11,000.
  - If one set build takes too long in one frame, the build is spread over several frames. The Album shows
    "building sets…" until it's done.
- **Provisional choices** (made in design, not asked):
  - a scan set's expansion is the most common among its pieces;
  - the message before release 1 is complete;
  - the connected-realm key is the group's lowest realm name.
- **Order of work:**
  - game info and the transmog-set reader come first, since the merge, the Album and Here all depend on them;
  - release 2 issues are blocked until release 1 is in players' hands.
- See ADR-021 (set sources and the covers rule) and the glossary's "Transmog set" and "Scan set".

---

## ADR References

* ADR-021: Sets come from Blizzard's transmog sets and GAH's item scan, and a transmog set replaces a scan set it covers (`docs/adr/ADR-021-sets-from-transmog-sets-and-gah-scan.md`)
* ADR-022: Game info lives in Core, and the community files stop at load on Retail (`docs/adr/ADR-022-game-info-in-core-community-files-stop-on-retail.md`)
* ADR-023: "Covers" compares looks only, and transmog-set pieces are checked by source (`docs/adr/ADR-023-covers-compares-looks-and-transmog-pieces-go-by-source.md`)
* ADR-024: The set build pauses by time spent, and work that needs the sets waits for it (`docs/adr/ADR-024-set-build-pauses-by-time-and-callers-wait.md`)
* ADR-025: The free roll waits for a finished item scan and records which one it used (`docs/adr/ADR-025-free-roll-waits-for-a-finished-scan.md`)
* ADR-026: On Retail the community's data is kept per realm, under the group's lowest realm name (`docs/adr/ADR-026-community-data-per-realm-under-the-lowest-connected-realm-name.md`)
* ADR-027: On Retail every community name is "Name-Realm", made in one place (`docs/adr/ADR-027-retail-names-carry-their-realm-everywhere.md`)
* ADR-028: Retail's daily picks come from a frozen list of 92 zones, hashed with the realm key (`docs/adr/ADR-028-retail-daily-picks-from-a-frozen-named-zone-list-by-realm-key.md`)
* ADR-009 (amended): Here's world drops on Retail follow the character's level, held to the zone's range (`docs/adr/ADR-009-here-page-matches-source-paths-and-world-drop-levels.md`)
