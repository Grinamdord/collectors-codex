# Issue #67: Opponents for levels 11-30

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 015
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/67

## What to build
10 more opponents for levels 11-30, about a third of them enemies who drop their card and at least two in each group of ten levels. Famous faces proposed: Mathias Shaw, Mankrik, Magni Bronzebeard and Cairne Bloodhoof. The rest are lesser-known, shared fairly between Alliance, Horde and neutral. Each has lines, a playing style, a character card and a painting, or is a drop. The paintings stay modest.

**Needs the owner:** Choose the lesser-known NPCs, find all 10 in Forever, and approve the paintings (about 55 cents).

## Acceptance Criteria
- [ ] All 10 have been found in Forever, and their NPC numbers and places checked
- [ ] Alliance and Horde can each meet the same number, including the neutral ones
- [ ] At least four are drops; proposed are Edwin VanCleef, Taragaman the Hungerer, Stitches and Archmage Arugal
- [ ] Few drops are in dungeons and none in raids
- [ ] The simulator shows each group is harder than the one before, and none is close to unbeatable
- [ ] All 10 are painted, as grand as their level allows
- [ ] New hints lead to some of them
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has approved them

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #66

## Working Log
<!-- address-issue appends timestamped entries here -->
