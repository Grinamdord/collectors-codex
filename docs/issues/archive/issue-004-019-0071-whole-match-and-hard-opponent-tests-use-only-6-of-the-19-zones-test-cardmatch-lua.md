# Issue #0071: [P2] Whole-match and hard-opponent tests use only 6 of the 19 zones — test-cardmatch.lua

**Status:** closed
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 019
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/71

## What
`tests/lua/test-cardmatch.lua` plays its whole matches in `M.ZONES[g % 6 + 1]` (line 547), and the hard-opponent tests stop at zone 6 as well (lines 587 and 611). The list has grown to 19 zones since.

## Suggestion
Use the length of the zone list (`#M.ZONES`), as the save and load test at line 669 already does. Choose the number of matches so that every zone gets a turn, and correct the comment "ten in each zone". Keep the run time reasonable.

## Impact
The newer zone rules (edge, middle row, marked tiles counting double, high cost, changed sides) miss these broader tests.

## Checklist
- [x] Use every zone in the whole-match test
- [x] Use every zone in the best-move test near the end of a match
- [x] Cover the newer zone rules in the paused-search test
- [x] Correct the comment about matches per zone
- [x] Compare the run time of the file before and after
- [x] Run this project's lint and test commands (per CLAUDE.md's Operational Commands section) after changes
- [x] Verify no regressions

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Closed
The file takes 31 seconds instead of 28.
