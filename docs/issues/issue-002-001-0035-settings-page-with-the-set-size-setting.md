# Issue #35: PRD-002: Settings page with the set-size setting

**Status:** open
**Type:** AFK
**PRD:** [PRD-002](docs/prd/PRD-002-settings-page.md)
**PRD Issue #:** 001
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/35

## Acceptance Criteria
- [ ] Core offers a settings list: a module can register a setting (key, group, order, label, help line, on/off or number with limits, getter and setter); a duplicate key is refused; settings are listed by group (Sets, Community, Interface), then order, then label; a number is clamped to its limits and rounded to a whole step before its setter runs
- [ ] The smallest named-set size (2–10) is registered as a setting, and `/codex setsize N` uses the same setter (saved, open page redrawn); `/codex setsize` with no number still prints the current size
- [ ] A Settings page with no tab of its own draws every registered setting under its group heading, with its current value, label and help line; a number shows − and + buttons, each disabled at its limit; the set size notes that game sets are always included
- [ ] Changing a value on the page calls the setter and redraws the page; a value changed from chat shows on the next draw
- [ ] A Back button returns to the page Settings was opened from
- [ ] A gear button in the title bar (tooltip "Settings") opens the page; if the Settings file didn't load, it prints the "didn't load; restart the game fully" line instead
- [ ] Tests: the settings list and the set-size routing in test-core, and a new test-settings for the page against stand-in frames; `node tests/run-all.js` passes
- [ ] In game, after a full client restart: the gear opens Settings, − and + change the set size, the Album shows the new set list, and the value survives `/reload`

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
