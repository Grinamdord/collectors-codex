# Issue #14: PRD-001: Hunt noticeboard

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 014
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/14

## Acceptance Criteria

- [ ] A user can post a notice with a zone and a short text.
- [ ] Other online users see it, with who posted and when.
- [ ] Notices expire and can be removed by their poster.
- [ ] Unit tests cover expiry and encoding; two-player in-game check.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
