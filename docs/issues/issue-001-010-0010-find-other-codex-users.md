# Issue #10: PRD-001: Find other Codex users

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 010
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/10

## Acceptance Criteria

- [ ] The addon joins the channel and finds other Codex users on the same realm and faction.
- [ ] Messages go out through one queue that never exceeds the rate limit.
- [ ] Nothing is sent in combat, in instances, or during chat lockdown; secret values are ignored.
- [ ] The Codex shows how many users are online.
- [ ] Turning community off leaves the channel and stops all sending.
- [ ] Unit tests cover the queue rate and the message encoding; two-player in-game check.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
