# Issue #40: PRD-003: Game info, and Retail runs in solo mode

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 002
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/40

## Acceptance Criteria
- [x] Game info reports Forever or Retail from the client, and the max level (60 on Forever)
- [x] Tests fake both clients and check the game and the max level
- [ ] On Retail a login prints the one "Retail support is in progress" line
- [ ] On Retail no channel is joined and no whisper is sent; the community setting can't be turned on
- [ ] On Retail the Community tab and the Commission show "Not on Retail yet", and the Card has no record or season lines
- [ ] On Retail the Settings page hides the settings that do nothing there
- [x] On Forever nothing changes; the existing tests pass unchanged

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-26 — Session start
Files explored: Core.lua, Comms.lua, CardView.lua, Records.lua, Calendar.lua, Season.lua, Community.lua, Card.lua, Here.lua, Settings.lua, Minimap.lua; tests/lua/harness.lua, test-core.lua, test-settings.lua, test-community.lua, tests/run-all.js; GAH's GetBuildInfo rule (read only).
Decisions made: Stayed on master (owner's choice, as in PRD-002). Retail counts no season points, streak or records in release 1 (owner: "Don't count them"). Built: ns.Game in Core.lua (IsRetail from GetBuildInfo's version not starting "1.", Name, MaxLevel = 60 on Forever / the game's cap on Retail, Community = false on Retail, NOT_YET and RETAIL_LINE texts), kept in Core so no new file needs a full restart and every test gets it (ADR-019). Retail login line at PLAYER_LOGIN. Records.lua, Calendar.lua and Season.lua stop at load on Retail (their consumers already skip a missing module); Community.lua registers a one-line "isn't on Retail yet" tab instead. Comms.IsOn() is false on Retail and SetOn does nothing; the saved choice is kept. Settings may carry `available`; ns.Settings() leaves out unavailable ones (community.on, card.hidden on Retail). /codex community words print "Not on Retail yet." on Retail. Card's and Here's Commission line read "Daily Commission: Not on Retail yet." New tests/lua/test-retail.lua (12 checks); test-core gained game-info, login, slash and settings checks. Tests 49/49.
Self-review (manual, code-review/verify not model-invocable): no findings.
Blockers: none

### 2026-12-27 — HITL
Forever (owner, in game): all five steps passed: the Card's Commission and streak lines, Here's Commission line, the Community tab, Settings' Community group, `/codex today`; no Retail login line.
Retail: not checked. The Codex isn't linked into Retail's `_retail_\Interface\AddOns` (only GAH and ATT are there), so the four Retail criteria stay open as verify-later. tests/lua/test-retail.lua covers them with a faked Retail client in the meantime.
