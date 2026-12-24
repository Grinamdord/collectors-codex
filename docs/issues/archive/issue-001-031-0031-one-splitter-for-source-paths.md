# Issue #31: [P3] One splitter for source paths — Luck.lua, Here.lua, Calendar.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 031
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/31

## What
Source paths ("A > B > C") are split three ways: Luck.Parts, Here.Trim/LineNames, and the trim inside Calendar.SameZone.

## Suggestion
Use Luck.Parts from Here and Calendar (or move it to Zones.lua and use it from all three).

## Impact
Consistency: these decide which zone a piece comes from and must agree.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Pick the home for Parts (Luck.lua or Zones.lua)
- [x] Use it in Here.lua
- [x] Use it in Calendar.SameZone
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every caller change uses the helper the first item adds, so all items are coupled through that file. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
