# Issue #45: PRD-003: Set build spread over frames for large scans

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 007
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/45

## Acceptance Criteria
- [x] The set build is split over several frames
- [x] The Album, the Wardrobe and Here show "building sets…" while it runs, then the sets
- [x] A test checks the split build gives the same sets as a one-frame build
- [x] Forever's build still finishes promptly, and the tests pass

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: Album.lua (Data, Refresh), SetCatalogue.lua (Build, Merge, FillExpansions, Recount), TransmogSets.lua (Read), GahBridge.lua (Items), and every Album.Data caller: Here, Wardrobe, SetPage, Card, CardView, Toast (Prime, Check, Preview), Tracker (SetPieces, Flush), Records (Update); tests harness, run-all.js, real-sets.js; ADR-021, ADR-023, PRD-003.
Decisions made: On master (owner's standing choice for PRD-003). CORTEX delegation skipped (project not in its ALLOWED_BASE_DIRS, as recorded in #42/#43). Plan approved by the owner as proposed.
Blockers: none. Retail's saved GAH file has no usable item scan yet, so the real Retail build time can't be measured from here.
Findings: baseline 52/52 with --real. The tracker drops waiting pieces, and the popup and records skip their login work, when Album.Data returns nil; a split build makes that nil a normal state, so each must wait for the sets instead.
Built: a build runner in Album.lua (coroutine, 8 ms a frame through C_Timer.After(0), first share at once; restarts when a setting or the scan changes; a failed build is reported once and not retried until something changes; Album.WhenReady keeps work until the sets are ready, one entry a frame). GahBridge.Items, SetCatalogue.Build/Merge/FillExpansions and TransmogSets.Read take an optional pause; without it they run in one frame as before. Items are sorted in blocks of 1,024 numbers, since a sort can't pause. GAH's item numbers are listed first, so a GAH scan during a build can't break it. The Album, Wardrobe, Here, Card and set page show "Building sets…" and the open one is redrawn. Tracker, popup, records and card requests wait instead of dropping their work. All files written directly (no delegation).
Tests: new test-setbuild (34); waiting checks in test-tracker, test-toast, test-records and test-cardview; real-sets.js compares the split and one-frame builds on the real Forever scan.
Known limits: the ATT re-check on opening a page (Recount) still runs in one frame; it isn't part of the build. The real Retail build is untimed until `/gah scanitems` has been run there.
Results: 53/53, real-data pass 18/18 (653 scan sets, same as web/sets.js; the split build, paused 1,841 times, equals the one-frame build).
Self-review (manual; code-review/verify not model-invocable): no findings. The game can't be run from here, so the in-game check is the owner's.
Closing note: the owner ran /close-issue 45 without reporting the in-game check. The criteria on the pages and on promptness are ticked on tests with stand-in frames and a stand-in clock. Still to see in game: the build time on Forever and Retail, the pages filling in by themselves, and whether the game hitches as the sets appear.
