# Issue #63: Win an opponent's character card

**Status:** closed
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 011
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/63

## What to build
The first win against an opponent gives their character card: a card with its own frame, painting and special ability. A hand can hold one. It is never a set card.

## Acceptance Criteria
- [x] The first win against an opponent gives their card, once
- [x] Character cards have their own frame and show the ability
- [x] A hand can hold at most one character card
- [x] Each ability works, and each has a test
- [x] Character cards aren't affected by marked tiles
- [x] No win ever gives a set card; a test checks this
- [x] Won cards are saved for the account
- [x] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #60
- #62

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: CardNpcs, CardOpponent, CardMatch, CardRules, CardTable, CardHand, CardHelp, Cards, People; prototypes/card-games/npcs.js (abilities), prototypes/card-art (paintings, frames)
Decisions made: owner approved the plan and one painting. Built: every card has its own `key` ("npc:<id>" for a character card, which has no set); Pestle's card is in his CardNpcs entry (cost 1, 4 on every side, Candlelight) and always in his hand; `setCards.won[id]` is saved; the match page shows the card won; own frame, body, badge, coin and stone; painting william-pestle. Only Candlelight was built: other abilities come with their opponents. Wins from before #63 gave no card, so the next win does.
Win rates for new player / counts flips / thinks ahead: before 57/55/100%, after 61/63/98% (720, 432 and 48 matches after).
Self-review (by hand) and drawn pages: the frame's top studs clashed with the badge and were removed; nothing else. 73 of 73 checks pass with --real.
In game: the owner closed the issue after the in-game checklist; the game had not written a save since its restart, so "still there after a reload" rests on the tests. The one-card limit needs a second character card (#64, #65).
Blockers: none
