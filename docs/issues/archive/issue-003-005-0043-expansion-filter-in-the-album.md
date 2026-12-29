# Issue #43: PRD-003: Expansion filter in the Album

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 005
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/43

## Acceptance Criteria
- [x] Game info returns an item's expansion, or unknown when the game doesn't say
- [x] Each set has an expansion as described, with "Other" when unknown
- [x] The Album has an expansion chip row that keeps only matching sets, and "Other" is reachable
- [x] The choice is saved, and the Wardrobe uses the same filter
- [x] Tests cover the set expansion rule and the filter
- [x] The row doesn't show on Forever when every set is from one expansion

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: Album.lua (OPTIONS, Filter, Settings, Data, ChipRow, Build, Refresh), Wardrobe.lua (List, CONTROLS, Refresh), Core.lua (ns.Game), SetCatalogue.lua (Merge, finish), TransmogSets.lua (already saves `expansion`), Window.lua; tests harness, test-album, test-wardrobe, test-transmogsets, test-core; ADR-010, ADR-021, PRD-003; both games' saved gameinfo (read only).
Decisions made: On master (owner's standing choice for PRD-003, recorded in #42). CORTEX delegation skipped (project not in its ALLOWED_BASE_DIRS). Plan approved by the owner as proposed.
Blockers: none
Findings: an item's expansion is return 15 of C_Item.GetItemInfo, numbered 0 (Classic) to 11 (Midnight); nil until the item is loaded, and Classic clients appear to always give 254 (warcraft.wiki.gg), so 254 must count as unknown. GAH's scan doesn't save an expansion.
Built: ns.Game.ItemExpansion and ExpansionName (Core); Catalogue.ExpansionOf and FillExpansions (most common, the newer on a tie; unknown items asked again on each checked call); Album.Expansions, ExpansionChoice, WrapChips and the wrapping chip row; one Expansion button on the Wardrobe with the same saved choice. "Other" doesn't count as an expansion, and a hidden row's saved choice is ignored but kept. All files written directly (no delegation).
Results: 52/52 with --real (653 scan sets, same as web/sets.js); new checks in test-core, test-setcatalogue, test-album and test-wardrobe.
Self-review (manual; code-review/verify not model-invocable): one over-long comment fixed, no other findings. The game can't be run from here.
In-game check: handed to the owner, who then ran the close. No details were reported, so the chip layout on Retail and the hidden row on Forever are confirmed only by tests with stand-in frames, and the Retail freeze time (#45) is still unknown.
