# Issue #7: PRD-001: Here page for the current zone

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 007
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/7

## Acceptance Criteria

- [ ] The page updates when the zone changes.
- [ ] It lists the sets with a piece from this zone, with owned and missing pieces.
- [ ] Each missing piece shows its source from ATT.
- [ ] Each set suggests the alts that can wear it.
- [ ] Unit tests cover the zone-to-sets lookup and the alt suggestion.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
