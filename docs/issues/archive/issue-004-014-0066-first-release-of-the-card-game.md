# Issue #66: First release of the card game

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 014
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/66

## What to build
The card game goes out in a new version, for Forever only, with the first eight opponents. The addon's page says that the paintings are made with AI.

**Needs the owner:** Check CurseForge's rules on AI art, play the release in Forever, and upload it.

## Acceptance Criteria
- [x] CurseForge's rules on AI-made pictures are read, and the page's text follows them
- [x] The addon's page and the changelog describe the card game and credit the AI art
- [x] The release zip contains the paintings and stays under 15 MB
- [x] The version is raised in both places and the old number is found nowhere else
- [x] Without interest in the game, a player sees no messages after turning them off
- [x] On Retail the Codex works as before
- [x] `node tests/run-all.js` passes, with new tests for this behaviour, also with `--real`
- [x] The owner has played the release version in the game and uploaded it

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #55
- #56
- #65

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: curseforge-description.md, changelog-0.3.0.md, README, summary, build-release.ps1, Toast.lua, Card*.lua, test-twoplayers.lua, CurseForge's moderation policies (22 October 2026)
Decisions made: Version 0.4.0, which also brings Retail support, as 0.3.0 was never released. CurseForge asks for a visible disclaimer on AI-made showcase images that may misrepresent the addon, and for a changelog; the page has the notice at the top and in the credits. Global Alt Helper's fix came out in 0.6.0, not 0.5.4. test-cardgame.lua loads the whole addon: every card message with the setting on, none with it off, no trace on Retail. A set forgets its person when its levels are corrected (weak spot of #55). Whole test run passed, with the real data. dist/CollectorsCodex-0.4.0.zip: 5.8 MB, 133 files, 95 pictures. Release from this branch by tag; master waits for the whole PRD
Blockers: None. The owner uploaded it to CurseForge. The owner checked the release in both games on 2026-12-31: the cards and paintings, a match, the sample card window, a new opponent, a famous one, and Retail without a Cards tab
