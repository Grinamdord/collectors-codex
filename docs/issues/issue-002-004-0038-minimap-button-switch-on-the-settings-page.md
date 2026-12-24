# Issue #38: PRD-002: Minimap-button switch on the Settings page

**Status:** open
**Type:** AFK
**PRD:** [PRD-002](docs/prd/PRD-002-settings-page.md)
**PRD Issue #:** 004
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/38

## Acceptance Criteria
- [ ] The minimap module's toggle becomes a set-shown / is-shown pair, and both the setting and `/codex minimap` use it; the slash command keeps printing its confirmation line
- [ ] Minimap registers a "Show minimap button" on/off setting in the Interface group
- [ ] Changing the checkbox hides or shows the button at once, without a `/reload`, and the choice is saved
- [ ] Tests: test-minimap checks the setting is registered and that the button hides, shows and saves; test-core checks `/codex minimap` ends in the same setter; `node tests/run-all.js` passes
- [ ] In game: the checkbox hides and shows the button, and the choice survives `/reload`

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
