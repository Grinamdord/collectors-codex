# Issue #59: Harder opponents that don't slow the game, and a win-rate check

**Status:** closed
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 007
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/59

## What to build
Opponents have a budget, a favourite armour type and a difficulty. An easy one looks at its own move, a hard one also at replies. The thinking is spread over frames so the game stays smooth. A simulator, run by hand, reports how often each opponent is beaten.

## Acceptance Criteria
- [x] An opponent's hand is always legal and within its budget
- [x] A hard opponent takes a win that is there
- [x] The spread-out search gives the same move as an unbroken one
- [x] The search stops when the match is closed
- [x] The simulator prints a win rate for each opponent
- [x] An opponent's hand never gives the player a card
- [x] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): Difficulty and the spread-out search
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): The simulator

## Blocked by
- #58

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: addon/CollectorsCodex/CardOpponent.lua, CardMatch.lua, CardTable.lua, CardHand.lua, Album.lua (spread-out build), tests/lua/test-cardmatch.lua, test-cardtable.lua, run-all.js, prototypes/page-shots/win-rate.lua, prototypes/card-games/
Decisions made:
- Built: `hard` per opponent and an alpha-beta search in CardOpponent.lua (own move and the reply; to the end with 5 or fewer empty tiles); 4 ms per frame inside the 1.2 s pause in CardTable.lua.
- Closing or leaving the page stops the search and his card doesn't land; reopening starts his turn again. This changes #61's behaviour (approved by the owner).
- Album's pause helper moved to Core (`ns.Clock`, `ns.PauseFor`), shared by both.
- Simulator: `node tests/win-rates.js [matches]`. Trial hard opponents exist only there. No plate until #55.
- Win rates, 60 matches each (new player / counts flips / thinks ahead): Pestle 67/67/100%, hard cloth 13/12/85%, hard leather 10/12/67%, hard mail 22/27/85%.
- Self-review: one unstable check of the new tests fixed; 71 of 71 passed with --real.
- CORTEX delegation skipped: project not in ALLOWED_BASE_DIRS. All files direct.
- In game (owner's match against a temporarily hard Pestle): 1 to 21 ms of thinking a turn, longest frame 6.6 ms. Temporary lines removed again.
Blockers: none
