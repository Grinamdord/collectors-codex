# Issue #58: Armour types, zone rules, marked tiles, sudden death and a rules page

**Status:** open
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 006
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/58

## What to build
The full rules of the PRD: cloth chains, leather wins ties, mail is stronger beside another of your cards, and plate shrugs off the first flip. Each zone has one rule and three marked tiles. A 5-5 result goes to sudden death. A short page explains the rules.

## Acceptance Criteria
- [x] Each armour type's rule works, and each has a test (done in #57)
- [x] A card gets +1 on a tile of its own armour type and -1 on another marked tile (done in #57)
- [ ] Each zone's rule works, and each has a test
- [x] All flips in one step use the numbers from before any of them (done in #57)
- [ ] At 5-5 there is sudden death; after two of those, the cheaper hand wins
- [x] Tile and neighbour effects show in the numbers, and the hover explains them (done in #57)
- [ ] A rules page can be opened from the Cards tab and from a match
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #57

## Working Log
<!-- address-issue appends timestamped entries here -->
