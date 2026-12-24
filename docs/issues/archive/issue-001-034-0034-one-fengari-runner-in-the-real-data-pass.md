# Issue #34: [P3] One fengari runner in the real-data pass — real-sets.js

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 034
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/34

## What
tests/real-sets.js repeats newstate, openlibs, fwd, dostring and the error check five times (lines 25-37, 68-84, 93-115, 127-150, 160-197).

## Suggestion
Add `function runLua(script)` returning the result string and use it in each block.

## Impact
Readability.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add runLua() to real-sets.js and use it in each block
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
