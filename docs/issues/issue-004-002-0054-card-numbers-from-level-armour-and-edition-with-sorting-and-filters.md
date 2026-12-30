# Issue #54: Card numbers from level, armour and edition, with sorting and filters

**Status:** open
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 002
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/54

## What to build
Each card shows its cost, its four side numbers and its armour type's rule, worked out as the PRD describes. The edition adds +1 to one side (Silver), two (Gold) or all four (Masterwork), and those numbers are marked. Cards can be filtered by armour type and sorted by cost, edition or name.

## Acceptance Criteria
- [ ] Cost is 1 point per 10 levels of the set, rounded up
- [ ] Numbers follow the PRD's formula and are the same on every client
- [ ] Bronze, Silver, Gold and Masterwork raise exactly 0, 1, 2 and 4 sides, and never the cost
- [ ] Raised numbers are marked on the card
- [ ] When a set's edition changes, its card changes without any action
- [ ] Filter by armour type; sort by cost, edition or name
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #53

## Working Log
<!-- address-issue appends timestamped entries here -->
