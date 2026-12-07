# Issue #13: PRD-001: Daily Commission, hot zone and streak

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 013
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/13

## Acceptance Criteria

- [ ] Every client works out the same Commission and hot zone for the same date and time.
- [ ] The Codex shows today's Commission and the current hot zone with time left.
- [ ] Completing the Commission extends the streak; missing a day resets it.
- [ ] The Card shows the streak; the Here page marks the hot zone.
- [ ] Unit tests cover the picks for fixed dates and the streak rules.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
