# Issue #61: Matches survive combat and reloads, and wins are kept

**Status:** closed
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 009
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/61

## What to build
The match closes by itself when combat starts and can be continued afterwards, also after a reload. The player can give up, which counts as a loss. Wins and losses against each opponent are saved for the whole account.

## Acceptance Criteria
- [x] Combat closes the match window, and the match can be continued afterwards
- [x] A match in progress survives a reload
- [x] A damaged saved match is dropped without an error
- [x] Giving up asks first and counts as a loss
- [x] Wins and losses per opponent are saved for the account and shown
- [x] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #57

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: CardMatch.lua, CardTable.lua, CardHand.lua, Cards.lua, CardOpponent.lua, Window.lua, Core.lua, Album.lua, test-cardtable.lua, harness.lua, PRD-004, ADR-029, ADR-032
Decisions made: owner approved the plan. The save is the start of the match (opponent id, zone, tiles, first side, both hands as set key, edition and grade) plus the moves; loading plays them again through CardMatch.Place, so a damaged save shows as an illegal move and is dropped with one chat line, not counted as a loss. It waits while the sets are being built. Cards keep the edition they had at the start. Combat closes the window only when the match page is on it, and it isn't reopened. Give up asks on its own button. Results are in setCards.results by opponent id ("pestle"), a draw counts as neither. A new match can't replace one in progress. Not delegated to Cortex: this project isn't in its allowed folders.
Blockers: none
Self-review (by hand): no bugs found in the addon. An older test in test-cardtable.lua failed about 1 run in 9 (his first card on tile 9 of a hand-built board); fixed. Still to do: the owner tries combat and a reload in the game.
The owner asked to close the issue after the in-game steps, 2026-12-31; no details were given. Combat, a real reload and the look of the page are covered by tests only; nobody has reported seeing them in the game.
