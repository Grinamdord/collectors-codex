# Issue #55: Shared people and paintings for all other sets

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 003
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/55

## What to build
A set without a person of its own gets a shared person and painting for its armour type and level group, picked by a fixed hash of its set key. About 30 are needed. The card keeps the set's own name. How grand a painting looks follows the level.

**Needs the owner:** Approve the shared people and their paintings. Painting costs about 1.65 dollars, within the monthly budget of 5.

## Acceptance Criteria
- [ ] Every set of five or more items gets a person and a painting
- [ ] The same set gives the same person on every client
- [ ] The people are a fair mix of races, and of men and women
- [ ] Adding a person takes one entry in a list and one picture
- [ ] Tests fail on an entry with a missing or bad field, or a painting that doesn't exist
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour
- [ ] The owner has approved the paintings

## Parallelization
- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): The shared people, their choice by hash, and the tests
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): The paintings

## Blocked by
- #53

## Working Log
<!-- address-issue appends timestamped entries here -->
