# Issue #57: Play a whole match against one easy opponent

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 005
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/57

## What to build
From the Cards tab, start a match against William Pestle and play it to the end. Both sides take turns placing five cards on a 3 by 3 board. A placed card flips a neighbour whose touching side is lower. The hand is picked for the player for now. Pointing at a card shows the whole card, with its printed numbers, its numbers now and why they differ. The rules are a module without game calls.

**Needs the owner:** Play a match in Forever and approve the board, the hover and the pace.

## Acceptance Criteria
- [x] A match can be played from the first card to a result, against an opponent who makes legal moves
- [x] A card is placed by clicking it and then a tile
- [x] Before placing, the player sees which cards would flip
- [x] Pointing at any card on the board shows the whole card, its printed and current numbers, and why they differ
- [x] Raised numbers are gold and lowered ones red
- [x] A short log says what happened in each turn
- [x] The most cards wins, counting the one left in hand
- [x] The rules are tested without the game, and a test plays a match to its end through the window
- [x] `node tests/run-all.js` passes, with new tests for this behaviour
- [x] The owner has played a match in the game and approved it

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #54

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-30 — Session start
Files explored: Cards.lua, CardRules.lua, Window.lua (pages, noTab), the prototype's grid-engine.js, npcs.js and grid.js; the scope of #58 to #63.
Decisions made: the four armour rules and the marked tiles moved here from #58 (owner agreed), as cards already print the rules and nothing else would change a number. 5-5 is a draw until #58. CardMatch.lua (rules), CardOpponent.lua (easy opponent, hand picking), CardTable.lua (page `match`, no tab); a button on the Cards tab starts or continues a match. William Pestle plays five Bronze level 1-10 cloth cards with a painted person. A match lives in memory until /reload; giving up, combat and saving are #61. Not delegated to Cortex: this project isn't in its allowed folders.
Blockers: none
Tuning: he first beat a player who only counts flips; now such a player wins about 46% and loses 35%, and one who thinks an answer ahead wins about 9 in 10.
Self-review (by hand): fixed a doubled word in the message for a missing file. Pages drawn in a browser from the addon's own calls: everything fits. Still to do: the owner plays a match.
The owner approved it by asking to close the issue after the in-game steps, 2026-12-30; no details were given. Plate's rule is covered by tests only.
