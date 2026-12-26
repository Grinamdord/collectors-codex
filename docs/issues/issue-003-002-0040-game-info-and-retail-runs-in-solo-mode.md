# Issue #40: PRD-003: Game info, and Retail runs in solo mode

**Status:** open
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 002
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/40

## Acceptance Criteria
- [ ] Game info reports Forever or Retail from the client, and the max level (60 on Forever)
- [ ] Tests fake both clients and check the game and the max level
- [ ] On Retail a login prints the one "Retail support is in progress" line
- [ ] On Retail no channel is joined and no whisper is sent; the community setting can't be turned on
- [ ] On Retail the Community tab and the Commission show "Not on Retail yet", and the Card has no record or season lines
- [ ] On Retail the Settings page hides the settings that do nothing there
- [ ] On Forever nothing changes; the existing tests pass unchanged

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
