# Issue #54: Card numbers from level, armour and edition, with sorting and filters

**Status:** closed
**Type:** AFK
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 002
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/54

## What to build
Each card shows its cost, its four side numbers and its armour type's rule, worked out as the PRD describes. The edition adds +1 to one side (Silver), two (Gold) or all four (Masterwork), and those numbers are marked. Cards can be filtered by armour type and sorted by cost, edition or name.

## Acceptance Criteria
- [x] Cost is 1 point per 10 levels of the set, rounded up
- [x] Numbers follow the PRD's formula and are the same on every client
- [x] Bronze, Silver, Gold and Masterwork raise exactly 0, 1, 2 and 4 sides, and never the cost
- [x] Raised numbers are marked on the card
- [x] When a set's edition changes, its card changes without any action
- [x] Filter by armour type; sort by cost, edition or name
- [x] `node tests/run-all.js` passes, with new tests for this behaviour

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #53

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-30 — Session start
Files explored: Cards.lua, Album.lua (Card, SetLevel, Cycle, Settings, chips), Grades.lua (Hash, edition), test-cards.lua, the prototypes' grid-engine.js (graded) and build.js (places of the numbers).
Decisions made: the PRD's formula made cost 2 no better than cost 1, so each cost now has a fixed total (15, 16, 18, 19, 21, 23), shared out by the armour type's shape; the hash moves up to two points between sides (owner agreed). New CardRules.lua (cost, sides, edition, armour rules; no game calls); Cards.lua shows them, with armour chips and a Sort button, both saved in `setCards`. Coin and stone pictures drawn by the art script; 'items collected' left the card to make room. Not delegated to Cortex: this project isn't in its allowed folders.
Blockers: none
Balance (computer on both sides, about 4,000 matches each): against the same hand in Bronze, Silver wins 53%, Gold 74%, Masterwork 91%; cost 2 hands beat cost 1 hands 59% (29% before).
Self-review (by hand): no findings. Page drawn in a browser at the Lua places: everything fits. Tests: 62 of 62 with `--real`. Still to do: the owner looks at the tab in the game.
Checked in the game by the owner, 2026-12-30: "looks good". Gold and Masterwork cards are covered by tests only; the owner has none.
