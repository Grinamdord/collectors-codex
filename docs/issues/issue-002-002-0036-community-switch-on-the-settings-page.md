# Issue #36: PRD-002: Community switch on the Settings page

**Status:** open
**Type:** AFK
**PRD:** [PRD-002](docs/prd/PRD-002-settings-page.md)
**PRD Issue #:** 002
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/36

## Acceptance Criteria
- [ ] Comms registers a "Community" on/off setting in the Community group, using the same on/off functions as `/codex community`
- [ ] Turning it off on the page leaves the channel and sends nothing; turning it on rejoins; the title bar's online count updates at once
- [ ] `/codex community` still works, and the page shows its change on the next draw
- [ ] Tests: test-comms checks the setting is registered and that off leaves the channel and empties the queue; test-core checks `/codex community` ends in the same setter; `node tests/run-all.js` passes
- [ ] In game: flipping the checkbox changes the online count, and the choice survives `/reload`

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
