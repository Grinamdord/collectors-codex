# Issue #35: PRD-002: Settings page with the set-size setting

**Status:** closed
**Type:** AFK
**PRD:** [PRD-002](docs/prd/PRD-002-settings-page.md)
**PRD Issue #:** 001
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/35

## Acceptance Criteria
- [x] Core offers a settings list: a module can register a setting (key, group, order, label, help line, on/off or number with limits, getter and setter); a duplicate key is refused; settings are listed by group (Sets, Community, Interface), then order, then label; a number is clamped to its limits and rounded to a whole step before its setter runs
- [x] The smallest named-set size (2–10) is registered as a setting, and `/codex setsize N` uses the same setter (saved, open page redrawn); `/codex setsize` with no number still prints the current size
- [x] A Settings page with no tab of its own draws every registered setting under its group heading, with its current value, label and help line; a number shows − and + buttons, each disabled at its limit; the set size notes that game sets are always included
- [x] Changing a value on the page calls the setter and redraws the page; a value changed from chat shows on the next draw
- [x] A Back button returns to the page Settings was opened from
- [x] A gear button in the title bar (tooltip "Settings") opens the page; if the Settings file didn't load, it prints the "didn't load; restart the game fully" line instead
- [x] Tests: the settings list and the set-size routing in test-core, and a new test-settings for the page against stand-in frames; `node tests/run-all.js` passes
- [x] In game, after a full client restart: the gear opens Settings, − and + change the set size, the Album shows the new set list, and the value survives `/reload`

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-24 — Session start
Branch: master, by the owner's choice (PRD-002 work is not on its own branch; closeout's `git diff master...HEAD` won't find the files).
Files explored: Core.lua (SetSize, slash handler, Need), Window.lua (title bar, RegisterPage, CurrentPage, noTab), SetPage.lua (back button, NewHideBox checkbox), Album.lua (set list keyed by minPieces, so a size change redraws), the .toc, tests/run-all.js (test-to-file map), tests/lua/harness.lua, test-core, test-window.
Decisions made: Core gained the settings list (ns.RegisterSetting, ns.Setting, ns.Settings, ns.ChangeSetting: clamps and rounds numbers, coerces toggles) and ns.Need. SetSize split: ns.SetMinPieces is the quiet shared setter; /codex setsize keeps its checks and chat line, then calls ns.ChangeSetting. New Settings.lua (noTab page, rows kept by key, - / + disabled at limits, back button, gear-as-toggle from Settings itself); Window gear (INV_Misc_Gear_01, tooltip, ns.Need). Harness Frame gained SetEnabled/IsEnabled. Self-review: limits normalized to numbers at registration (string limits would break comparisons). Tests: 48 of 48.
Blockers: none.
In-game check (owner, 2026-12-24): all 7 steps passed: gear and tooltip, page layout, + / − and their limits, Album set list, /codex setsize shown live, value kept over /reload, gear goes back.
