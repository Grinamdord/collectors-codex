# Issue #3: PRD-001: Set list and Album page

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 003
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/3

## Acceptance Criteria

- [x] The set list is built from GAH's item data and the game's sets, with the minimum named-set size as a setting (default 4).
- [x] Game sets are included whatever their size.
- [x] Collected pieces come from ATT, including Forever source numbers.
- [x] The Album page shows one card per set: name, pieces owned of total, armour type.
- [x] The Album can be sorted and filtered by zone, armour type, finished and missing.
- [x] Unit tests cover grouping and the minimum size; an optional pass on real saved data reports the set count (about 550 at the default).

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-07 — Session start
Files explored: GAH web/sets.js (buildSets: bonus sets by set ID with style split; named sets by name stem, per armour type and item-level run, 3+ body slots; looks de-duplicated), GAH ItemScan.lua (itemDB.items fields n q e c sc il rl set ap k from; CollectedByATT via ATT sourceID + ATTAccountWideData.Sources; attCompletionist), GAH tests/run-all.js (--real finds the saved file without naming the account), Codex Window/Roster/GahBridge.
Real data (sets.js, looks mode): 159 game sets + 464 named; named by look count 3:65, 4+:399 -> 558 at min 4. "Minimum size" = looks per named set. Source paths: mostly World Drop / crafted / vendor / PvP; few name a zone or dungeon.
Decisions made: (owner, 2026-12-07) Zone filter -> level-range filter ("set pieces usually drop from multiple zones but are grouped together by level"), each range showing its suggested zones; counting follows ATT's mode (like GAH); two-column card grid. Plan: SetCatalogue.lua (Lua port of GAH sets.js + minimum size), AttBridge.lua (ATT mode + live collected incl. Forever sources), Zones.lua (zone level table), Album.lua (cycle-button controls, virtualised cards), GahBridge.Items, Core sets.minPieces + /codex setsize N; real-data pass compares Lua vs sets.js.
Built: SetCatalogue.lua (port of sets.js; Build/Recount; minimum size drops named sets only), AttBridge.lua (Mode live -> GAH saved -> looks; Checker = game source + ATT sourceID in ATTAccountWideData.Sources, ATT item list once per check), Zones.lua (classic zone level table, 6 ranges of 10, zones sharing 2+ levels), Album.lua (cycle buttons Sort/Armour/Level/Show, zone line, 2-column virtualised cards, tooltip lists pieces; catalogue cached by mode+minimum+scan time; ATT re-check on open, skipped on filter clicks), GahBridge.Items/ItemsScannedAt, Core sets.minPieces + /codex setsize N, Window RefreshOpenPage. Owner added: each level range shows its suggested zones.
Tests: test-setcatalogue (29), test-album (34), test-attbridge (13), test-zones (12), gahbridge +8, core +5; tests/real-sets.js via run-all --real: 558 sets (looks and items), identical to GAH's sets.js set by set.
Self-review (manual; code-review skill not model-invocable): fixed ATT re-check running on every filter click, content width 2px too wide, "1 sets" wording.
Blockers: none
HITL round 1 (owner): works, but not fun yet; doubted the many 0-owned sets. Real-data audit: highest character is level 14, every collected look needs level 19 or lower, ATT's saved Sources has 481 collected (GAH 451 own looks), so 492 empty sets is accurate (most are level 20-60). Zone line was oversold: pieces are mostly world drops. Changes (owner approved): Level "Within reach" (highest character + 5, the new default, one-time switch for older saved choices), "Levelling zones for ..." wording, cards 70 high with the main piece's icon, a piece-icon row (grey when missing, item tooltip on hover, "+N"), gold border/name/"Complete" for finished sets. Tests: test-album 48. Owner then asked for a layout like a reference collection journal (sidebar of groups with counts, search, segmented filters, square tiles); decided (owner): keep names visible on not-started sets, fold into #3. Built (ideas only, own code, game textures): window 820x580; Album sidebar of level groups (Within reach, All sets, Levels 1-10 ... 51-60) with finished/total; search box (set or piece name); Show chips All/Finished/Started/Not started; Armour chips; Sort button; 5-column tiles (framed main-piece icon, two-line name, count, bar; finished gold, not started dark icon + dim name); tooltip lists pieces with icons. The card icon row from round 1 was replaced by the tiles. Tests: test-album 52; all 19 pass with --real.
HITL round 3 (owner): look is great, but Archer's (pieces 29-33) appeared under both Levels 21-30 and 31-40; 233 of 558 sets were in two groups (incident-004, overlap rule was my unasked choice). Fix: each set has one level, the median of its pieces' levels (Album.SetLevel), and sits in that one group (Album.GroupOf; 60+ joins 51-60); Sort by level uses it too. Real data: groups 71,69,55,78,81,204 = 558, checked by real-sets.js. Tests: test-album 56, real sets 6.
