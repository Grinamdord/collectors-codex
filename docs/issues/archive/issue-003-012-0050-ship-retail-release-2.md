# Issue #50: PRD-003: Ship Retail release 2

**Status:** closed
**Type:** HITL
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 012
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/50

## Acceptance Criteria
- [ ] Verify later (doesn't block the close): two players on one Retail realm see each other, swap cards, and share records, seasons and hunts
- [x] The Commission and hot zone on Retail name zones from the Retail list
- [x] docs/curseforge-description.md lists the community on Retail
- [x] The release zip builds and the tests pass

## Parallelization
- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): the two-player check; the Commission and hot zone check; building the release zip
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): docs/curseforge-description.md lists the community on Retail

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: README.md, docs/curseforge-description.md, tools/build-release.ps1, the .toc, Core.lua (ns.VERSION, a
comment on ns.RealmNow), the log of #46, the GitHub releases (only 0.1.0 is published there)
Decisions made:
- Owner's choices: version 0.3.0, and #50 stays open until the two-player check has passed.
- Built: 0.3.0 in the .toc and Core.lua; the CurseForge text and README list the community on Retail; one stale comment
  in Core.lua fixed. No GitHub release was made and nothing was uploaded.
- The Commission and hot zone on Retail were seen in game by the owner for #49.
- Results: 54 of 54 tests and 19 real-data checks pass. dist/CollectorsCodex-0.3.0.zip (28 files) matches the addon folder.
- Self-review (by hand): one awkward sentence fixed, no other findings.
- Work is on master, the owner's standing choice for PRD-003.
Blockers:
- The live two-player check needs a second Retail player with 0.3.0; the owner has none (see below).
- The CurseForge upload waits for a Global Alt Helper release with its fix #22 (0.5.3, the latest, lacks it).

### 2026-12-29 — Closed without a second player
Decisions made: the owner has no second player, and chose an automated stand-in and closing with the live check left for
later. tests/lua/test-twoplayers.lua runs whole copies of the Codex as two connected-realm players and a newcomer, with
only the game simulated: finding each other, picks, records, seasons, cards, hunts, sync, leaving, and the send limits.
Results: 35 checks pass there, and it fails for each of eight bugs put in on purpose. 55 of 55 tests and 19 real-data checks
pass. The addon's files didn't change, so the 0.3.0 zip is current.
Not shown by it: that Blizzard's servers deliver the channel list and whispers between two real Retail players.
