# Issue #62: Ask an NPC to play, get hints, and replay the ones you found

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 010
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/62

## What to build
The player targets an NPC and asks, with a button and a chat command. One who plays answers in character and offers a match. Some others hint at who does play. Everyone else gives a short no. Found opponents and hints are kept on the Cards tab, and a found opponent can be replayed anywhere.

**Needs the owner:** Ask NPCs in Forever: one who plays, one with a hint, and one who isn't in the list.

## Acceptance Criteria
- [ ] Asking a targeted NPC gives one of three answers: a match, a hint or a short no
- [ ] NPCs are recognised by number, never by name
- [ ] A hidden or missing target ID is handled, and the player is told
- [ ] Asking in combat does nothing but say so
- [ ] Found opponents and hints are saved for the account and shown on the Cards tab
- [ ] Opponents not yet found aren't shown
- [ ] Every hint leads to an opponent or an enemy in the list; a test checks this
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has asked all three kinds of NPC in the game

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #59
- #61

## Working Log
<!-- address-issue appends timestamped entries here -->
