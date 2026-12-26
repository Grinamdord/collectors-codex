# Issue #47: PRD-003: Community data kept per realm on Retail

**Status:** open
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 009
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/47

## Acceptance Criteria
- [ ] Game info gives a realm key that is the same for every realm in a connected-realm group
- [ ] On Retail, records, seasons and own points, hunts, the roster, the Hall of Fame and the streak are kept under the realm key
- [ ] Tests show two realms' data never mixes, and two realms in one group share data
- [ ] Forever's saved data and behaviour are unchanged

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
