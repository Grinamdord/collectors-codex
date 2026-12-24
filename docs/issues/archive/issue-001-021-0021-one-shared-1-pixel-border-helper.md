# Issue #21: [P2] One shared 1-pixel border helper — Album.lua, Card.lua, Toast.lua, SetPage.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 021
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/21

## What
The same four-edge 1-pixel border is built four times: `Album.lua:349` Border (+ `:362` Paint), `Card.lua:300` Border, `Toast.lua:104` Border, and inline in `SetPage.lua:128` Panel.

## Suggestion
Add `ns.UI.Border(frame, layer)` and `ns.UI.Paint(edges, colour)` to Window.lua (loaded first by every page; an existing file, so no client restart), and call them from the four places.

## Impact
Maintainability: a border change is one edit instead of four.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add `ns.UI.Border`/`ns.UI.Paint` to Window.lua with a test in test-window.lua
- [x] Use them in Album.lua
- [x] Use them in Card.lua
- [x] Use them in Toast.lua
- [x] Use them in SetPage.lua Panel
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every caller change uses the helper the first item adds, so all items are coupled through that file. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
