# Issue #39: PRD-003: Check Retail and Forever facts in game, and set the .toc Interface line

**Status:** open
**Type:** HITL
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 001
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/39

## Acceptance Criteria
- [ ] Forever's and Retail's interface numbers are recorded
- [ ] Whether Forever's Sets tab has transmog sets is recorded
- [ ] The transmog-set calls available under 12.x on both games are recorded, with any restriction found
- [ ] The .toc Interface line lists only Forever's and Retail's numbers, and the Codex still loads on Forever
- [ ] The tests pass (the accidental-globals check reads the .toc)

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
