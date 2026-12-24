# Issue #32: [P3] One minute ticker helper — Card.lua, Here.lua, Community.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 032
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/32

## What
The OnUpdate TODAY_TICK ticker is written in `Card.lua:380` and `Here.lua:308`, and Community has the same TICK.

## Suggestion
Add `ns.EveryMinute(frame, fn)` to Core.lua and use it in all three.

## Impact
Readability.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add `ns.EveryMinute` to Core.lua
- [x] Use it in Card.lua
- [x] Use it in Here.lua
- [x] Use it in Community.lua
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every caller change uses the helper the first item adds, so all items are coupled through that file. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
