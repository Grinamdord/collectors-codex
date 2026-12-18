# Issue #5: PRD-001: Grade new pieces when obtained

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 005
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/5

## Acceptance Criteria

- [x] Obtaining a set piece from each source type gives a grade with the right source recorded.
- [x] Vendor buys never exceed the cap and never roll Masterwork.
- [x] A second copy rolls again; the better grade is kept, with the first and best dates.
- [x] A chat line shows the piece, its grade, band name and source.
- [x] Nothing is done in combat that could slow it; only allowed 12.x events are used (no CLEU).
- [x] Unit tests cover keep-the-better and the source rules; in-game check of each source type.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-17 — Session start
Files explored: PRD-001 (stories 15-17, 21, 49; "12.x API checks on Forever" obtain signals), Grades.lua (Roll, Keep, DB, SOURCES), Toast.lua (event frame, combat deferral pattern), Album.lua (Data cache, skipCheck), Core.lua (Print), tests/lua/test-toast.lua (stand-in frames, manual timers), tests/run-all.js.
Decisions made: (owner) "You receive item:" lines with no quest or vendor signal are skipped (only drop/quest/craft/vendor roll); the grade is rolled at the moment obtained but its chat line waits until combat ends (instances included).
Blockers: none.
Built (plan approved): Grades.Obtain (roll a copy, keep the better, return roll/record/old) and Grades.Better exposed; new Tracker.lua (patterns from the client's LOOT_ITEM_* strings, x3 forms first, positional %1$s handled; Parse; Classify: loot=drop, create=craft, item=quest/vendor when a signal is within 2 s, else skipped; signals pair one to one and expire after 10 s; "You receive item:" lines wait 1 s; ChatLine "[Item] 82 Superb (Drop)" / ", up from ..." / "rolled ..., kept ..."; grading and chat wait out combat with the obtain time kept; set pieces with a look from Album.Data(true) only; secret values ignored); /codex tracktest (session-only: any item prints its detected source, nothing saved); .toc loads Tracker.lua after Toast.lua. Also (owner, mid-session): Silver edition colour changed to a blue-steel (0.55, 0.68, 0.88), as the light grey matched white names. Tests: test-tracker.lua (37), test-grades +4 (Obtain keep-the-better over 300 copies, Better, vendor cap over 1000 items).
Self-review (manual, code-review skill not invocable): no findings. Automated checks: 27 of 27 passed with --real; HEAD still 969219e.
In-game check (owner, 2026-12-18): "look good". Covered the Silver colour, /codex tracktest source lines (drop, crafted, vendor, quest reward), the deferral until combat ended, and switching off on /reload.
