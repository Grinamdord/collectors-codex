# Issue #28: [P3] Fix stale comments about the set minimum and Redraw — SetCatalogue.lua, Wardrobe.lua, test-setcatalogue.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 028
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/28

## What
`SetCatalogue.lua:7` says "(a setting, default 4)" and `:386` "sets of 4+ named pieces" (default is 3 since #16). `Wardrobe.lua:80` Redraw comment mentions a `filterOnly` parameter; the signature is `(frame, toTop)`. `test-setcatalogue.lua:41` and `:86` say "default minimum of 4" though that build passes minPieces = 4 explicitly.

## Suggestion
Correct the wording in each place.

## Impact
Avoids misleading the next reader.

## Checklist
- [x] Fix SetCatalogue.lua lines 7 and 386
- [x] Fix the Wardrobe.lua:80 comment
- [x] Fix test-setcatalogue.lua lines 41 and 86
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): Fix SetCatalogue.lua lines 7 and 386
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): Fix the Wardrobe.lua:80 comment
- **Batch 3** (own worktree/sub-agent; do these in order if more than one is listed): Fix test-setcatalogue.lua lines 41 and 86

## Working Log
<!-- address-issue appends timestamped entries here -->
