# Issue #62: Ask an NPC to play, get hints, and replay the ones you found

**Status:** closed
**Type:** HITL
**PRD:** [PRD-004](docs/prd/PRD-004-card-grid.md)
**PRD Issue #:** 010
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/62

## What to build
The player targets an NPC and asks, with a button and a chat command. One who plays answers in character and offers a match. Some others hint at who does play. Everyone else gives a short no. Found opponents and hints are kept on the Cards tab, and a found opponent can be replayed anywhere.

**Needs the owner:** Ask NPCs in Forever: one who plays, one with a hint, and one who isn't in the list.

## Acceptance Criteria
- [x] Asking a targeted NPC gives one of three answers: a match, a hint or a short no
- [x] NPCs are recognised by number, never by name
- [x] A hidden or missing target ID is handled, and the player is told
- [x] Asking in combat does nothing but say so
- [x] Found opponents and hints are saved for the account and shown on the Cards tab
- [x] Opponents not yet found aren't shown
- [x] Every hint leads to an opponent or an enemy in the list; a test checks this
- [x] `node tests/run-all.js` passes, with new tests for this behaviour
- [x] The owner has asked all three kinds of NPC in the game

## Parallelization
None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Blocked by
- #59
- #61

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-31 — Session start
Files explored: addon/CollectorsCodex/Cards.lua, CardHand.lua, CardTable.lua, CardOpponent.lua, Core.lua (/codex, IsSecret, InCombat), Luck.lua (NpcOf), CardView.lua (unit menus), CollectorsCodex.toc, prototypes/card-games/npcs.js, AllTheThings/db/Camelot (Forever's data: NPC numbers 253, 240 and 295 give quests there)
Decisions made:
- Built: CardNpcs.lua (list, Npcs.Answer/Ask, finds and hints in setCards.found/hints, the Opponents view); /codex ask in Core.lua; Cards tab row Rules, Opponents/Cards, Ask your target, Continue; an opponent's own zone (CardOpponent.Zone); marked tiles kept per opponent until the match starts.
- First list: William Pestle (253) plays; Marshal Dughan (240) and Innkeeper Farley (295) hint at him. Hogger comes with #64, the others with #65.
- No right-click menu line for now (owner agreed to the plan). Pestle must be found again by asking; his results are kept.
- Enemies always say no (UnitIsEnemy); neutral NPCs can be asked.
- A saved match waits when CardNpcs.lua isn't loaded (/reload without a restart).
- CORTEX delegation skipped: project not in ALLOWED_BASE_DIRS. All files direct.
- Self-review: the saved-match risk above found and fixed; the view drawn from the addon's own calls, two texts adjusted.
Blockers: none. Owner's check: Pestle found and both hints given, confirmed in the saved game data (2026-12-31 08:22)
