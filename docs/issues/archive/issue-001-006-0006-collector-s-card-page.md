# Issue #6: PRD-001: Collector's Card page

**Status:** closed
**Type:** HITL
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 006
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/6

## Acceptance Criteria

- [x] The owner has picked the rank titles and how the collection score is counted.
- [x] The Codex window opens on the Card.
- [x] The Card shows rank, title, alts, and the best sets with grades and editions.
- [x] A button puts a plain-text card summary into the chat box.
- [x] Unit tests cover the score, rank and best-sets choice.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-18 — Session start
Files explored: PRD-001 (stories 1-4, 8, 9; Card section; Modules: card model), Window.lua (RegisterPage, StartPage, saved window.page), Roster.lua (page pattern), Album.lua (Data, GradeOf, Card, EDITION_COLOURS, Album.mode), Grades.lua (TABLE, SetGrade, Edition, DB), SetPage.lua (ns.ShowSet), the .toc load order, tests/lua/test-window.lua and test-roster.lua, run-all.js. Installed addons for the chat-box API: ATT uses ChatFrameUtil.OpenChat, falling back to ChatFrame_OpenChat.
Decisions made (owner, 2026-12-18): score = 10 per finished set + edition bonus per finished set (Bronze 0, Silver 5, Gold 15, Masterwork 30) + 1 per graded piece (records join in #12); Curator ladder of 12 titles (Rummager, Gatherer, Hoarder, Collector, Curator, Archivist, Connoisseur, Antiquarian, Master Curator, Grand Archivist, Keeper of the Codex, Living Legend); best sets = top 6 finished by grade; the chat button fills the chat box with one short editable line, not sent automatically.
Blockers: none.
Built (plan approved): new Card.lua. Pure parts: Card.TABLE (perSet 10, editionBonus, perPiece 1, 12 rank thresholds 0/25/100/250/400/700/1100/1600/2300/3200/4400/6000, best 6); Summarize (one pass using the Album's set grades); Score; Rank (with points to the next title); Best (grade, then Masterwork pieces, then name); EditionText; ChatLine (plain text, "|" becomes "/", whole sets added up to 255 characters); Model; Header. Page: "Rank N · Title" header, score with points to the next title, stats line, a "Share in chat" button (ChatFrameUtil.OpenChat, else ChatFrame_OpenChat; fills the box, doesn't send), alts column from GAH (class colours, level, "and N more" after 20), 6 best-set panels in edition colours that open the set page, and empty-state messages. The .toc loads Card.lua first among the pages. Window.lua opens each session on the first tabbed page (the Card) and no longer saves the last page; within a session it reopens where it was left. Tests: test-card.lua (37); test-window.lua updated (12); real-sets.js prints "card: ..." and checks the card's finished count and chat line on real data (464 points, rank 5 Curator, 241-character line on one run; the throwaway account ID makes the numbers vary slightly per run).
Self-review (manual, code-review skill not invocable): two missing WHY comments added; set keys confirmed for the best-set click. Automated checks: 29 of 29 passed with --real; HEAD still 2f52eeb.
HITL (2026-12-19): owner checked in game after a full restart: "everything looks good". Remaining criteria ticked.
