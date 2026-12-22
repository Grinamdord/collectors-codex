# Issue #11: PRD-001: View another player's card

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 011
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/11

## Acceptance Criteria

- [ ] Right-clicking a Codex user offers "View card".
- [x] Their card opens with its last-updated time; full set details load only when opened.
- [x] A player with a hidden card answers with "hidden", and nothing else is sent.
- [ ] Unit tests cover the card summary encoding (done: test-card, test-cardview); two-player in-game check.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-22 — Session start
Files explored: Card.lua (pure Model/Header/ChatLine; Refresh builds from Album.Data, Album.GradeOf, Grades.DB().pieces), Grades.lua (records { g, mw, src, first, best }), Comms.lua (#10: H/A handshake hard-coded, no handler registry, 255-byte limit), PRD #2 notes on Menu.ModifyMenu (MENU_UNIT_PLAYER from a target portrait, MENU_UNIT_FRIEND from a chat name; server always nil; PARTY/RAID_PLAYER/CHAT_ROSTER untested), SetCatalogue keys (built from each player's own GAH data, so set details carry item IDs).
Decisions made (owner, 2026-12-22): 'View card' only on confirmed Codex users' menus; a best set opened on another player's card shows a piece list on their card page (icon, name, grade or 'not owned'), loaded only on click; viewed cards are saved and shown as 'saved copy' when no answer comes within ~10 s. Plan approved: Comms.Send splits long messages, Comms.Handle registry, Comms.UserFor; Card summary/set encoding; new CardView.lua page and menus; /codex hidecard, /codex card <name>.
Built: Comms.lua: Pack (any length), Split/Join (long messages as '~:<seq>:<i>:<n>:' parts within 255 bytes, at most 20, joined per sender in any order, unfinished parts dropped after 60 s), Send (all parts queued or none), Handle (whispered kinds to other files), UserFor (full name or a unique first name); own whispers now kept (only the channel echo is ignored) so '/codex card <own name>' tests the path solo. Card.lua: Updated (latest grade date), SummaryFields/ParseSummary (format 1: updated, score, rank, title, finished, edition counts, pieces, alts, best sets with key/name/edition/grade/mw; received text '|' -> '/', cut at 64), SetFields/ParseSet (item ID, grade, Masterwork, owned per piece with a look), Current (shared by the page and answers). New CardView.lua (after Comms): answers Q:card / Q:set:<key> (X:hidden when hidden, X:none without set data, one answer per asker and request per 10 s), OnCard/OnRefusal/OnSet, saved copies db.cards (max 50, hidden drops it), Open (asking -> card, or after 10 s the saved copy / 'No answer'), OpenSet (only on click; saved copy's sets from the save), menu line on MENU_UNIT_PLAYER/FRIEND/PARTY/RAID_PLAYER/CHAT_ROSTER for confirmed users (pcall), no-tab 'viewcard' page (back, header, updated line, best-set buttons, piece list with tooltips). Core: /codex hidecard, /codex card First Last. Tests: cardview 47, card +14 (51), comms +16 (60), core +5 (31).
Self-review (manual): fixed received text shown raw (now '|' -> '/' and 64-char cap) and a full queue skipping the saved copy; otherwise no findings. 39 of 39 passed with --real; HEAD still ede4477.
Blockers: none (two-player in-game check pending, as for #10).

### 2026-12-22 — HITL verification
The owner checked solo in game (steps 1-5) by viewing their own card through a self-whisper: the card opened with rank, points, stats, 'Updated <date>' and best-set buttons; a set's pieces loaded only on click (grades, 'not owned', tooltips); the back button; /codex hidecard answered 'X:hidden' only and the page said the card is hidden; no 'View card' line on unconfirmed players' menus. The two-player check (the menu line on a confirmed user, delivery between players, a saved copy after they log off) wasn't done; the owner chose to close without it.
