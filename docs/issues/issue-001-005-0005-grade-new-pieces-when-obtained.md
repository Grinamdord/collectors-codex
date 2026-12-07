# Issue #5: PRD-001: Grade new pieces when obtained

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 005
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/5

## Acceptance Criteria

- [ ] Obtaining a set piece from each source type gives a grade with the right source recorded.
- [ ] Vendor buys never exceed the cap and never roll Masterwork.
- [ ] A second copy rolls again; the better grade is kept, with the first and best dates.
- [ ] A chat line shows the piece, its grade, band name and source.
- [ ] Nothing is done in combat that could slow it; only allowed 12.x events are used (no CLEU).
- [ ] Unit tests cover keep-the-better and the source rules; in-game check of each source type.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
