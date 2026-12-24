# Issue #23: [P2] Move SendAll into Comms — Community.lua, Season.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 023
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/23

## What
`Community.lua:161` and `Season.lua:262` each have a local SendAll looping fields into Comms sends; only Community's returns sent/total.

## Suggestion
Add `Comms.SendAll(kind, fields)` returning sent, total (Community's version) and call it from both.

## Impact
Maintainability: sending belongs to Comms.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add `Comms.SendAll` to Comms.lua with a test in test-comms.lua
- [x] Use it in Community.lua
- [x] Use it in Season.lua
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every caller change uses the helper the first item adds, so all items are coupled through that file. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
