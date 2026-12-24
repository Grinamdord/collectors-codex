# Issue #30: [P3] Shared small helpers: combat check, server clock, key count, class-coloured name — several files

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 030
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/30

## What
InCombat() is written in `Toast.lua:250` and `Tracker.lua:134`; the server clock in Community.Now and Season.Clock (and Season.Now's fallback copies Calendar.Now's); key counting in Card.CountKeys, Season.Count, Comms.Count and inline in Records; the class-coloured name `"|cff"..colour..name.."|r"` in Roster.Cells, Card.FillAlts and Here.BringText.

## Suggestion
Add `ns.InCombat`, `ns.ServerNow`, `ns.Count` and `ns.ClassName(name, colour)` to Core.lua and use them.

## Impact
Maintainability.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add the four helpers to Core.lua with tests
- [x] Use InCombat in Toast.lua and Tracker.lua
- [x] Use ServerNow in Community.lua, Season.lua, Calendar.lua
- [x] Use Count in Card.lua, Season.lua, Comms.lua, Records.lua
- [x] Use ClassName in Roster.lua, Card.lua, Here.lua
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every caller change uses the helper the first item adds, so all items are coupled through that file. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
