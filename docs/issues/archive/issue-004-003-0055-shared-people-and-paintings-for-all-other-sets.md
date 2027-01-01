# Issue #55: Shared people and paintings for all other sets

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 003
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/55

## What to build
A set without a person of its own gets a shared person and painting for its armour type and level group, picked by a fixed hash of its set key. About 30 are needed. The card keeps the set's own name. How grand a painting looks follows the level.

**Needs the owner:** Approve the shared people and their paintings. Painting costs about 1.65 dollars, within the monthly budget of 5.

## Acceptance Criteria
- [x] Every set of five or more items gets a person and a painting
- [x] The same set gives the same person on every client
- [x] The people are a fair mix of races, and of men and women
- [x] Adding a person takes one entry in a list and one picture
- [x] Tests fail on an entry with a missing or bad field, or a painting that doesn't exist
- [x] `node tests/run-all.js` passes, with new tests for this behaviour
- [x] The owner has approved the paintings

## Parallelization
- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): The shared people, their choice by hash, and the tests
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): The paintings

## Blocked by
- #53

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: People.lua, Cards.lua, CardOpponent.lua, Album.lua (SetLevel), Grades.lua (Hash), real-sets.js, prototypes/card-art. The owner's real data has 538 sets of five or more items in 21 pairs of armour type and level group: 17 to 28 per pair up to level 50 (plate 11 and 21, none below level 31), and 48 to 55 per pair at 51-60. 25 have a person of their own. No real set lacks an armour type
Decisions made: The owner approved a cast of 30 caught in small scenes, and doesn't need as many men as women. The shared people, their choice by hash, the card text and the tests are built; a shared card's title is the set's name, with the role on the plate. All 30 pictures are painted and in the addon (the Berry Thief twice, as her first picture looked like blood). The owner saw and approved the first six, then said to paint the rest. The whole test run passes, with the real data. Review of the diff: no findings open; the choice is kept on the set, as hashing for every match was slow
Blockers: None. The owner approved closing; the pictures have not been seen in the game yet
