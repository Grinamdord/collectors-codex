# Issue #29: [P3] Shared constants for the dot, dash and gold colour — page files

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 029
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/29

## What
DOT `" \194\183 "` is declared in 8 files (Album, Calendar, Card, CardView, Community, Here, Records, Season) and inline in Wardrobe and SetPage; DASH in Album and Here; the GOLD table `{1, 0.82, 0}` in 7 files (Card, CardView, Community, Here, SetPage, Toast, Wardrobe).

## Suggestion
Add `ns.C = { DOT, DASH, GOLD }` in Core.lua and use it. Leave `unpack`/`date` shims as they are (they exist for fengari vs Lua 5.1).

## Impact
Consistency.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add `ns.C` to Core.lua
- [x] Use it in each page file that declares DOT/DASH/GOLD
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every caller change uses the helper the first item adds, so all items are coupled through that file. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
