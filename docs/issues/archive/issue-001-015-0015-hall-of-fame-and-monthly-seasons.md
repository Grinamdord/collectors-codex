# Issue #15: PRD-001: Hall of Fame and monthly seasons

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 015
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/15

## Acceptance Criteria

- [x] A season runs for a calendar month and has standings from real (not free-roll) grades.
- [x] At season end the winners go into the Hall of Fame and standings restart.
- [x] The Hall of Fame lists record holders, Masterwork finds and season winners.
- [x] The Card shows the current season standing.
- [x] Unit tests cover season boundaries and standings.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-23 — Session start
Files explored: PRD-001 (stories 6, 47, 48; Hall of Fame on the Community page), Grades.lua (Keep saves only each piece's best roll and best real roll, so this month's rolls can't be read back; Obtain returns the roll), Tracker.lua Flush (real rolls), Records.lua (Update's changed list, OnSync hook), Community.lua (page layout, Fill, tests), Card.lua (TABLE, FillToday streak line), Calendar.lua (realm-time Now).
Decisions made (owner, 2026-12-23): season points = each real set piece obtained this month adds its grade / 10 (1-10), a Masterwork roll +10, each realm record taken this month +20; the Hall of Fame lists record holders, season winners (top 3 per month) and Masterwork finds shared by a whisper (last 50 kept); seasons and the Hall are views on the Community tab (Noticeboard, Season, Hall of Fame). Plan approved: Season.lua with P (standing) and F (find) messages, standings and finds in the sync answer, month change archives the top 3, Community.AddView, Card streak line gains the standing.
Decisions made (review, owner 2026-12-23): repeated copies of one item could farm points, so an item counts once per season — a later copy adds only what its better grade improves on; every Masterwork roll still adds +10 and is shared as a find.
Built: Season.lua (month key and days left, grade points, ranked standings, archive of the top 3 at a month change, finds kept 50 and 31 days, P/F messages, standings and finds sent after the records sync, Season and Hall of Fame views); Community.lua views (Noticeboard / Season / Hall of Fame buttons, AddView, ShowView); Tracker passes each real roll to Season.OnRoll; Records passes newly won records to Season.OnRecordsWon; Card adds "Season: 3rd of 7, 142 points" after the streak. Tests: test-season (69), plus records, tracker, card and community checks; full run 46 of 46.
Self-review: manual (code-review skill not model-invocable). Finding: repeated copies farmed points — fixed per the owner's choice above. Known limits for the ADR: each client archives winners from the standings it heard; past winners aren't sent to newcomers; relayed standings and finds aren't signed; a record's month is read on the local clock.
Blockers: none

### 2026-12-23 — HITL verification
Owner checked steps 1-5 in game: after a full restart the Community tab shows Noticeboard / Season / Hall of Fame; the Season view shows the month, days left and the points note; the Hall of Fame shows its three columns with the record holders; a new real set piece earned points and the Card's "Season:" text; a repeat copy added only an improvement. The two-player step (6: another user's standing and finds arriving) was not run. Also fixed at the owner's request: test-grades' obtain-copies check pinned to a fixed account ID (a random ID sometimes rolled an unbeatable first copy). The season-end archive is covered by unit tests, not seen in game.
