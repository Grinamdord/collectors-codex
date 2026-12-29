# Issue #39: PRD-003: Check Retail and Forever facts in game, and set the .toc Interface line

**Status:** closed
**Type:** HITL
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 001
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/39

## Acceptance Criteria
- [x] Forever's and Retail's interface numbers are recorded
- [x] Whether Forever's Sets tab has transmog sets is recorded
- [x] The transmog-set calls available under 12.x on both games are recorded, with any restriction found
- [x] The .toc Interface line lists only Forever's and Retail's numbers, and the Codex still loads on Forever
- [x] The tests pass (the accidental-globals check reads the .toc)

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: CollectorsCodex.toc, Core.lua (game info, slash command, InitDB), AttBridge.lua (C_TransmogCollection use), PRD-003 (reader, .toc, 12.x, Further Notes), ADR-021, tests/lua/test-core.lua; the game folder's .build.info (Retail 12.1.7.71586, Forever 1.60.1.71619) and ATT's/GAH's installed .toc Interface lines (read only).
Decisions made: Stayed on master (owner's choice for PRD-003, as in #40). Facts gathered by a `/codex gameinfo` command (owner's choice over pasted /run lines) that prints and saves a report in CollectorsCodexDB.gameinfo[game], read from SavedVariables after logout. Interface line: Forever's and Retail's current numbers only (owner's choice; no next-patch number). Built: ns.Game.Report / ReportLines / ShowReport in Core.lua (each call found by name, pcall'd, checked with issecretvalue; tried on the first set GetAllSets lists), the `gameinfo` slash word; 8 test-core checks (101 passed). Tests 49/49. .toc not yet changed: waits for the in-game numbers.
Blockers: none; the in-game run is the owner's step.

### 2026-12-29 — In-game results
`/codex gameinfo` run by the owner in both games; reports read from each game's SavedVariables.
- Forever: interface 16001 (1.60.1.71619), max level 60. No Sets tab in Collections (owner). The C_TransmogSets API exists and all 8 calls work. GetAllSets lists 1 set (a later-expansion cosmetic, hidden until collected); GetBaseSets 0.
- Retail: interface 120107 (12.1.7.71586), max level 90. All 8 calls work. GetAllSets 3,518 sets; GetBaseSets 167, and GetVariantSets on the first set's base returned none, so both look limited to the logged-in class.
- No secret values on either game. The source info has no quality field. Sets have no level field.
- Recorded in PRD-003's Further Notes, with what it means for the reader (#42): leave out sets that are hidden until collected and not collected; take every set from GetAllSets and group variants by baseSetID; take level and quality from the items.
- The .toc Interface line is now `16001, 120107`, with its comment rewritten. Tests 49/49.
- HITL (owner): after a full Forever restart with the new .toc, the Codex loads and the Card opens. Self-review (manual; code-review/verify not model-invocable): no findings. Found while checking: the Card's records line overlaps the streak line. That's an older layout bug, filed as quick issue #51.
