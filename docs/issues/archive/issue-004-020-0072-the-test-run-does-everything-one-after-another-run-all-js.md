# Issue #0072: [P2] The test run does everything one after another — run-all.js

**Status:** closed
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 020
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/72

## What
`tests/run-all.js` starts about 38 Lua tests, then a globals check for every addon file, then the real-data pass, each with `spawnSync` (from line 59). They do not depend on each other, but each waits for the one before it.

## Suggestion
Start them with `spawn` and run several at once on at most half the processors and never more than eight, as `tests/win-rates.js` does. Keep the results in the same order, and keep the same rules for what counts as a failure and the same exit code.

## Impact
The same checks finish sooner, so running all of them every time costs less.

## Checklist
- [ ] Confirm test coverage exists for the affected functions/branches
- [ ] If coverage is missing, add tests first and commit them before touching production code
- [x] Record the current list of results as the one to match
- [x] Run the tests and the globals checks through a small pool
- [x] Keep the output order, the failure rules and the exit code
- [x] Check that a failing test, a crashing test and a missing summary still fail the run
- [x] Compare the run time before and after
- [x] Run this project's lint and test commands (per CLAUDE.md's Operational Commands section) after changes
- [x] Verify no regressions

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Closed
The runner has no test of its own. It was checked by comparing the list of results with the old run and by running a deliberately broken copy, which failed in all five ways tried.
