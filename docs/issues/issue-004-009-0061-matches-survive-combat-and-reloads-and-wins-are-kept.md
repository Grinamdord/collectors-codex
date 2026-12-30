# Issue #61: Matches survive combat and reloads, and wins are kept

**Status:** open
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 009
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/61

## What to build
The match closes by itself when combat starts and can be continued afterwards, also after a reload. The player can give up, which counts as a loss. Wins and losses against each opponent are saved for the whole account.

## Acceptance Criteria
- [ ] Combat closes the match window, and the match can be continued afterwards
- [ ] A match in progress survives a reload
- [ ] A damaged saved match is dropped without an error
- [ ] Giving up asks first and counts as a loss
- [ ] Wins and losses per opponent are saved for the account and shown
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #57

## Working Log
<!-- address-issue appends timestamped entries here -->
