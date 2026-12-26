# Issue #41: PRD-003: Levels up to the game's max level

**Status:** open
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 003
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/41

## Acceptance Criteria
- [ ] A piece's level is clamped to the game's max level, not 60
- [ ] The Album's level groups run in 10s up to the max level
- [ ] Tests cover a Retail max level (groups past 60, a level-80 piece kept at 80) and Forever's unchanged groups
- [ ] The `--real` check still matches GAH's web/sets.js on Forever

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
