# Issue #37: PRD-002: Hide-card switch on the Settings page

**Status:** open
**Type:** AFK
**PRD:** [PRD-002](docs/prd/PRD-002-settings-page.md)
**PRD Issue #:** 003
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/37

## Acceptance Criteria
- [ ] CardView registers a "Hide my card from other players" on/off setting in the Community group, using the same hidden-state functions as `/codex hidecard`
- [ ] With the box ticked, another Codex user asking for the card is told it's hidden, exactly as after `/codex hidecard`
- [ ] `/codex hidecard` still works, and the page shows its change on the next draw
- [ ] Tests: test-cardview checks the setting is registered and that hiding makes a card request answer "hidden"; test-core checks `/codex hidecard` ends in the same setter; `node tests/run-all.js` passes
- [ ] In game: ticking the box hides the card, and the choice survives `/reload`

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->
