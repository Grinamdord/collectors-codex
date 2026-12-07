# Issue #1: PRD-001: Addon shell and Roster page

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 001
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/1

## Acceptance Criteria

- [ ] The addon lists ATT and GAH as required dependencies and does not load without them.
- [ ] A slash command and an addon-compartment entry open and close the Codex window.
- [ ] The Roster page lists every alt GAH knows on this account, with class, level and armour type.
- [ ] The Codex never writes to GAH's saved data (checked by a test on the GAH reader).
- [ ] Account-wide saved data for the Codex exists and survives a /reload.
- [ ] Test runner and globals check run with one command and pass.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
