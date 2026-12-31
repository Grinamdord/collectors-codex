# Issue #58: Armour types, zone rules, marked tiles, sudden death and a rules page

**Status:** closed
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 006
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/58

## What to build
The full rules of the PRD: cloth chains, leather wins ties, mail is stronger beside another of your cards, and plate shrugs off the first flip. Each zone has one rule and three marked tiles. A 5-5 result goes to sudden death. A short page explains the rules.

## Acceptance Criteria
- [x] Each armour type's rule works, and each has a test (done in #57)
- [x] A card gets +1 on a tile of its own armour type and -1 on another marked tile (done in #57)
- [x] Each zone's rule works, and each has a test
- [x] All flips in one step use the numbers from before any of them (done in #57)
- [x] At 5-5 there is sudden death; after two of those, the cheaper hand wins
- [x] Tile and neighbour effects show in the numbers, and the hover explains them (done in #57)
- [x] A rules page can be opened from the Cards tab and from a match
- [x] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #57

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-30 — Session start
Files explored: CardMatch.lua, CardOpponent.lua, CardTable.lua, Cards.lua, CardRules.lua, their tests, prototypes/card-games/grid-engine.js (the six zones and sudden death), PRD-004
Decisions made: owner approved the plan. The six zones and rules of the prototype; a match gets a random zone until opponents have their own (#62), and the zone's armour type, not the opponent's, marks two tiles. Sudden death keeps zone and tiles, the other side starts; after two, the hand that cost less at the start wins, equal costs draw. Rules page CardHelp.lua prints the rules' own texts. The log shows three lines (was five) to make room for the zone. Not delegated to Cortex: this project isn't in its allowed folders.
Blockers: none
Self-review (by hand): the tests found that the opponent still "thought" about a move at 5-5; fixed. Pages drawn in a browser fit. All 69 tests passed with --real.
Measured, a player who only counts flips, 300 matches a zone: wins 54% Elwynn, 65% Westfall, 62% Barrens, 47% Winterspring, 72% Stranglethorn, 62% Burning Steppes. Sudden death in about 1 of 5 matches, the cheaper hand decides 1-2%. Still to do: the owner tries it in the game.
The owner asked to close the issue after the in-game steps, 2026-12-30; no details were given. Sudden death and the cheaper-hand result are covered by tests; nobody has reported seeing them in the game.
