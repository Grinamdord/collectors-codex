# Issue #60: Choose a hand within the budget

**Status:** open
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 008
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/60

## What to build
Before a match, a page shows the opponent, the zone's rule and tiles, the player's cards and the points left. The player picks five cards worth 15 points or less, takes a suggested hand, or uses the last one again.

## Acceptance Criteria
- [ ] A hand is five different cards within the budget; anything else can't start a match
- [ ] The zone's rule and marked tiles show before choosing
- [ ] One click fills in a suggested, legal hand
- [ ] The last hand is remembered for the account
- [ ] A remembered card that can no longer be used is left out, and the page says so
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #58

## Working Log
<!-- address-issue appends timestamped entries here -->
