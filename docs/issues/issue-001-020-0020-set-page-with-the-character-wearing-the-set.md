# Issue #20: PRD-001: Set page with the character wearing the set

**Status:** open
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 020
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/20

## Acceptance Criteria
- [ ] Clicking an Album tile opens that set's page; a way back returns to the Album as it was (same group, filters and scroll).
- [ ] Clicking the set-progress popup opens the page of the first set it shows.
- [ ] The page shows the set's name, level, armour type and a progress bar, and lists every piece with its icon, slot, owned or missing, and its source (from GAH's item data); hovering a piece shows the game's item tooltip.
- [ ] The current character is shown wearing the set's pieces on a model that can be rotated. Try-on is checked in game on Forever first; if it doesn't work there, the page shows without the model and says why.
- [ ] Unit tests cover the page's contents (piece rows, slots, sources, owned state).

## Parallelization

None. Every criterion works on the same page.

## Working Log
<!-- address-issue appends timestamped entries here -->
