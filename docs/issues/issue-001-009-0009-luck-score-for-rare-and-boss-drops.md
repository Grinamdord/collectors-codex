# Issue #9: PRD-001: Luck score for rare and boss drops

**Status:** open
**Type:** HITL
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 009
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/9

## Acceptance Criteria

- [ ] The owner has chosen the source of the expected kill count.
- [ ] A piece from a rare or boss drop shows its luck (e.g. "dropped in 3 kills, expected 20: lucky").
- [ ] Pieces from other sources show no luck score.
- [ ] Unit tests cover the luck calculation.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
