# Issue #25: [P2] Share the set header and piece-row fill between Wardrobe and the set page — Wardrobe.lua, SetPage.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 025
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/25

## What
Wardrobe FillDetails (`Wardrobe.lua:293-325`) and SetPage Refresh (`SetPage.lua:399-410`) both fill the header: name colour, edition colour for the grade, fill bar width and colour. Wardrobe FillPiece (`:167`) and SetPage FillRow (`:267`) both do the icon desaturate, alpha and owned colour.

## Suggestion
Export `SetPage.FillHeader(widgets, set, grade)` and `SetPage.FillPieceIcon(row, piece)` and call them from Wardrobe.

## Impact
Consistency: one set cannot look different on the two pages.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Export `SetPage.FillHeader` and `SetPage.FillPieceIcon` from SetPage.lua
- [x] Use them in Wardrobe.lua FillDetails and FillPiece
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
