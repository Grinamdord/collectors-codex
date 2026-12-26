# Issue #42: PRD-003: Transmog sets in the set list, merged with scan sets

**Status:** open
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 004
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/42

## Acceptance Criteria
- [ ] Tests fake the transmog-set API: sets and variants become plain sets with tmog: keys and scan-shaped pieces; a missing API gives an empty list
- [ ] Tests for the merge: a fully covered scan set is removed, a partly overlapping one stays, input order doesn't change the result, no transmog sets leaves the scan sets unchanged
- [ ] Transmog-set pieces count as owned exactly when ATT says so
- [ ] Transmog sets show in the Album, the Wardrobe and the set page, with their armour type
- [ ] On Forever, a replaced set's pieces keep their grades, and the one-time chat line prints once
- [ ] The `--real` check compares the scan sets before the merge and still matches web/sets.js
- [ ] A new transmog set after a patch rebuilds the Album's list

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
