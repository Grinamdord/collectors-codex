# Issue #52: [P2] Items the game loads late keep a placeholder name and level — TransmogSets.lua

**Status:** open
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 013
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/52

## What
A transmog-set piece that is missing from GAH's scan is asked of the game while the sets are built. If the game hasn't loaded that item yet, the piece is named "Item 12345" and has no level (`PieceOf` in `TransmogSets.lua`), and nothing asks again until the sets are rebuilt: the cache key in `Album.Data` doesn't change, and only unknown expansions are asked again (`FillExpansions`).

`FillLevels` covers a set where at least one piece has a level. When none has, the pieces count as level 1, so the whole set is listed in levels 1-10.

Reproduced in a test with faked game data: a level 80 set showed "Item 101" at level 1, stayed that way after the page was reopened with the items loaded, and was right only after a rebuild. How many sets this affects on a real Retail client isn't known.

## Suggestion
Ask the game again for these pieces on every checked `Album.Data` call, as `FillExpansions` does for expansions. When an answer arrives, fill in the piece's name, quality and levels, and work out the set's lowest and highest level again. A filter click (`skipCheck`) must stay instant.

## Impact
Fixes wrong piece names, and sets listed in the wrong level group or wrongly shown as "Within reach".

## Checklist
- [ ] Add a failing test: a set built before its items load shows its real names and level group on the next checked call
- [ ] Mark pieces whose name or levels are placeholders, including levels copied by `FillLevels`
- [ ] Ask again for marked pieces on a checked call, then recompute the set's levels; ask each item once per call and stop once it is known
- [ ] Check that a filter click asks nothing, and that pieces changed by the merge (`SetCatalogue.Merge`) are updated too
- [ ] Run this project's test commands (`node tests/run-all.js`, also with `--real`) after changes
- [ ] Verify no regressions

## Parallelization
None — every substantive checklist item touches an overlapping file, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
