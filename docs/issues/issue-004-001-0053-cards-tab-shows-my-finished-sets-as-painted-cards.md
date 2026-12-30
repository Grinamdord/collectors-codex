# Issue #53: Cards tab shows my finished sets as painted cards

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 001
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/53

## What to build
A new Cards tab in the Codex, on Forever only. It lists one card for each finished set of five or more items: the person's painting in a frame, with the role, the line, the set's name, armour type and level. The frame's colour shows the edition and the body's colour the armour type. Paintings are stored as JPEG and the game draws the frame and text over them. The owner's 25 painted people are the first entries in the list of people. Clicking a card opens its set's page.

**Needs the owner:** Look at the cards in Forever and approve how they look.

## Acceptance Criteria
- [ ] A finished set of five or more items gives a card; one of four items, or an unfinished one, doesn't
- [ ] The same set always gives the same person
- [ ] Cards are worked out from the finished sets each time and never saved
- [ ] The 25 paintings show in Forever as JPEG, with frame and text drawn by the game
- [ ] The frame shows the edition: Bronze, Silver, Gold or Masterwork
- [ ] Clicking a card opens its set's page
- [ ] On Retail there is no Cards tab and nothing else changes
- [ ] A set with no entry yet shows a plain card without an error
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has seen the cards in the game and approved them

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
None - can start immediately

## Working Log
<!-- address-issue appends timestamped entries here -->
