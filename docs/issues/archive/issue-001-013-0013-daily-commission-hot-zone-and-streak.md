# Issue #13: PRD-001: Daily Commission, hot zone and streak

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 013
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/13

## Acceptance Criteria

- [x] Every client works out the same Commission and hot zone for the same date and time.
- [x] The Codex shows today's Commission and the current hot zone with time left.
- [ ] Completing the Commission extends the streak; missing a day resets it.
- [ ] The Card shows the streak; the Here page marks the hot zone.
- [x] Unit tests cover the picks for fixed dates and the streak rules.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-22 — Session start
Files explored: PRD-001 (stories 7, 36, 44, 45; Calendar module; no hot-zone bonus defined), Zones.lua (classic levelling zone list), Tracker.lua Flush/Queue (where real pieces are graded; no zone kept), Card.lua (header, records line at TOPRIGHT -40), Here.lua (Header, CurrentPlace via GetRealZoneText, Build/Refresh), Core.lua slash commands. Set lists differ per player (built from each one's GAH data), so only a fixed zone list gives everyone the same pick.
Decisions made (owner, 2026-12-22): the Commission is a zone from a fixed list, done by getting a real set piece there; days and two-hour windows follow realm time (calendar clock, even hours); the hot zone is marked only, no bonus. Plan approved: frozen 33-zone list (no race starting zones), hash of the realm date, hot zone moved on when it equals the Commission, streak { count, last, best }, Card and Here lines, /codex today; the shared card doesn't carry the streak yet.
Built: new Calendar.lua (after Records.lua): a frozen 33-zone list (classic levelling zones without race starting zones), DayNumber (civil date to day count), Hash (x31 + byte, then x48271, mod 2^31-1, in float maths), At(t) (Commission from "C:<date>", hot zone from "H:<date>:<slot>", moved on when equal, minutes left), LeftText, SameZone, Complete/Current/Done (streak rules), StreakText, CardLine, HereLine (gold "You're in the hot zone" / "Today's Commission is here"), ReportText; Now() from C_DateAndTime.GetCurrentCalendarTime (realm time; the computer clock as a fallback), Today, DB (db.streak), OnPiece(zone, src) (real piece in today's zone completes it once a day: one chat line and a redraw), Report. Tracker: Queue keeps GetRealZoneText at loot time; Flush tells Calendar.OnPiece for each graded set piece (pcall, "calendar error:"). Card: streak line (TOPRIGHT -56) and today line (-72), redrawn every 30 s while shown (OnUpdate). Here: calendar line top right, filled on refresh and every 30 s. Core: /codex today. Tests: calendar 90 (picks pinned from a separate JavaScript double-precision calculation), tracker +4 (52), card +5 (59), here +4 (50), core +2 (35).
Found while building: fengari (the tests' Lua) keeps whole numbers as 32-bit integers, so the first hash gave other picks in the tests than the game would; the hash now starts from 7.0 (float maths), as Grades.lua already does, and the pinned picks match the JavaScript calculation.
Blockers: none
Self-review (manual): the hash gave other picks under fengari than in the game (32-bit integers); fixed with float maths and pinned against a separate calculation. Pages hide when another opens, so the 30 s timers run only on the open page. No other findings. 43 of 43 passed with --real; HEAD still 0c42a6a. The game itself cannot be run from here.

### 2026-12-22 — HITL
Verified in game by the owner: steps 1-3 (`/codex today` names the Commission, hot zone, time left and streak, matching the picks worked out separately in JavaScript; the Card's streak line and today's line counting down; the Here page's top-right calendar line without overlapping the title). Not verified: the gold marks when in the hot zone or Commission zone, completing the Commission with a set piece, the streak across days, and another player seeing the same picks. AC3 and AC4 stay open (unit-tested). Closed at the owner's request.
