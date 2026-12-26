# Issue #43: PRD-003: Expansion filter in the Album

**Status:** open
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 005
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/43

## Acceptance Criteria
- [ ] Game info returns an item's expansion, or unknown when the game doesn't say
- [ ] Each set has an expansion as described, with "Other" when unknown
- [ ] The Album has an expansion chip row that keeps only matching sets, and "Other" is reachable
- [ ] The choice is saved, and the Wardrobe uses the same filter
- [ ] Tests cover the set expansion rule and the filter
- [ ] The row doesn't show on Forever when every set is from one expansion

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
