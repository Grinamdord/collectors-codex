# Issue #60: Choose a hand within the budget

**Status:** closed
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 008
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/60

## What to build
Before a match, a page shows the opponent, the zone's rule and tiles, the player's cards and the points left. The player picks five cards worth 15 points or less, takes a suggested hand, or uses the last one again.

## Acceptance Criteria
- [x] A hand is five different cards within the budget; anything else can't start a match
- [x] The zone's rule and marked tiles show before choosing
- [x] One click fills in a suggested, legal hand
- [x] The last hand is remembered for the account
- [x] A remembered card that can no longer be used is left out, and the page says so
- [x] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #58

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-30 — Session start
Files explored: Cards.lua, CardTable.lua, CardMatch.lua, CardOpponent.lua, CardHelp.lua, CardRules.lua, People.lua, their tests, ADR-029, PRD-004 stories 20-23, the prototype's hand page
Decisions made: owner approved the plan. CardHand.lua is the page `hand` (no tab), opened from the Cards tab and by "Play again". The last hand is filled in when it opens; it is saved when a match starts, as set keys in setCards.hand, and checked against today's cards. The zone and tiles are set up once and stay until a match starts, so reopening the page gives no other zone. Match.CheckHand holds the rules of a hand, and Table.Start asks it again. Suggested hands count the zone; William's hand doesn't. Not delegated to Cortex: this project isn't in its allowed folders.
Blockers: none
Self-review (by hand): no findings. Pages drawn in a browser fit. Still to do: the owner tries it in the game.
The owner asked to close the issue after the in-game steps, 2026-12-31; no details were given. A card lost from the last hand is covered by tests; nobody has reported seeing it in the game.
