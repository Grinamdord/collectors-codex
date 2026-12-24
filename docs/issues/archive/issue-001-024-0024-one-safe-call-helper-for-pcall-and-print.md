# Issue #24: [P2] One safe-call helper for pcall-and-print — Tracker.lua, Records.lua, Comms.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 024
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/24

## What
The pcall-then-print-the-error pattern repeats in `Tracker.lua:186-195` and `:204-208`, `Records.lua:226-229`, `:267-270` and the login handler, and Comms' user hooks.

## Suggestion
Add `ns.Safe(label, fn, ...)` to Core.lua (pcall, print one prefixed error line, return the results) and use it at each site.

## Impact
Consistency: every error prints the same way.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add `ns.Safe` to Core.lua with a test in test-core.lua
- [x] Use it in Tracker.lua
- [x] Use it in Records.lua
- [x] Use it in Comms.lua user hooks
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every caller change uses the helper the first item adds, so all items are coupled through that file. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
