# Issue #20: PRD-001: Set page with the character wearing the set

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 020
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/20

## Acceptance Criteria
- [x] Clicking an Album tile opens that set's page; a way back returns to the Album as it was (same group, filters and scroll).
- [x] Clicking the set-progress popup opens the page of the first set it shows.
- [x] The page shows the set's name, level, armour type and a progress bar, and lists every piece with its icon, slot, owned or missing, and its source (from GAH's item data); hovering a piece shows the game's item tooltip.
- [x] The current character is shown wearing the set's pieces on a model that can be rotated. Try-on is checked in game on Forever first; if it doesn't work there, the page shows without the model and says why.
- [x] Unit tests cover the page's contents (piece rows, slots, sources, owned state).

## Parallelization

None. Every criterion works on the same page.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-09 — Session start
Files explored: ATT src/Classes/Transmog.lua (creates a hidden DressUpModel on Forever: SetUnit("player"), Undress, TryOn(link, slot)), GearQuestForever Log.lua (DressUpFrameModel:TryOn), GAH ItemScan.lua SourceOf (`from` = up to 3 ATT source paths, e.g. "World Drop > Cloth"), Codex Window (every page gets a tab), Album tiles, Toast click, GahBridge ITEM_FIELDS (no `from` yet).
Decisions made: (owner approved plan) model shows the current character undressed except for the set's pieces; drag to turn; page has no tab, "< Album" goes back; popup click opens its first row's set (a completed one comes first).
Built: SetPage.lua (SlotName/Rows/Header/Find pure; ns.ShowSet(key); DressUpModel via pcall, SetUnit("player") + Undress + TryOn("item:ID"), re-dressed after 0.3 s; "not available" text when the model can't be made or dressed; scrolling piece rows with icon, name green/grey, slot, first GAH source path, item tooltip), GahBridge copies `from` as a new string list, Window pages with `noTab` (no tab, not remembered as the reopen page), Album tile left-click -> ShowSet, Toast click -> first row's set, .toc loads SetPage.lua after Album.lua. Tests: test-setpage 16, gahbridge 25, window 10, toast 22; 23 of 23 with --real.
Self-review (manual; code-review skill not model-invocable): two test-side fixes (bridge test expected `from` dropped; stand-in frame returned functions for missing fields). No code findings. Security review: not applicable. Could not drive the change in game myself.
Blockers: none

### 2026-12-13 — Hide helm / hide cape (owner request after first in-game look)
Owner: "things look good, can you add a hide the cape option?" then "and helm". Folded into #20 (same file, same feature).
Built: "Hide helm" and "Hide cape" checkboxes beside "< Album"; saved account-wide in CollectorsCodexDB.setPage (hideHelm/hideCape, default false, non-true values read as false); SetPage.Worn(s, settings) leaves HEAD/CLOAK pieces off the try-on list (the model is undressed first, so the slot shows empty); clicking a box saves and redresses the shown set at once. Tests: test-setpage 24 (settings defaults, bad data, Worn filtering, tick/untick redress); 23 of 23 with --real.
