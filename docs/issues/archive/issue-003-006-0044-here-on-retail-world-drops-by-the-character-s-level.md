# Issue #44: PRD-003: Here on Retail: world drops by the character's level

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 006
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/44

## Acceptance Criteria
- [x] On Retail, Here lists zone-sourced sets and world-drop sets fitting the character's level
- [x] On Forever, Here is unchanged (zone sources plus the zone's level range)
- [x] Tests cover both games with a faked client

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: addon/CollectorsCodex/Here.lua (Lookup, Header, Rows, Refresh, zone events), Zones.lua (Range), Core.lua (ns.Game), Album.lua (SetLevel, REACH_MARGIN), tests/lua/test-here.lua, test-retail.lua, ADR-009, PRD-003
Decisions made: On master (owner's standing choice for PRD-003). CORTEX delegation skipped (project not in its ALLOWED_BASE_DIRS, as recorded in #42/#43). Owner approved the plan: 5 levels either side, and the character's level held to the zone's own scaling range. Built in Here.lua: RetailLevels (range and header line), ZoneScaling (C_Map.GetMapLevels, walking up parent maps below the continent; errors and secret values fall back to the character's level), CurrentLevels (Zones.Range on Forever), Header takes Retail's level line, PLAYER_LEVEL_UP refreshes the open page on Retail. Retail cities and dungeons list world drops too. Self-review: map calls were unguarded, now through Ask. Tests cover both games.
Blockers: none. C_Map.GetMapLevels is not yet checked in game on 12.x.
Closing note: the owner ran /close-issue 44 without reporting the in-game check. The criteria are ticked on tests with a faked client. Still to see in game: the zone range from C_Map.GetMapLevels in an old Retail zone, the level line fitting the window, and a level-up with the page open.
