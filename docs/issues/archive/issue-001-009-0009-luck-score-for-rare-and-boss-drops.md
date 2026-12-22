# Issue #9: PRD-001: Luck score for rare and boss drops

**Status:** closed
**Type:** HITL
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 009
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/9

## Acceptance Criteria

- [x] The owner has chosen the source of the expected kill count.
- [ ] A piece from a rare or boss drop shows its luck (e.g. "dropped in 3 kills, expected 20: lucky").
- [x] Pieces from other sources show no luck score.
- [x] Unit tests cover the luck calculation.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-21 — Session start
Files explored: PRD-001 story 22, the luck notes and #2's loot API notes (GetLootSourceInfo gives the source GUID); GahBridge.lua (no kills read yet); GAH's Kills.lua (read-only reference: GlobalAltHelper.kills = { since, npc = { [npcID] = { n, m, k = looted kills, d = { [itemID] = drops } } }, zone }); GAH ItemScan.lua (ATT source paths, hunt rare/zone-drop placements); ATT's Forever data (no drop-rate field; its 'drop chances' option only splits a boss's loot list); Tracker.lua (drop = 'You receive loot:' line). Real-data survey (scratch): GAH counting since 2026-12-05, 108 mobs, 1446 kills, 289 mob/item drop rows (nearly all world drops); look-db items from a rare 394, from Dungeons & Raids 1219; 417 rare/boss source paths, median 2 items per path (rares 1-2, Darkmaster Gandling 17, max 65).
Decisions made (owner, 2026-12-21): expected kills = the size of the rare's or boss's loot list in ATT's source paths (how many look-db items share that path), as if one listed item drops per kill; wording 'dropped in 3 kills, expected 20: lucky' (lucky at half the expected kills or fewer, unlucky at double or more, else 'about as expected'; 1 kill = 'first kill!'); shown in the chat line on the drop, on the set page and Wardrobe, and in item tooltips anywhere. Path survey: Dungeons & Raids paths are 2-3 parts and their last part can be a boss, a wing ('Service Entrance'), 'Zone Drop' or 'Common Boss Drop'; 403 rare lines name the rare, 89 end at 'Rare'. So a drop counts only when one of the piece's paths ends with the name of the mob it was looted from.
Built (plan approved): GahBridge.MobKills (read-only kills and name for one NPC). New Luck.lua (before Tracker in the .toc): MobOf (rare 'X > Rare > Name', boss 'Dungeons & Raids > Instance > Name', not Zone Drop / Common Boss Drop), Path (the piece's path naming the looted mob, case ignored), ListSizes/Expected (loot-list size, at least 1), Sizes (cached by GAH scan time), KillsTaken (GAH count now minus count at this piece's last drop from the same mob; all counted kills for a first drop; nil when unknown), Verdict/Text/Word, NpcOf, saved db.luck[itemID] = { npc, k, n, e, v, at, path }, Record, LOOT_READY capture (first creature source per item, target's name, kept 60 s), Capture (read at the loot line), TooltipLine and a TooltipDataProcessor item post-call (Luck.hooked) adding the Codex line (grade, source, date, luck) to every item tooltip. Tracker: index keeps the piece; drops capture luck at the loot line, Record at grading, luck ends the chat line; tracktest names a drop's mob and GAH's kills. SetPage: rows carry luck/luckWord, grade cell '82 Superb · lucky', TooltipLine appends luck, RowTooltip skips its own line when hooked. Wardrobe: slot text gets the luck word (name anchored to the slot). Tests: test-luck (40), tracker +7 (44), setpage +6 (56), wardrobe +1 (37), gahbridge +5 (30); real pass: 62 set pieces from a named rare or boss.
Self-review (manual): no findings. 35 of 35 passed with --real; HEAD still 9ee60aa.
Blockers: none.

### 2026-12-22 — HITL verification
The owner checked in game: tracktest names the drop's mob and GAH's kill count, item tooltips show one Codex line (bags, Album, Wardrobe, set page), and pieces from other sources show no luck. A real rare or boss set-piece drop hasn't happened yet. The owner chose to close on these checks plus the unit tests (`test-luck`, tracker, setpage, wardrobe), and to confirm the first real lucky drop later.
