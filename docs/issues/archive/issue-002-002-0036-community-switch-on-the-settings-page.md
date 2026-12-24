# Issue #36: PRD-002: Community switch on the Settings page

**Status:** closed
**Type:** AFK
**PRD:** [PRD-002](docs/prd/PRD-002-settings-page.md)
**PRD Issue #:** 002
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/36

## Acceptance Criteria
- [x] Comms registers a "Community" on/off setting in the Community group, using the same on/off functions as `/codex community`
- [x] Turning it off on the page leaves the channel and sends nothing; turning it on rejoins; the title bar's online count updates at once
- [x] `/codex community` still works, and the page shows its change on the next draw
- [x] Tests: test-comms checks the setting is registered and that off leaves the channel and empties the queue; test-core checks `/codex community` ends in the same setter; `node tests/run-all.js` passes
- [x] In game: flipping the checkbox changes the online count, and the choice survives `/reload`

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-24 — run-prd agent
Plan (unattended, no approval wait):
- `Comms.lua`: register `community.on` at load time (group "Community", order 1, toggle, label "Community", one-line
  help), get = `Comms.IsOn`, set = `Comms.SetOn`; guarded by `if ns.RegisterSetting`. `Comms.SetOn` already leaves the
  channel, empties the queue and calls `ns.UpdateOnline` at once, and prints nothing, so it stays as is.
- `Core.lua`: `/codex community` keeps its `Need` check and chat line but changes the value through
  `ns.ChangeSetting("community.on", not ns.Comms.IsOn())`. `/codex commtest` unchanged.
- Tests: test-comms checks the registration and that off/on through `ns.ChangeSetting` leaves/rejoins and empties the
  queue; test-core registers a stub `community.on` and checks the slash command ends in it.
Result: implemented as planned. `node tests/run-all.js`: 48 of 48 passed (test-comms 66 checks, test-core 79). Self-review
found nothing to fix; the slash command prints its line and then calls `ns.ChangeSetting`, the same order as
`/codex setsize`. The in-game criterion (checkbox changes the online count, survives `/reload`) is not yet checked.

In-game check (owner, 2026-12-24): passed. Unticking Community changed the title bar's online count at once with no chat line, ticking brought it back, and the choice survived /reload. Merged to master by run-prd (a6c75d5, merge clean).
