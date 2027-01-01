# Issue #68: Opponents for levels 31-50

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 016
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/68

## What to build
14 more opponents for levels 31-50, about a third of them enemies who drop their card and at least two in each group of ten levels. Famous faces proposed: Jaina Proudmoore, Rexxar, Falstad Wildhammer and Vol'jin. The rest are lesser-known, shared fairly between Alliance, Horde and neutral. Each has lines, a playing style, a character card and a painting, or is a drop. The paintings may show danger and some magic.

**Needs the owner:** Choose the lesser-known NPCs, find all 14 in Forever, and approve the paintings (about 77 cents).

## Acceptance Criteria
- [x] All 14 have been found in Forever, and their NPC numbers and places checked
- [x] Alliance and Horde can each meet the same number, including the neutral ones
- [x] At least four are drops
- [x] Few drops are in dungeons and none in raids
- [x] The simulator shows each group is harder than the one before, and none is close to unbeatable
- [x] All 14 are painted, as grand as their level allows
- [x] New hints lead to some of them
- [x] `node tests/run-all.js` passes, with new tests for this behaviour
- [x] The owner has approved them

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #66

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: ATT's Forever data, and the Spoken Quests addon's table of Forever's NPC names (npc_name_lookups.lua). Names and numbers agree for 4968 Jaina, 10182 Rexxar, 5635 Falstad, 10540 Vol'jin, 715 Hemet, 2496 Baron Revilgaz, 7564 Noggenfogger, 3936 Shandris, 8115 Uzer'i, and the hint givers 717 Ajeck Rouack, 773 Krazek, 7884 Fraggar, 7776 Talo Thornhoof. Enemies known by their quests, loot or places: 731 Bangalash, 1559 Mukla, 7995 Hexx, 7267 Ukorz, 3977 Whitemane
Decisions made: The owner approved the 14, the plan and the paintings from January's budget (2026-12-31). Built: 14 entries, four hint givers, 14 abilities, five boards (Dustwallow Marsh, Desolace, Feralas, Tanaris, The Hinterlands), zones with one rule share a line on the rules page. Win rates of a player who thinks ahead, with Bronze cards up to level 30: Jaina 43%, Rexxar 43%, Falstad 33%, Vol'jin 27%. Of one who counts flips: Hemet 43%, Revilgaz 42%, Shandris 38%, Uzer'i 42%, Noggenfogger 37%. All 14 are painted ($0.77; the owner allowed going over December's limit by $0.12). All tests pass, with the real-data pass
Blockers: None. The owner checked all steps in the game. Later: a first defeat of Whitemane, Mukla, Hexx and Ukorz, whose numbers come from quests, loot and places
