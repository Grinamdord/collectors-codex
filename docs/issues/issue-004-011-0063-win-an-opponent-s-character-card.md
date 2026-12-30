# Issue #63: Win an opponent's character card

**Status:** open
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 011
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/63

## What to build
The first win against an opponent gives their character card: a card with its own frame, painting and special ability. A hand can hold one. It is never a set card.

## Acceptance Criteria
- [ ] The first win against an opponent gives their card, once
- [ ] Character cards have their own frame and show the ability
- [ ] A hand can hold at most one character card
- [ ] Each ability works, and each has a test
- [ ] Character cards aren't affected by marked tiles
- [ ] No win ever gives a set card; a test checks this
- [ ] Won cards are saved for the account
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #60
- #62

## Working Log
<!-- address-issue appends timestamped entries here -->
