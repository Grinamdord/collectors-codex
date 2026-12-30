# Issue #48: PRD-003: Community on in Retail, with realm-qualified names

**Status:** closed
**Type:** AFK
**PRD:** [PRD-003](docs/prd/PRD-003-retail-support.md)
**PRD Issue #:** 010
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/48

## Acceptance Criteria
- [x] On Retail the community can be on: the channel is joined and whispers are sent
- [x] Names include their realm when shown and whispered on Retail
- [x] The Community tab and the Card's record and season lines show on Retail
- [x] Tests cover realm-qualified names in the community messages
- [x] Forever's community is unchanged
- [ ] Verify later (doesn't block the close): a second Retail player, ideally on a connected realm, exchanges cards, records and notices

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-29 — Session start
Files explored: Core.lua (ns.Game, slash words), Comms.lua, CardView.lua, Records.lua, Season.lua, Community.lua,
Calendar.lua, Card.lua, Here.lua, tests/lua/ (harness, test-comms, test-retail, test-realmdata), README, the CurseForge
page text, Blizzard's UI source (live branch: NameUtil.lua, ChatFrame.lua, the ChatInfo docs).
Findings:
- Retail's GetUnitName("player", true) gives no realm for the own character; addon-message senders come as Name-Realm.
- The live UI source has RemoveChannel as a chat frame method; HideFromChat only tries the older global.
- Season.Now falls back to the computer's own clock without Calendar.lua, which stays off on Retail until #49.
- Baseline before any change: node tests/run-all.js, 54 of 54 passed.
Decisions made:
- Worked on master (owner's choice), like #39-#47. Plan approved by the owner.
- Comms.Qualify is the one place a Retail name becomes Name-Realm (own name, channel members, senders, lookups, menus);
  Forever names pass through. A bare name means the own realm; a secret or unknown realm gives no name.
- The community gate (ns.Game.Community) is gone. ns.Game.Daily covers only the Commission, hot zone and streak, which
  keep "Not on Retail yet" until #49, since their zone list is classic.
- The realm clock moved to Core (ns.RealmNow), so Retail seasons change month by realm time without Calendar.lua.
- HideFromChat also uses the chat frame's RemoveChannel method. No new addon files: /reload is enough.
- README and the CurseForge page still say Retail is solo; they change with the release in #50.
Self-review: read the full diff by hand, no findings left open. All 28 Lua test files, the globals checks and the
real-data pass (19 checks) passed; run in parallel instead of through run-all.js. The game itself can't be driven from here.
CORTEX delegation skipped (project not in its allowed folders); every file written directly.
Blockers: ADR-026 asks for the realm key to be checked in game before #48 relies on it; the saved Retail game report
(2026-12-29 20:09) has no realm key, so that check is still open.
Verified in game by the owner (2026-12-29): all checks passed on Retail (realm key line, channel join, own card by full
name, Community tab, hunt notice, Card lines) and Forever (Card and Community tabs as before).

### 2026-12-29 — Closed
Still open: the two-player check on Retail.
