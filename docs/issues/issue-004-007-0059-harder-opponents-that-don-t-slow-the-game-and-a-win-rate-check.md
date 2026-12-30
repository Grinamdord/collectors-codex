# Issue #59: Harder opponents that don't slow the game, and a win-rate check

**Status:** open
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 007
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/59

## What to build
Opponents have a budget, a favourite armour type and a difficulty. An easy one looks at its own move, a hard one also at replies. The thinking is spread over frames so the game stays smooth. A simulator, run by hand, reports how often each opponent is beaten.

## Acceptance Criteria
- [ ] An opponent's hand is always legal and within its budget
- [ ] A hard opponent takes a win that is there
- [ ] The spread-out search gives the same move as an unbroken one
- [ ] The search stops when the match is closed
- [ ] The simulator prints a win rate for each opponent
- [ ] An opponent's hand never gives the player a card
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): Difficulty and the spread-out search
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): The simulator

## Blocked by
- #58

## Working Log
<!-- address-issue appends timestamped entries here -->
