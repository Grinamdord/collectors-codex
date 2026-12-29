# Issue #41: PRD-003: Levels up to the game's max level

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 003
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/41

## Acceptance Criteria
- [x] A piece's level is clamped to the game's max level, not 60
- [x] The Album's level groups run in 10s up to the max level
- [x] Tests cover a Retail max level (groups past 60, a level-80 piece kept at 80) and Forever's unchanged groups
- [x] The `--real` check still matches GAH's web/sets.js on Forever

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: SetCatalogue.lua (PieceLevel), Zones.lua (RANGES, ForRange), Album.lua (OPTIONS.level, RangeText, GroupOf, Filter, ZoneLine, sidebar, Settings), Window.lua (size), tests/lua/test-album.lua, test-zones.lua, test-setcatalogue.lua, tests/real-sets.js, GAH web/sets.js (read only: its 60 clamp).
Decisions made: Stayed on master (owner's choice for PRD-003). Album zone line hidden on Retail, the Within reach line too (owner: "Hide it on Retail"). Built: Zones.Ranges() replaces the fixed Zones.RANGES: 10-level ranges up to ns.Game.MaxLevel(), the last one possibly short. PieceLevel caps a guessed level at the max level (60 on Forever = sets.js, so --real still matches); a required level is untouched. Album.OPTIONS.level is built at load from Ranges() (8 choices on Forever, 11 on Retail at 90; the sidebar fits). Filter passes its ranges to GroupOf so they aren't rebuilt per set. real-sets.js uses Ranges(). Tests: test-zones (Forever 6 ranges; Retail 90 = 9 ranges; max 85 ends 81-85), test-setcatalogue (Forever cap 60; Retail cap 90, a guessed 65 kept, required 80 kept), test-album (Forever 8 choices; fresh Retail Album: 11 choices, level 75 in 71-80, no zone line). Tests 49/49.
Self-review (manual; code-review/verify not model-invocable): one tidy-up (zone line built ranges twice), otherwise no findings.
Blockers: none
HITL: owner checked Forever (six ranges to 51–60, zone line still shown) and Retail (ranges to 81–90, no zone line, high-level sets in 61–90 groups) — all passed.
