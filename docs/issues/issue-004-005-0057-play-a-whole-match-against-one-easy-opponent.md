# Issue #57: Play a whole match against one easy opponent

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 005
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/57

## What to build
From the Cards tab, start a match against William Pestle and play it to the end. Both sides take turns placing five cards on a 3 by 3 board. A placed card flips a neighbour whose touching side is lower. The hand is picked for the player for now. Pointing at a card shows the whole card, with its printed numbers, its numbers now and why they differ. The rules are a module without game calls.

**Needs the owner:** Play a match in Forever and approve the board, the hover and the pace.

## Acceptance Criteria
- [ ] A match can be played from the first card to a result, against an opponent who makes legal moves
- [ ] A card is placed by clicking it and then a tile
- [ ] Before placing, the player sees which cards would flip
- [ ] Pointing at any card on the board shows the whole card, its printed and current numbers, and why they differ
- [ ] Raised numbers are gold and lowered ones red
- [ ] A short log says what happened in each turn
- [ ] The most cards wins, counting the one left in hand
- [ ] The rules are tested without the game, and a test plays a match to its end through the window
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has played a match in the game and approved it

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #54

## Working Log
<!-- address-issue appends timestamped entries here -->
