# Issue #53: Cards tab shows my finished sets as painted cards

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 001
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/53

## What to build
A new Cards tab in the Codex, on Forever only. It lists one card for each finished set of five or more items: the person's painting in a frame, with the role, the line, the set's name, armour type and level. The frame's colour shows the edition and the body's colour the armour type. Paintings are stored as JPEG and the game draws the frame and text over them. The owner's 25 painted people are the first entries in the list of people. Clicking a card opens its set's page.

**Needs the owner:** Look at the cards in Forever and approve how they look.

## Acceptance Criteria
- [x] A finished set of five or more items gives a card; one of four items, or an unfinished one, doesn't
- [x] The same set always gives the same person
- [x] Cards are worked out from the finished sets each time and never saved
- [x] The 25 paintings show in Forever as JPEG, with frame and text drawn by the game
- [x] The frame shows the edition: Bronze, Silver, Gold or Masterwork
- [x] Clicking a card opens its set's page
- [x] On Retail there is no Cards tab and nothing else changes
- [x] A set with no entry yet shows a plain card without an error
- [x] `node tests/run-all.js` passes, with new tests for this behaviour
- [x] The owner has seen the cards in the game and approved them

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
None - can start immediately

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-30 — Session start
Files explored: Window.lua (pages register themselves; six tabs of 94 px, a seventh fits in 820), Album.lua (Data, GradeOf, EDITION_COLOURS), Grades.lua (SetGrade gives finished and edition), SetPage.lua (ns.ShowSet), Wardrobe.lua and its test (closest pattern), Core.lua (ns.Game.IsRetail), build-release.ps1 (packs an explicit list, so pictures must be added), run-all.js (each test maps to one addon file).
Decisions made: branch `prd-004-card-grid` (owner's OK). `People.lua` holds the 25 people by set key and the rule for which sets give a card; `Cards.lua` is the tab (small cards left, the whole card right on pointing, click opens the set page) and registers nothing on Retail. A card is layers: body (JPEG, armour type), painting (JPEG 512x512, stretched to 3:2), metal frame and badge (PNG), then text by the game. A set without a person shows its item's icon. The pictures come from `prototypes/card-art/addon-art.js` (not committed). The runner checks every picture exists with sides that are powers of two; `--real` checks every person's set exists. `build-release.ps1` packs `media/cards` from git. Not delegated to Cortex: this project isn't in its allowed folders.
Blockers: none
Self-review (by hand): no findings. Tests: 60 of 60 with `--real` (25 cards, all with a person).
Checked in the game by the owner, 2026-12-30: the tab shows 25 cards with paintings, frames and texts in place (screenshot).
