# Issue #22: [P2] One sanitiser for text received from other players — Card.lua, Records.lua, Community.lua, Season.lua

**Status:** closed
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 022
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/22

## What
Received text is cleaned four ways: `Card.lua:216` Shown (Plain + sub 64), `Records.lua:137` Shown (pipe swap + sub 64), `Community.Clean` (also collapses whitespace/newlines), and an inline fallback twice in Season.lua (198, 208). Card and Records do not strip newlines, though `Comms.Unescape` can yield "\n", so a received name can break a line on those pages.

## Suggestion
Add one `ns.SafeText(text, max)` (Community.Clean's rules: no pipes, no newlines, collapsed whitespace, capped length) and use it in all four files.

## Impact
Avoids bugs at the other-player boundary; one consistent rule.

## Checklist
- [x] Confirm test coverage exists for the affected functions/branches
- [x] If coverage is missing, add tests first and commit them before touching production code
- [x] Add `ns.SafeText` (Core.lua) with tests, including a newline case
- [x] Use it in Card.lua
- [x] Use it in Records.lua
- [x] Use it in Community.lua (Clean becomes a wrapper or goes)
- [x] Use it in Season.lua StandingFrom/FindFrom
- [x] Run `node tests/run-all.js` (and `--real`) after changes; there is no linter, the run checks globals
- [ ] Verify no regressions (`/reload` in game for changed files)

## Parallelization
None — every caller change uses the helper the first item adds, so all items are coupled through that file. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
