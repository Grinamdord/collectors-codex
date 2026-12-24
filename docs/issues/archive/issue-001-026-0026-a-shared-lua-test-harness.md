# Issue #26: [P2] A shared Lua test harness — tests/lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 026
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/26

## What
All 23 test files write their own check() and "N passed, M failed" summary; about 16 write their own fake frame (test-setpage and test-wardrobe almost identical); the Comms game stubs (C_ChatInfo, GetUnitName, JoinTemporaryChannel, GetChannelName, LeaveChannelByName, C_Timer, RunTimers) repeat in test-cardview, test-records, test-community and test-season; the two sets' item fixtures repeat in test-setpage, test-wardrobe and test-album. test-comms alone uses string.format and os.exit(1).

## Suggestion
Add `tests/lua/harness.lua` (check, Summary, FakeFrame, StubComms, shared fixtures). run.js sets a `TEST_DIR` global so tests can `dofile(TEST_DIR .. "/harness.lua")`. Move tests over one at a time; bring test-comms in line.

## Impact
Maintainability: a new stub or fixture is one edit, not up to 16.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add harness.lua and the TEST_DIR global in run.js
- [x] Move each test file to the harness (keep each test's own data where it differs)
- [x] Bring test-comms' summary in line
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
