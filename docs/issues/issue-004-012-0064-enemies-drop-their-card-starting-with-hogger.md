# Issue #64: Enemies drop their card, starting with Hogger

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 012
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/64

## What to build
Defeating a listed enemy for the first time gives their character card, always and never by chance. The Codex shows it in its own small window, as it can't be an item in the loot window. How the defeat is noticed follows from the loot test in the card preview: looting the body, or a message about a kill.

**Needs the owner:** Run the loot test in Forever and send the result; then defeat Hogger and see the card.

## Acceptance Criteria
- [ ] The way a defeat is noticed is chosen from the loot test's result and written down as an ADR
- [ ] The first defeat gives the card, once per account
- [ ] No combat log is used, and hidden values are never read
- [ ] An enemy that isn't in the list does nothing
- [ ] It works when the enemy is defeated in a group, or the limits are written down
- [ ] The card messages setting also covers this window
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has won Hogger's card in the game

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #63

## Working Log
<!-- address-issue appends timestamped entries here -->
