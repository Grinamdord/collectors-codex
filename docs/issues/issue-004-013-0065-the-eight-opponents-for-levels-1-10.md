# Issue #65: The eight opponents for levels 1-10

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 013
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/65

## What to build
Eight opponents for levels 1-10, at least two of them enemies who drop their card. Both factions get the same number and a famous face. Proposed: Topper McNabb for the Alliance, Gamon for the Horde, and Hogger and Zalazane as drops. Each has lines, a playing style, a character card and a painting. A famous opponent plays only after the player has beaten a lesser-known one from the group.

**Needs the owner:** Choose the lesser-known NPCs, find all eight in Forever, and approve the paintings (about 44 cents).

## Acceptance Criteria
- [ ] All eight have been found in Forever, and their NPC numbers and places checked
- [ ] Each faction has a famous opponent, lesser-known ones and a drop near home
- [ ] A famous opponent refuses until a lesser-known one from the group is beaten
- [ ] At least one opponent per faction can be beaten with Bronze cards of levels 1-10; the simulator shows it
- [ ] At least one hint per faction leads to an opponent
- [ ] All eight are painted, plain and without magic
- [ ] Tests fail on an entry with a missing or bad field
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has approved the eight

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #64

## Working Log
<!-- address-issue appends timestamped entries here -->
