# Issue #0070: [P2] The win-rate measurement lets the player start every match — win-rates.lua

**Status:** closed
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 018
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/70

## What
`tests/lua/win-rates.lua` (line 82) changes the starting side only after every zone has had a turn: `math.floor((g - 1) / #M.ZONES) % 2 + 1`. `tests/win-rates.js` (line 13) gives each process 12 matches, which was every zone with either side starting when there were 6 zones. There are 19 now, so the player starts every match, while the game picks the starter at random. For the same reason the trial opponents, which have no zone of their own, never meet the last 7 zones.

## Suggestion
Switch the starting side every match, `first = (g - 1) % 2 + 1`. Give each job a different starting point in the zone list, so the trial opponents meet all zones over a whole run. Correct the comments in both files, then measure the opponents again.

## Impact
Opponents' strength is chosen by these numbers. A short comparison of six opponents showed no clear difference (the player won 17 of 116 matches when starting and 15 of 124 when not), so no opponent is known to need a change, but the earlier rates are only rough.

## Checklist
- [x] Alternate the starting side by match, whatever the number of zones
- [x] Spread the zones over the jobs for opponents without a zone of their own
- [x] Correct the comments in both files
- [x] Check that both sides start equally often in a job
- [x] Measure the opponents again and report any that no longer fit their level group
- [x] Run this project's lint and test commands (per CLAUDE.md's Operational Commands section) after changes
- [x] Verify no regressions

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Closed
All 34 opponents measured again (36 to 60 matches each); the rates are in the GitHub issue. None was changed. Watch Bolvar (5 wins in 48) and Jaina (12 in 48).
