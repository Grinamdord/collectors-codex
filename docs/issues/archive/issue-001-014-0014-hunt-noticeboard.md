# Issue #14: PRD-001: Hunt noticeboard

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 014
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/14

## Acceptance Criteria

- [x] A user can post a notice with a zone and a short text.
- [ ] Other online users see it, with who posted and when.
- [x] Notices expire and can be removed by their poster.
- [ ] Unit tests cover expiry and encoding; two-player in-game check.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-22 — Session start
Files explored: PRD-001 (story 46; a Community page holds the noticeboard and later the Hall of Fame), Window.lua (tabs 90 px each, 820 px window, so a sixth tab fits), Comms.lua (Send, Handle, users, Pack/Encode, queue of 50), Records.lua (W sync: OnSyncRequest, OnNewUser asks two users), Album/Wardrobe (EditBox use), Core.lua slash commands.
Decisions made (owner, 2026-12-23): a new Community tab with a text box, Post and Remove (zone from where you are), plus /codex post and /codex unpost; a notice lasts 1 hour and each player has one (posting again replaces it); late joiners get live notices with #12's records sync. Plan approved: Community.lua, N (poster, at, zone, text) and D (removal, only from the poster) messages, server-time stamps, db.board with removed marks, Records.OnSync hook, up to 20 notices per sync answer.
Built: new Community.lua (after Calendar.lua; the last tab). Pure: Clean ("|" to "/", one line, cut), Key, Live (1 hour), Valid (poster, date, not expired, at most 5 minutes ahead), Merge (one notice per poster; newer wins; nothing from before the poster's removal), Remove (with a removed mark), Prune, List (newest first), Fields/FromFields, AgeText, LeftText, RowText ("Westfall: text" / "by <name> · 12m ago · 48m left"), HeaderText. Game: Now (GetServerTime), DB (db.board, pruned), Mine, Post (own notice dated after the last notice and removal, so a repost in the same second still replaces it; N to every confirmed user; "sent to X of Y" or why not), Unpost (D to every user), OnNotice, OnRemove (the sender's own notice only; dated at most 5 minutes ahead), OnSync (up to 20 live notices as N to the asker). Records: Records.OnSync(fn) hooks called after each answered W (pcall). Community tab: title, count line, zone line, text box (Enter posts), Post and "Remove mine" (enabled only with a notice up), result line, 10 two-line rows and "and N more", redrawn every 30 s. Core: /codex post <text> (current zone) and /codex unpost. Tests: community 62 (round trip through the real Comms), records +3 (50), core +3 (38).
Blockers: none
Self-review (manual): found and fixed (1) a repost or a post right after a removal in the same second would be ignored by other boards (own posts are now dated after the last notice and removal); (2) a removal was capped at the receiver's now and missed a notice dated a second ahead (now capped at now + 5 minutes, like notices). Comment check run before close this time (observation 057): no gaps. 45 of 45 passed with --real; HEAD still c6da638. The game cannot be run from here.

### 2026-12-23 — HITL
Verified in game by the owner: steps 1-6 (the Community tab and empty board; posting from the box with the zone filled in, the row with who and when, the count line and Remove enabled; /codex post replacing the notice; ages and time left counting; Remove mine and /codex unpost; the board kept across /reload). Expiry itself is unit-tested; the countdown was seen. Not verified: step 7, the two-player check (another user receiving and losing a notice, a late joiner getting the board), so AC2 and AC4 stay open. Closed at the owner's request.
