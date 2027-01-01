# Issue #0073: [P2] The low/high cost zone rule is written twice — CardMatch.lua

**Status:** closed
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 021
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/73

## What
The condition for zones that raise cheap cards (cost 1 or 2) or expensive ones (cost 4 or more) is written in `Match.Effects` (`CardMatch.lua`, line 301) and again in `Worth` (`CardOpponent.lua`, line 64), which rates cards for a suggested hand.

## Suggestion
Add one function to `CardMatch.lua`, for example `Match.CostBonus(zone, card)`, that returns 1 or 0. Use it in both places: `Effects` adds it, and `Worth` counts it four times, once for each side.

## Impact
If only one copy is changed, the suggested hand no longer suits the rule the match is played by.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add `Match.CostBonus` and use it in `Match.Effects`
- [x] Use it in `Worth` in `CardOpponent.lua`
- [x] Search for other copies of the same condition
- [x] Run this project's lint and test commands (per CLAUDE.md's Operational Commands section) after changes
- [x] Verify no regressions

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Closed
One test for suggested hands came first and passed on the old code; the check of the new function came with it.
