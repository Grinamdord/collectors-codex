# Issue #42: PRD-003: Transmog sets in the set list, merged with scan sets

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 004
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/42

## Acceptance Criteria
- [x] Tests fake the transmog-set API: sets and variants become plain sets with tmog: keys and scan-shaped pieces; a missing API gives an empty list
- [x] Tests for the merge: a fully covered scan set is removed, a partly overlapping one stays, input order doesn't change the result, no transmog sets leaves the scan sets unchanged
- [x] Transmog-set pieces count as owned exactly when ATT says so
- [x] Transmog sets show in the Album, the Wardrobe and the set page, with their armour type
- [x] On Forever, a replaced set's pieces keep their grades, and the one-time chat line prints once
- [x] The `--real` check compares the scan sets before the merge and still matches web/sets.js
- [x] A new transmog set after a patch rebuilds the Album's list

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: SetCatalogue.lua (Build, finish, Recount), Album.lua (Data, SetLevel), AttBridge.lua (Checker), GahBridge.lua (Items), Records.lua, Grades.lua, Tracker.lua, Toast.lua, SetPage.lua, Core.lua (ns.Game, InitDB); tests harness, test-album, real-sets.js, run-all.js; ADR-021, PRD-003; GAH's ItemScan.lua, ATT's Transmog.lua and Retail's saved gameinfo (all read only).
Decisions made: Staying on master (owner's standing choice for PRD-003). Plan approved by the owner with three choices: a variant's name is added to the set's name; variants sharing an item number share its grade (ADR-006 unchanged); a transmog set shows the replaced scan set's item for a look when the two differ, so its grade carries over. CORTEX delegation skipped (project not in its ALLOWED_BASE_DIRS).
Blockers: none
Findings: the source info's invType is one higher than the item's own slot number (head 2, chest 6), so the slot must come from the item. Retail's variants can share one item number with different sources, so owned state must be checked per source, not per item. Retail's GAH has no item scan saved yet (`/gah scanitems` is needed before the in-game check). Baseline: 50/50 with --real.
Built: TransmogSets.lua (Read, Count, ArmorOf); Catalogue.Merge (pure, `replaced` map; Build unchanged); Recount and AttBridge.Checker ask per source, with ATT's AccountUniqueSources for shared looks; Album.Data merges, keys on the transmog-set count and prints the one-time Forever line; Records.MoveReplaced; SetPage.Dress tries on by source. Tests: new test-transmogsets (36), more in test-setcatalogue, test-attbridge, test-records.
Results: 51/51; real-data pass 17/17 (653 scan sets, same as web/sets.js). Scale check: 653 real scan sets merged with 2,933 made-up transmog sets, no look lost.
Self-review (manual; code-review/verify not model-invocable): no findings. The game can't be run from here, so the in-game check is the owner's.
Known limits: the first Retail build runs in one frame (#45). An item neither GAH nor the game has loaded shows as "Item <number>" until the next rebuild. The Forever replacement is only covered by faked data, since Forever has no usable transmog sets.
In-game check: handed to the owner, who then ran the close. No details were reported, so how long the first Retail build freezes is still unknown (#45 needs it).
