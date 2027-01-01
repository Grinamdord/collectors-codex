# Issue #65: The eight opponents for levels 1-10

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 013
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/65

## What to build
Eight opponents for levels 1-10, at least two of them enemies who drop their card. Both factions get the same number and a famous face. Proposed: Topper McNabb for the Alliance, Gamon for the Horde, and Hogger and Zalazane as drops. Each has lines, a playing style, a character card and a painting. A famous opponent plays only after the player has beaten a lesser-known one from the group.

**Needs the owner:** Choose the lesser-known NPCs, find all eight in Forever, and approve the paintings (about 44 cents).

## Acceptance Criteria
- [ ] All eight have been found in Forever, and their NPC numbers and places checked
- [x] Each faction has a famous opponent, lesser-known ones and a drop near home
- [x] A famous opponent refuses until a lesser-known one from the group is beaten
- [x] At least one opponent per faction can be beaten with Bronze cards of levels 1-10; the simulator shows it
- [x] At least one hint per faction leads to an opponent
- [x] All eight are painted, plain and without magic
- [x] Tests fail on an entry with a missing or bad field
- [x] `node tests/run-all.js` passes, with new tests for this behaviour
- [x] The owner has approved the eight

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #64

## Working Log
<!-- address-issue appends timestamped entries here -->
### 2026-12-31 — Session start
Files explored: CardNpcs, CardOpponent, CardMatch, CardRules, CardTable, CardHand, CardDrop, win-rates, test-cardnpcs, prototypes/card-games/npcs.js, prototypes/card-art. NPC numbers: Forever's own creature cache (_forever_/Cache/WDB/enUS/creaturecache.wdb) pairs numbers with names and has Topper McNabb 1402, Gamon 6466, Hogger 448, Marleth Barleybrew 1375, Cook Torka 3191, Mrs. Winters 2134; Zalazane isn't in it, but ATT's Forever data has 3205 as the target of quest 826
Decisions made: The owner approved the eight, their abilities and the six paintings (2026-12-31). A defeated Hogger or Zalazane counts as beating a lesser-known one. Built: entries with `group`, `famous`, `refuse` and `board`; six abilities (Bitter Rivals, Spare Change, Seasoning, Closing Time, Hex, Gets Back Up); boards Durotar, Dun Morogh and Tirisfal Glades at the end of CardMatch.ZONES (saved by number); six hints; "Them/They" in place of "He" on the match page; "Character cards" moved to the left column of the rules page. A refusing famous opponent is listed with a grey Play button and the reason.
Tuned after measuring: Gamon 4,3,4,3 with 5 points and one hand tried (4,4,4,4 with 6 points won all 48 matches); Mrs. Winters 3,3,3,3.
A new player (Bronze, levels 1-10) wins: Pestle 50%, Marleth 69%, Torka 67%, Winters 40%, Topper 17%, Gamon 5% (48 to 60 matches each). One who thinks ahead, with all painted sets, wins 67% against Topper and 71% against Gamon (24 matches each, Gamon before tuning).
CORTEX delegation skipped: project not in ALLOWED_BASE_DIRS. All files direct.
Self-review: by hand, with four pages drawn; full test run and --real pass.
Blockers: The owner must ask or defeat the six new ones in the game. Zalazane (3205) isn't in the game's own cache yet
In-game check: not done; the owner was playing and chose to go on without it (2026-12-31). The game's own cache confirms the numbers and names of seven of the eight and of all new hint givers but Master Gadrin (3188). Verify later: Zalazane (3205) and Gadrin, every place, asking the new ones, a famous one refusing, and a match against a new opponent. Gamon stays at about 5% for a new player unless the owner says otherwise.
