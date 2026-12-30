# Issue #46: PRD-003: Ship Retail release 1

**Status:** closed
**Type:** HITL
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 008
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/46

## Acceptance Criteria
- [x] On Retail in game: the Album shows transmog and scan sets, the free roll runs once
- [ ] On Retail in game: new pieces get graded (not seen yet; verify later)
- [x] On Retail in game: the Card, Here, the Wardrobe, the set page, the popup and the tooltip lines work
- [x] The "in progress" login line is removed
- [x] docs/curseforge-description.md lists Retail (solo for now)
- [x] The release zip builds and the tests pass

## Parallelization
- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): the in-game checks; removing the "in progress" line; building the release zip
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): docs/curseforge-description.md lists Retail

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: Core.lua (RETAIL_LINE, PLAYER_LOGIN), CollectorsCodex.toc, GahBridge.lua, tests/lua/test-core.lua, tests/run-all.js, tests/real-sets.js, tools/build-release.ps1, docs/curseforge-description.md, README.md, PRD-003, the logs of #40 and #42 to #45; GAH's SaveGuard.lua and both games' saved files (read only).
Decisions made: On master (owner's standing choice for PRD-003). CORTEX delegation skipped (project not in its ALLOWED_BASE_DIRS). Owner approved the plan: version 0.2.0, and the CurseForge upload held until a GAH release has its fix #22 (assumed to be 0.5.4). Built: Core.lua no longer has RETAIL_LINE or listens for PLAYER_LOGIN; .toc at 0.2.0; the CurseForge text and the README list Retail as solo and name the GAH version Retail needs.
Blockers: the published GAH 0.5.3 doesn't have GAH's fix #22 (commit 9b2ef81, not released yet). Without it a full Retail item scan makes GAH's saved file too big to load and its data is lost, and the Codex's page tells players to run that scan. The Retail upload should wait for a GAH release with the fix.
Findings: baseline 53/53 with --real. The Codex is linked into Retail, and Retail's GAH has a full scan (110,561 items, saved packed; GAH unpacks it before the Codex loads). Version 0.1.0 is already released, so this release needs a new number.
Results: 52/52 fixtures and 18/18 real-data checks; the login test was seen failing first. dist/CollectorsCodex-0.2.0.zip builds with 28 files.
Self-review (manual; code-review/verify not model-invocable): no findings. The game can't be run from here, so the in-game check is the owner's.

### 2026-12-29 — Close attempted, stopped
Not closed. The owner ran /close-issue 46 without reporting the in-game check, and two problems turned up:
- Version: Core.lua's ns.VERSION is still 0.1.0 (incident-007), so the built 0.2.0 zip is wrong. Not fixed yet.
- Free roll on Retail: the owner's saved data has freeRollAt set on 2026-12-27 and no graded pieces, from before Retail had a full item scan. Grades.FreeRoll marks itself done even when it graded nothing, and never runs again, so collected Retail pieces stay ungraded. GahBridge.Items also accepts a scan that is still running (GAH sets scannedAt only at the end), so a new player who opens the Codex during the scan can lose most of the free roll. Not fixed yet.

### 2026-12-29 — Session start (resumed after the stopped close)
Files explored: Grades.lua (FreeRoll), GahBridge.lua, Album.lua (build runner, Data), Core.lua (ns.VERSION), test-grades, test-album, test-setbuild, tests/run-all.js, tools/build-release.ps1, incident-007; GAH's ItemScan.lua and the Retail saved files (read only).
Decisions made: owner approved the plan. Built: Grades.FreeRoll takes GAH's scan time, waits until a scan has finished, and saves that time (freeRollScan). Grades.FreeRollDue lets a 0.1.0 roll that graded nothing run once more; existing grades never change. The Album prints one line a session while the roll waits. Core.lua's version is 0.2.0, and run-all.js fails if it differs from the .toc. Glossary and architecture updated.
Known limits: a stopped, never finished scan gives no free roll; a 0.1.0 roll that was only partly complete isn't repaired; a full rescan interrupted before the first free roll still looks finished (GAH keeps the old scan time).
Blockers: GAH's latest release is still 0.5.3, without its fix #22, so the CurseForge upload still waits.
Results: new tests seen failing first. All 27 Lua tests, 25 globals checks, the version check and the 18 real-data checks pass. The 0.2.0 zip was rebuilt (28 files) and its files match the addon folder.
Self-review (manual; code-review/verify not model-invocable): one over-long comment fixed, no other findings. No security-sensitive code touched. The game can't be run from here, so the in-game check is the owner's.

### 2026-12-29 — In-game check on Retail, first results
Seen by the owner: the free roll graded 14,916 pieces; the window says 0.2.0; the Album lists 5,331 sets with so-far grades.
Found: the Album lists sets with nothing to count ("0 / 0": Earthen (Leather), Mind-Seeker), from scan pieces without a look (incident-008). Not fixed yet.
Still to report: the second login, transmog-set variants, the Card, the set page, the Wardrobe, Here, the test popup and the tooltip line.

### 2026-12-29 — Sets with nothing to collect
Decisions made: the owner asked for the fix. SetCatalogue.DropEmpty leaves out every set whose pieces have no look, for item-set and named sets alike; the Album calls it after Merge, so every page follows. Build and Merge are unchanged, so the scan sets still match GAH's web/sets.js. PRD-001's "the game's own sets always stay, whatever their size" now has this one exception.
Results: new tests seen failing first. 27 of 27 Lua tests, 25 globals checks and 19 real-data checks pass (one new: every listed set has something to collect; on Forever 650 of 653 scan sets do). The 0.2.0 zip was rebuilt and matches the addon folder. The Retail count can only be seen in game.
Self-review (manual): no findings.

### 2026-12-29 — In-game check passed
The owner confirmed all nine Retail steps in game. Not seen yet: a newly obtained piece being graded on Retail. The CurseForge upload waits for a GAH release with its fix #22.
