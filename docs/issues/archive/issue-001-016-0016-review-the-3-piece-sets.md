# Issue #16: PRD-001: Review the 3-piece sets

**Status:** closed
**Type:** HITL
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 016
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/16

## Acceptance Criteria

- [x] The owner has seen the 65 three-piece sets with their pieces.
- [x] The decision (all, a chosen list, or none) is applied to the set list setting.
- [x] The decision is noted in the PRD.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-23 — Session start
Files explored: SetCatalogue.lua (DEFAULT_MIN 4; Build keeps game sets always and named sets with >= minPieces), Core.lua (db.sets.minPieces saved, default 4; /codex setsize N), Album.lua and Toast.lua (rebuild on a minPieces change), tests/real-sets.js (compares with GAH at 4), PRD-001 Sets section. A scratch run of SetCatalogue on the real saved file at minPieces 3 lists 68 named 3-piece sets (the PRD counted 65 on older data).
Decisions made (owner, 2026-12-23): shown all 68 named 3-piece sets with their pieces (grouped: PvP rank pieces 29, Silvered Chain/Filigreed look-alikes 11, level-53 trios 8, other 20); the owner chose to include all of them. Plan approved: default minimum 3, a saved 4 moved to 3 once (marked so a later choice of 4 stays), real pass compared at 3 and 4, decision noted in the PRD.
Built: SetCatalogue.DEFAULT_MIN 3; Core.InitDB default 3 plus the one-time move (db.sets.threeReviewed); test-core +3 checks, test-setcatalogue default check; tests/real-sets.js compares with GAH at 3 and 4 (641 sets at 3, matching GAH set by set); PRD-001 Sets section and open questions updated. Full run with --real: 47 of 47.
Self-review: manual (code-review skill not model-invocable): no findings.
Blockers: none

### 2026-12-24 — HITL verification
Owner checked steps 1-6 in game: `/codex setsize` says 3 after `/reload` (the saved 4 was moved once); Foreman (2 of 3) and the 3-piece Warlord's / Marshal's sets show in the Album; no notice flood from the added sets; `/codex setsize 4` survives a `/reload` and hides Foreman; back to 3.
