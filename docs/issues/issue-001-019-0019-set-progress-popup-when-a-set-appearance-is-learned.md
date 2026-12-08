# Issue #19: PRD-001: Set-progress popup when a set appearance is learned

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 019
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/19

## Acceptance Criteria
- [ ] Learning a look that belongs to a set shows a panel with each affected set's name and a progress bar that fills from the old share to the new one (no "5 / 10" fraction); looks not in any set show nothing.
- [ ] Completing a set shows a gold "Set complete!" panel and a chat line. No sound, for progress or completion (ATT plays its own sound when a look is learned; a second one would compete).
- [ ] Looks learned within a few seconds of each other combine into one panel; panels wait until combat ends.
- [ ] Clicking the panel before it fades opens the Codex window on the Album.
- [ ] The trigger is checked in game on Forever (the look-learned event, or a fallback re-check after loot and purchases), and Forever's own look numbers are matched to sets through ATT.
- [ ] The Album's counts agree with the panel the next time it opens, and unit tests cover finding a look's sets and the panel's contents.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-08 — Session start
Files explored: (to be updated)
Decisions made: (to be updated)
Blockers: (to be updated)
