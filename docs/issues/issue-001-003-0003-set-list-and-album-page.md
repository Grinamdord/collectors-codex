# Issue #3: PRD-001: Set list and Album page

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 003
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/3

## Acceptance Criteria

- [ ] The set list is built from GAH's item data and the game's sets, with the minimum named-set size as a setting (default 4).
- [ ] Game sets are included whatever their size.
- [ ] Collected pieces come from ATT, including Forever source numbers.
- [ ] The Album page shows one card per set: name, pieces owned of total, armour type.
- [ ] The Album can be sorted and filtered by zone, armour type, finished and missing.
- [ ] Unit tests cover grouping and the minimum size; an optional pass on real saved data reports the set count (about 550 at the default).

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
