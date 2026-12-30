# Issue #47: PRD-003: Community data kept per realm on Retail

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 009
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/47

## Acceptance Criteria
- [x] Game info gives a realm key that is the same for every realm in a connected-realm group
- [x] On Retail, records, seasons and own points, hunts, the roster, the Hall of Fame and the streak are kept under the realm key
- [x] Tests show two realms' data never mixes, and two realms in one group share data
- [x] Forever's saved data and behaviour are unchanged

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: Core.lua (ns.Game, InitDB, the game report), Records.lua, Season.lua, Community.lua, Calendar.lua,
CardView.lua, Comms.lua, Grades.lua, Roster.lua, tests/lua/ (harness, test-core, test-retail, test-records, test-season)
Findings: every community table is reached through one accessor per file (Records.DB, Season.DB, Community.DB,
Calendar.DB, CardView's Saved). The wiki lists GetAutoCompleteRealms as moved to C_AutoComplete in 12.0.5, and says
realm names may be missing before PLAYER_LOGIN.
Decisions made:
- Worked on master (owner's choice), like #39-#46.
- ns.Game.RealmKey() is the lowest name of the connected-realm list plus the own realm; nil on Forever and before login.
- ns.RealmDB() is the saved data itself on Forever and db.realms[key] on Retail; with no key, a table that isn't saved.
  Records, Season (points, standings, Hall), Community (hunts), Calendar (streak) and CardView (saved cards) use it.
- "The roster" is the saved cards of other collectors (owner approved): nothing else about them is saved.
- Grades, luck, the community on/off choice and "hide my card" stay account-wide.
- /codex gameinfo names the realm key and the group on Retail, to check it in game while the community is off.
- If Blizzard changes a group's connections, its key can change and that group starts with fresh data (no migration).
Self-review: removed a GetRealmName fallback that could give the wrong key before login. Tests: test-realmdata.lua
(new). CORTEX delegation skipped (project not in its allowed folders); every file written directly.
Blockers: none

### 2026-12-29 — Closed
Still open: the in-game check of the "Realm key" line in /codex gameinfo on a real Retail client, before #48.
