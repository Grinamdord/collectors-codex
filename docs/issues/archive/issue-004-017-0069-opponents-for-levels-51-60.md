# Issue #69: Opponents for levels 51-60

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 017
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/69

## What to build
20 more opponents for levels 51-60, about a third of them enemies who drop their card and at least two in each group of ten levels. Famous faces proposed: Bolvar Fordragon, Tyrande Whisperwind, Thrall and Sylvanas Windrunner. The rest are lesser-known, shared fairly between Alliance, Horde and neutral. Each has lines, a playing style, a character card and a painting, or is a drop. These paintings are the grandest.

**Needs the owner:** Choose the lesser-known NPCs, find all 20 in Forever, and approve the paintings (about 1.10 dollars).

## Acceptance Criteria
- [ ] All 20 have been found in Forever, and their NPC numbers and places checked
- [x] Alliance and Horde can each meet the same number, including the neutral ones
- [x] At least six are drops
- [x] Few drops are in dungeons and none in raids
- [x] The simulator shows each group is harder than the one before, and none is close to unbeatable
- [x] All 20 are painted, as grand as their level allows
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
Files explored: CardNpcs.lua, CardRules.lua, CardMatch.lua, Zones.lua; numbers and places from AllTheThings, RareScanner, LoreForever and Spoken Quests as installed in Forever
Decisions made: the owner approved 13 card players, 7 drops, 20 new abilities, 3 boards (Teldrassil, Western and Eastern Plaguelands), 6 hint givers and 20 paintings. Built so far: rules, boards, list and tests. Nobody plays plate: its cheapest hand costs 22 points and was close to unbeatable. The rules page lost a line by shorter zone texts. All 20 are painted (1.10 dollars, over December's limit at the owner's word). Win rates: famous against a thinking player with sets to level 30 Bolvar 22%, Tyrande 20%, Thrall 28%, Sylvanas 27% (60 matches each; levels 41-50: 33 and 27%); lesser-known against a player who counts flips 25 to 38% (40 each, Magatha and Chromie included; levels 41-50: 37 to 42%)
Blockers: none; Saurfang's exact spot in Orgrimmar still has to be seen in game
Verification: the automated tests pass; the owner chose to close before checking in game. Still open: Saurfang's spot in Orgrimmar, the refusals, the hints, the matches, and the first defeats of the seven enemies.
