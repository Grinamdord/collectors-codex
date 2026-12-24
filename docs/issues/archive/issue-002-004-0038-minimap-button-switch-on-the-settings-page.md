# Issue #38: PRD-002: Minimap-button switch on the Settings page

**Status:** closed
**Type:** AFK
**PRD:** [PRD-002](docs/prd/PRD-002-settings-page.md)
**PRD Issue #:** 004
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/38

## Acceptance Criteria
- [x] The minimap module's toggle becomes a set-shown / is-shown pair, and both the setting and `/codex minimap` use it; the slash command keeps printing its confirmation line
- [x] Minimap registers a "Show minimap button" on/off setting in the Interface group
- [x] Changing the checkbox hides or shows the button at once, without a `/reload`, and the choice is saved
- [x] Tests: test-minimap checks the setting is registered and that the button hides, shows and saves; test-core checks `/codex minimap` ends in the same setter; `node tests/run-all.js` passes
- [x] In game: the checkbox hides and shows the button, and the choice survives `/reload`

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-24 — run-prd agent
Plan: in `Minimap.lua`, replace `ns.ToggleMinimapButton` with a quiet `ns.SetMinimapShown(on)` (saves `db.minimap.hidden`,
shows/hides the button if it is built; `Create` already reads the saved choice at login) and `ns.IsMinimapShown()`, and
register `minimap.shown` (Interface, order 1, toggle, "Show minimap button") at load time, guarded on
`ns.RegisterSetting`. In `Core.lua`, `/codex minimap` keeps its `Need` check (on `ns.SetMinimapShown`), prints the old
confirmation line, then calls `ns.ChangeSetting("minimap.shown", not ns.IsMinimapShown())`. Tests: test-minimap checks the
registration and hide/show/save through `ns.ChangeSetting` (and setting before login takes effect when the button is
built); test-core proves `/codex minimap` ends in the registered setter and prints its line, any case or spacing.
Done: criteria 1-4 met, `node tests/run-all.js` 48 of 48. The in-game check (checkbox hides/shows, survives `/reload`)
is left for the owner.

In-game check (owner, 2026-12-24): passed. Unticking hid the minimap button at once, /codex minimap printed "minimap button shown." and brought it back with the box ticked, and the choice survived /reload. Merged to master by run-prd (634be9a; test-core listing-order line resolved to the combined order in bfd3d60).
