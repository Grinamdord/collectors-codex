# Issue #37: PRD-002: Hide-card switch on the Settings page

**Status:** closed
**Type:** AFK
**PRD:** [PRD-002](docs/prd/PRD-002-settings-page.md)
**PRD Issue #:** 003
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/37

## Acceptance Criteria
- [x] CardView registers a "Hide my card from other players" on/off setting in the Community group, using the same hidden-state functions as `/codex hidecard`
- [x] With the box ticked, another Codex user asking for the card is told it's hidden, exactly as after `/codex hidecard`
- [x] `/codex hidecard` still works, and the page shows its change on the next draw
- [x] Tests: test-cardview checks the setting is registered and that hiding makes a card request answer "hidden"; test-core checks `/codex hidecard` ends in the same setter; `node tests/run-all.js` passes
- [x] In game: ticking the box hides the card, and the choice survives `/reload`

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-24 — run-prd agent
Plan (ADR-020 pattern, as #35 did for the set size):
- `CardView.lua`: register `card.hidden` at load time (group Community, order 2, toggle, label "Hide my card from
  other players", one-line help), get = `View.IsHidden`, set = `View.SetHidden` (stays quiet). Guarded by
  `if ns.RegisterSetting`.
- `Core.lua` `/codex hidecard`: keep the `Need` check and chat lines; change the value through
  `ns.ChangeSetting("card.hidden", not ns.CardView.IsHidden())`. `/codex card` unchanged.
- Tests: test-cardview checks the registration and that `ns.ChangeSetting("card.hidden", true)` makes card and set
  requests answer `X:hidden`; test-core registers a stub `card.hidden` setting so the hidecard checks prove the
  command ends in the registered setter (listing-order check updated for the extra Community row).
Result: implemented as planned; `node tests/run-all.js` 48 of 48 passed. Self-review: no findings needing a fix. The
in-game criterion is left for the owner (tick the box, `/reload`, check it stays ticked and a card request gets "hidden").

In-game check (owner, 2026-12-24): passed. Ticking the box hid the card, /codex hidecard flipped it and the box followed, and the choice survived /reload. Verify later (won't block the close): another player asking for the hidden card is told it's hidden; covered by test-cardview. Merged to master by run-prd (c1321ce; test-core listing-order line resolved to the combined order in a0b7432).
