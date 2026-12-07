# Issue #4: PRD-001: Grades, free roll and editions

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 004
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/4

## Acceptance Criteria

- [ ] The same inputs always give the same grade, band name and Masterwork flag; the vendor cap applies to vendor buys.
- [ ] Band names, Masterwork chance, vendor cap and edition thresholds are one tunable table (PRD's proposed numbers as defaults).
- [ ] The free roll runs once per account, marks each grade as a free roll, and never runs again.
- [ ] Album cards show each set's grade, or a "so far" grade with "n of m pieces", and its edition.
- [ ] A piece's tooltip or detail shows its grade, band name and how it was obtained.
- [ ] Unit tests cover the engine, averages, editions and the run-once rule.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
