# Issue #68: Opponents for levels 31-50

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 016
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/68

## What to build
14 more opponents for levels 31-50, about a third of them enemies who drop their card and at least two in each group of ten levels. Famous faces proposed: Jaina Proudmoore, Rexxar, Falstad Wildhammer and Vol'jin. The rest are lesser-known, shared fairly between Alliance, Horde and neutral. Each has lines, a playing style, a character card and a painting, or is a drop. The paintings may show danger and some magic.

**Needs the owner:** Choose the lesser-known NPCs, find all 14 in Forever, and approve the paintings (about 77 cents).

## Acceptance Criteria
- [ ] All 14 have been found in Forever, and their NPC numbers and places checked
- [ ] Alliance and Horde can each meet the same number, including the neutral ones
- [ ] At least four are drops
- [ ] Few drops are in dungeons and none in raids
- [ ] The simulator shows each group is harder than the one before, and none is close to unbeatable
- [ ] All 14 are painted, as grand as their level allows
- [ ] New hints lead to some of them
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has approved them

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #66

## Working Log
<!-- address-issue appends timestamped entries here -->
