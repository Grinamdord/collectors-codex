# Issue #66: First release of the card game

**Status:** open
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 014
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/66

## What to build
The card game goes out in a new version, for Forever only, with the first eight opponents. The addon's page says that the paintings are made with AI.

**Needs the owner:** Check CurseForge's rules on AI art, play the release in Forever, and upload it.

## Acceptance Criteria
- [ ] CurseForge's rules on AI-made pictures are read, and the page's text follows them
- [ ] The addon's page and the changelog describe the card game and credit the AI art
- [ ] The release zip contains the paintings and stays under 15 MB
- [ ] The version is raised in both places and the old number is found nowhere else
- [ ] Without interest in the game, a player sees no messages after turning them off
- [ ] On Retail the Codex works as before
- [ ] `node tests/run-all.js` passes, with new tests for this behaviour, also with `--real`
- [ ] The owner has played the release version in the game and uploaded it

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #55
- #56
- #65

## Working Log
<!-- address-issue appends timestamped entries here -->
