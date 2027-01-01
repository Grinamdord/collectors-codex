# Issue #56: New card message, closest sets, and a setting to silence it

**Status:** closed
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 004
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/56

## What to build
Finishing a set of five or more items says that it gave a new card. The Cards tab shows the sets closest to giving one. With fewer than five cards it also says how many are missing before the player can play. A setting turns the game's messages off.

## Acceptance Criteria
- [x] Finishing a set that gives a card shows one message, once
- [x] Cards from sets finished before this version show no flood of messages
- [x] The tab lists the sets closest to giving a card
- [x] With fewer than five cards the tab says how many are missing
- [x] A setting turns the card messages off
- [x] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #53

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: Toast.lua, Cards.lua, People.lua, CardMatch.lua, CardNpcs.lua, CardDrop.lua, test-toast.lua, test-cards.lua
Decisions made: The owner approved the plan: one chat line and a line on the set popup, from its before-and-after comparison; the five closest sets on the Cards tab, a click opens the set; the existing "Card messages" setting covers it and "Set complete!" stays. CORTEX delegation skipped: project not in ALLOWED_BASE_DIRS.
Blockers: none
Built: Toast.NewCards with its chat line and panel line, announced once per session and set; Cards.Closest and the list, under the cards while there are too few to play, else behind the "Closest sets" button; the setting's text covers both kinds of card message.
Self-review: by hand, with four states of the tab drawn. Found and fixed: the tab needed CardMatch.lua; the list would leave the page with many character cards and few sets; the summary line nearly touched the new button.
Tests: full run with --real passed. Not seen in the game yet: the chat line and panel line after finishing a set, and the list.
