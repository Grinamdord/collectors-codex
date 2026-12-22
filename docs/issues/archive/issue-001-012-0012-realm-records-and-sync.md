# Issue #12: PRD-001: Realm records and sync

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 012
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/12

## Acceptance Criteria

- [ ] Real (not free-roll) grades update the realm record when better.
- [ ] Records from other users merge with the stated rules.
- [ ] A newcomer gets the realm's records through a sync request.
- [x] Set cards and the Here page show each set's record; the Card lists records held.
- [ ] A quiet chat line says when a record of yours is beaten.
- [x] Unit tests cover the merge rules and the free-roll exclusion.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-22 — Session start
Files explored: Grades.lua (Keep keeps only the best roll and its source, so a free-roll grade can hide a later real one), Tracker.lua Flush (where real pieces are graded), Album.lua tile tooltip, SetPage.Header (shared by the set page and Wardrobe), Here.InfoText, Card.lua (TABLE notes records join the score in #12), Comms/CardView (Send, Handle, kinds H A Q C S X). Set keys come from each player's GAH data: game sets (set:<id>) match across clients, named-set keys only when the data matches.
Decisions made (owner, 2026-12-22): a set's record grade exists only when the set is finished and every piece has a real (non-free-roll) grade, averaged; records held add +20 each to the card score (tunable) and are listed on the Card; records show in the Album tile tooltip, the set page and Wardrobe header, and Here's info line (no tile mark). Plan approved: Grades.Keep tracks `real`; new Records.lua (Own, Better, Merge, Text, Held, Pack, Update, R/W messages, sync from two users once per session, quiet beaten line).
Built: Grades.Keep keeps `real` (best non-free-roll roll { g, mw, at }) beside the best roll. New Records.lua (after CardView): RealOf (real, or an older record whose source isn't free), Own (finished set, every piece real: rounded average, latest date), Better/Merge (higher grade, then earlier date; order-independent), Text/Short/Held/HeldText, Pack/Unpack (6 fields per record, each message within 255 bytes; bad records skipped, text made safe), saved db.records.sets, Update (own records merged; new/better ones whispered as R to confirmed users; 'you took the realm record...' when taking another account's), OnRecords (merge; quiet 'X took the realm record for <set>: 85 Superb (yours was 80).' when this account's is beaten), OnSyncRequest (W: every known record, newest first, up to 150, once per asker per 60 s), OnNewUser (first 2 users per session asked via a new Comms.OnUser hook, each hook in pcall), Report (/codex records), Update 15 s after login. Tracker: Records.Update 3 s after a set piece is graded (fresh ATT state; pcall). Card: TABLE.perRecord 20, Model counts held, 'Realm records held: N · names' line. Album tile tooltip, set page line under the bar ('No realm record yet' when none), Wardrobe info and Here info line end with the short record text. Tests: records 47, grades +6 (52), tracker +4 (48), card +3 (54), here +1 (46), setpage +3 (59), core +2 (33).
Self-review (manual): moved the tracker's record update behind a 3 s timer (the tracker avoids a fresh ATT check at loot time, and ATT may not have the piece yet); added /codex records so own records can be checked without a drop; otherwise no findings. 41 of 41 passed with --real; HEAD still df062a1.
Known limits: named-set keys may differ between players' data (game sets match), so such records don't meet; a record claiming this account's ID from another player would be shown as 'yours'.
Blockers: none (records from other players need a second Codex user in game).

### 2026-12-22 — HITL
Verified in game by the owner: steps 1-4 (`/codex records` report; on held sets the Card's "Realm records held" line and higher score, the Album tooltip line, the set page line and Wardrobe's "your record"; "No realm record yet" and no tooltip line on other sets; Here's info line "· your record NN"). Not verified: step 5 (a new record right after a loot), steps 6-7 (two-player sync and the beaten line). AC1 is shown only for records worked out at login, so it stays open with AC2, AC3 and AC5 until a two-player check. Closed at the owner's request.
