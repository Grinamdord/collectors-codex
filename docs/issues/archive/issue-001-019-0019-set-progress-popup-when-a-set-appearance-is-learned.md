# Issue #19: PRD-001: Set-progress popup when a set appearance is learned

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 019
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/19

## Acceptance Criteria
- [x] Learning a look that belongs to a set shows a panel with each affected set's name and a progress bar that fills from the old share to the new one (no "5 / 10" fraction); looks not in any set show nothing.
- [x] Completing a set shows a gold "Set complete!" panel and a chat line. No sound, for progress or completion (ATT plays its own sound when a look is learned; a second one would compete).
- [x] Looks learned within a few seconds of each other combine into one panel; panels wait until combat ends.
- [x] Clicking the panel before it fades opens the Codex window on the Album.
- [x] The trigger is checked in game on Forever (the look-learned event, or a fallback re-check after loot and purchases), and Forever's own look numbers are matched to sets through ATT.
- [x] The Album's counts agree with the panel the next time it opens, and unit tests cover finding a look's sets and the panel's contents.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-08 — Session start
Files explored: ATT src/Classes/Transmog.lua (registers TRANSMOG_COLLECTION_SOURCE_ADDED(sourceID) on Forever too and marks the source collected), Codex AttBridge.Checker, SetCatalogue.Recount, Album.Data cache, Window, Core events, Minimap PLAYER_LOGIN pattern.
Decisions made: (owner, approved plan) trigger = TRANSMOG_COLLECTION_SOURCE_ADDED; compare every set's owned count against a snapshot (taken 8 s after login, outside combat) instead of mapping source numbers to items; 3 s batch window restarted by each event; checks wait for PLAYER_REGEN_ENABLED; panel top-centre, up to 4 rows + "+N more sets", finished first, gold "Set complete!" + chat line, ~6 s then 1 s fade, held while hovered, click opens the Album; no sound.
Built: Toast.lua (Snapshot/Changes/Panel/ChatLines pure; panel with animated bars; event flow; Preview), Window ns.OpenPage, Album.ItemIcon exported, Core "/codex testpopup" (sample panel from real sets, counts nothing; added so the look can be checked without learning a piece), .toc loads Toast.lua after Album.lua. Tests: test-toast 21, core +2, window +2; 21 of 21 with --real.
Self-review (manual; code-review skill not model-invocable): fixed a wrong refresh count in the new window test; no code findings. Security review: not applicable (no credentials or sensitive data). Could not drive the change in game myself.
Blockers: none
HITL (owner, 2026-12-09): a real set completion showed the popup after ATT's sound; /codex testpopup looks right; the Album's count matched; the popup waited out combat; click opens the Album. Owner then asked for a set page (model wearing the set + summary) opened from the popup or a tile: filed as #20.
