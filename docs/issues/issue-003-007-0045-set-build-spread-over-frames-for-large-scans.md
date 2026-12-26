# Issue #45: PRD-003: Set build spread over frames for large scans

**Status:** open
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 007
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/45

## Acceptance Criteria
- [ ] The set build is split over several frames
- [ ] The Album, the Wardrobe and Here show "building sets…" while it runs, then the sets
- [ ] A test checks the split build gives the same sets as a one-frame build
- [ ] Forever's build still finishes promptly, and the tests pass

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
