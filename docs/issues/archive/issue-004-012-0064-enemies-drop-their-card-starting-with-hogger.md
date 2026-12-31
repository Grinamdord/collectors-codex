# Issue #64: Enemies drop their card, starting with Hogger

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 012
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/64

## What to build
Defeating a listed enemy for the first time gives their character card, always and never by chance. The Codex shows it in its own small window, as it can't be an item in the loot window. How the defeat is noticed follows from the loot test in the card preview: looting the body, or a message about a kill.

**Needs the owner:** Run the loot test in Forever and send the result; then defeat Hogger and see the card.

## Acceptance Criteria
- [x] The way a defeat is noticed is chosen from the loot test's result and written down as an ADR
- [x] The first defeat gives the card, once per account
- [x] No combat log is used, and hidden values are never read
- [x] An enemy that isn't in the list does nothing
- [x] It works when the enemy is defeated in a group, or the limits are written down
- [x] The card messages setting also covers this window
- [x] `node tests/run-all.js` passes, with new tests for this behaviour
- [x] The owner has won Hogger's card in the game

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #63

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: CardNpcs.lua, CardOpponent.lua, CardRules.lua, CardMatch.lua, CardTable.lua, Cards.lua, Luck.lua, Toast.lua, Settings.lua, Core.lua, test-cardnpcs.lua, the card preview's loot test, PRD-001's API checks, issue #56
Decisions made: The owner's loot test showed PARTY_KILL, UNIT_DIED, LOOT_READY and LOOT_OPENED all naming the creature
(killed alone). A defeat is noticed by PARTY_KILL or LOOT_READY (ADR-037). Built: CardDrop.lua (window, waits out a fight,
/codex testcard), Hogger's entry and painting, the ability Rampage, the setting "Card messages" (cards.messages; #56 uses
the same one), Farley's hint now leads to Hogger, a card lookup that covers enemies. Also fixed an older test in
test-cardtable.lua that failed at random when Pestle's Candlelight touched the checked tile.
Self-review: by hand, with the new pages drawn. Pick Pocket on a living enemy also opens a loot window: skipped.
Tests: 75 of 75 with --real.
Blockers: None; the loot test was done. Not tried in a group. Hogger's NPC number is 448 by ATT's Forever data (quest 176); confirmed in the game (see below)
In-game check: the owner picked Hogger's pocket and got no card, then defeated him and got it. The saved data has
`hogger` in the won cards, which also confirms NPC number 448. Still to see: a defeat in a group.
