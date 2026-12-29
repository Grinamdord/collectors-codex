# Issue #0051: Fix: Card's realm-records line overlaps the daily streak line

**Status:** closed
**PRD:** N/A
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/51

## Acceptance Criteria
- [x] The records line never wraps, whatever the number of records held.
- [x] A long list is cut short with "+N more", and the total count stays correct.
- [x] The streak and today lines never overlap the records line.
- [x] A test covers the shortened line with many records.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: addon/CollectorsCodex/Card.lua (Build: records at -40, streak at -56, both 400 wide), addon/CollectorsCodex/Records.lua (HeldText cuts at 110 characters with "..."), tests/lua/test-records.lua
Decisions made: Records.HeldText cuts at Records.HELD_LEN (70 characters, about 400 px of the Card's small font, was 110) and ends ", +N more" instead of "..."; it reserves room for the tail, always shows the first name, and keeps the full count. Card.lua's records line has SetWordWrap(false), so even one very long name can't wrap onto the streak line. Tests: 30 records (fits 70, ends +N more, count 30, shown + N = 30), every limit 20-130 with three names, and all-fit. Worked on master (quick issue, no PRD).
Self-review (manual; code-review/verify not model-invocable): no findings. One test of mine was wrong (a forced first name may run over the limit) and was corrected. Suite 49 of 49.
Blockers: none
HITL: owner checked the Card on Forever: records on one line ending +N more, correct count, streak and today lines clear of it — all passed.
