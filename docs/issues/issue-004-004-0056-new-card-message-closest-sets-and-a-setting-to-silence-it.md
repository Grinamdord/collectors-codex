# Issue #56: New card message, closest sets, and a setting to silence it

**Status:** open
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 004
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/56

## What to build
Finishing a set of five or more items says that it gave a new card. The Cards tab shows the sets closest to giving one. With fewer than five cards it also says how many are missing before the player can play. A setting turns the game's messages off.

## Acceptance Criteria
- [ ] Finishing a set that gives a card shows one message, once
- [ ] Cards from sets finished before this version show no flood of messages
- [ ] The tab lists the sets closest to giving a card
- [ ] With fewer than five cards the tab says how many are missing
- [ ] A setting turns the card messages off
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #53

## Working Log
<!-- address-issue appends timestamped entries here -->
