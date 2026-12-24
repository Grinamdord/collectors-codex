# Issue #33: [P3] Small inconsistencies in the Album group name and the Here slot name — Album.lua, Here.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 033
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/33

## What
`Album.GroupName` (line 39) types a literal en dash because DASH is declared later (line 42); it could reuse RangeText. Here.Missing's slot-name fallback copies SetPage.SlotName.

## Suggestion
Make GroupName use RangeText (or move DASH up); have Here.Missing call SetPage.SlotName.

## Impact
Consistency.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Album.lua: GroupName uses RangeText/DASH
- [x] Here.lua: Missing uses SetPage.SlotName
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): Album.lua: GroupName uses RangeText/DASH
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): Here.lua: Missing uses SetPage.SlotName

## Working Log
<!-- address-issue appends timestamped entries here -->
