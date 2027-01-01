# Issue #67: Opponents for levels 11-30

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 015
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/67

## What to build
10 more opponents for levels 11-30, about a third of them enemies who drop their card and at least two in each group of ten levels. Famous faces proposed: Mathias Shaw, Mankrik, Magni Bronzebeard and Cairne Bloodhoof. The rest are lesser-known, shared fairly between Alliance, Horde and neutral. Each has lines, a playing style, a character card and a painting, or is a drop. The paintings stay modest.

**Needs the owner:** Choose the lesser-known NPCs, find all 10 in Forever, and approve the paintings (about 55 cents).

## Acceptance Criteria
- [x] All 10 have been found in Forever, and their NPC numbers and places checked
- [x] Alliance and Horde can each meet the same number, including the neutral ones
- [x] At least four are drops; proposed are Edwin VanCleef, Taragaman the Hungerer, Stitches and Archmage Arugal
- [x] Few drops are in dungeons and none in raids
- [x] The simulator shows each group is harder than the one before, and none is close to unbeatable
- [x] All 10 are painted, as grand as their level allows
- [x] New hints lead to some of them
- [x] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has approved them

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #66

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: CardNpcs.lua, CardRules.lua, CardMatch.lua (zones, effects), CardOpponent.lua, prototypes/card-games/npcs.js, the game's creature cache, and ATT's Forever data (db/Camelot) for NPC numbers and places. In the cache: 332 Master Mathias Shaw, 639 Edwin VanCleef, 2784 King Magni Bronzebeard. In ATT with a place: 3432 Mankrik, 3438 Kreenig Snarlsnout, 3057 Cairne Bloodhoof, 289 Abercrombie, 2216 Apothecary Lydon, 522 Mor'Ladim, 4275 Archmage Arugal. Stitches (412) only comes at the end of a quest chain
Decisions made: The owner approved the ten, the plan and the paintings (2026-12-31). Built: ten entries and four hint givers (Gryan Stoutmantle 234, Sergra Darkthorn 3338, Madame Eva 265, Dalar Dawnweaver 1938), ten abilities, the boards Duskwood and Hillsbrad Foothills, ten paintings ($0.55). Kreenig replaces Taragaman and Mor'Ladim replaces Stitches. Bitter Brew hits cards of cost 2 or more, as Lydon's board attracts cheap cards. The refusal of a famous one now says that a fight counts too, since levels 11-20 have only drops to beat first. Win rates of a player who thinks ahead, with Bronze cards up to level 30: famous ones 53% and 78% (1-10), 50% and 58% (11-20), about 46% and 43% (21-30); lesser-known ones 92-100% (1-10), 81% and 73% (21-30). A player who only counts flips nearly never beats the famous ones of 11-30. All tests pass, with the real-data pass
Blockers: None; the owner still has to look at it in the game
