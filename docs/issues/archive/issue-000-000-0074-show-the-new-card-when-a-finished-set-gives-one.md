# Issue #0074: Show the new card when a finished set gives one

**Status:** closed
**PRD:** N/A
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/74

## Acceptance Criteria
- [x] Finishing a set of five or more items on Forever shows its card in the card window, saying which set was finished and that the card is on the Cards tab.
- [x] Several new cards, including ones won from enemies, show one after another; closing one opens the next. Nothing opens during a fight.
- [x] Each card is shown only once per session, even if the set's count dips and comes back. Sets finished long ago are never shown.
- [x] No window opens for sets with fewer than five items, with "Card messages" off, or on Retail.
- [x] A test command shows a sample of the window without saving anything.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2027-01-01 — Session start
Files explored: Toast.lua, CardDrop.lua, Cards.lua, People.lua, Core.lua, test-toast.lua, test-carddrop.lua, test-core.lua, docs/architecture.md
Decisions made: The owner approved the plan: set cards use the enemy card window and its waiting line; the window opens left of the popup while that is open; "/codex testcard set" shows a sample. Worked on master (no PRD). CORTEX delegation skipped: project not in ALLOWED_BASE_DIRS.
Blockers: none. Found: the popup and the card window can overlap (both are centred), so the window must move aside.
Built: CardDrop.FromSet, PreviewSet and Place; Toast.lua passes each new card on after showing its panel; the setting's help text says so.
Self-review: by hand. Fixed: the setting's help text was out of date; a long set name could run under the X.
Tests: full run with --real passed (76 of 76). Every criterion has a test. The owner checked the samples in the game: the look, the place beside the popup in both orders, and the enemy sample. Not seen yet: a really finished set.
