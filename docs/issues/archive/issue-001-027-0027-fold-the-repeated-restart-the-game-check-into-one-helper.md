# Issue #27: [P3] Fold the repeated restart-the-game check into one helper — Core.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 027
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/27

## What
The "file didn't load; restart the game fully" guard repeats about 9 times in the slash handler and Toggle.

## Suggestion
Add `local function Need(mod, name)` that prints the message once and returns nil when the module is missing.

## Impact
Readability.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add Need() in Core.lua and use it at each guard
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
