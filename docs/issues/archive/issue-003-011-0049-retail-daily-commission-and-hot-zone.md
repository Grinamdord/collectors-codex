# Issue #49: PRD-003: Retail daily Commission and hot zone

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 011
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/49

## Acceptance Criteria
- [x] On Retail the Commission and hot zone pick from the Retail zone list
- [x] Each zone on the list has an expansion and a level range
- [x] Tests show the same realm key and date give the same picks
- [x] Forever's zone list and picks are unchanged

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: Calendar.lua (zone list, hash, picks), Core.lua (ns.Game.Daily, NOT_YET, RealmKey, /codex today),
Card.lua and Here.lua (the "Not on Retail yet" lines), Tracker.lua (the zone kept at loot time), tests/lua/
(test-calendar, test-core, test-retail, test-realmdata). Zone names and levels read from the Retail client's public
tables (wago.tools: AreaTable, UiMap, ContentTuning).
Decisions made:
- Owner's choices: zones that may need a questline first are left out; each realm key gets its own picks.
- Built: a frozen list of 92 Retail zones in Calendar.lua (name, expansion, levels), used when the game is Retail; the
  realm key goes before the date in the hashed text. Forever's list, hash text and pinned picks are unchanged.
- Also left out: Nagrand, Shadowmoon Valley, Isle of Quel'Danas (two zones share each name), Stranglethorn and Vashj'ir
  (sub-zones; the name the game gives isn't certain), starting zones, cities, PvP zones and tiny areas.
- The pages show the zone's expansion on Retail; /codex today also shows its levels.
- ns.Game.Daily and NOT_YET are gone. README and the CurseForge page change with the release (#50).
- Self-review (by hand): two over-long lines rewrapped, no other findings. All tests pass, --real included; dropping the
  realm key or one zone from the list makes test-retail.lua fail.
- Verified in game by the owner (2026-12-29): all checks passed.
- Verify later: a Commission completed on Retail, and two players on one realm with the same picks (#50).
- Work is on master, like PRD-003's other issues; no prd-003 branch exists.
Blockers: none
