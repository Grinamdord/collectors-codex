# Issue #8: PRD-001: Wardrobe page with try-on

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 008
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/8

## Acceptance Criteria

- [x] The Wardrobe lists sets, with the same filters as the Album.
- [x] Choosing a set shows it tried on (or the piece list, if try-on doesn't work on Forever).
- [x] Owned and missing pieces are marked.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-20 — Session start
Files explored: PRD-001 story 39 and the #20 try-on note (DressUpModel, SetUnit player, Undress, TryOn), Album.lua (Filter/Sort/Settings/Label/Cycle, chips, pooled tiles), SetPage.lua (Panel, NewModel, Dress, ShowModel, hide boxes, Rows), Window.lua (820x580, RegisterPage, tabs), tests/lua/test-setpage.lua (stand-in frames and model).
Decisions made: owner, 2026-12-21: the Album + set page already cover story 39 on their own, so the Wardrobe is a browse-and-try page: a filterable set list with one large model that redresses on click, no page change. Filters are shared with the Album (the same saved choices).
Built (plan approved): SetPage.lua refactor (tests first: +3 pinning the delayed second dressing; 43 before and after): Panel, Dress, AddModel (model + hint + not-available text), NewHideBox (optional y), TickHideBoxes, ShowModel (delayed redress now checks frame.set, not SetPage.key) and RowTooltip are shared SetPage functions. New Wardrobe.lua (tab after Here): list column (own search box; Level/Armour/Show/Sort click-to-cycle buttons writing Album.Settings; summary; pooled 20px rows coloured like the Album's tiles; chosen row highlighted), model column (shared model and hide boxes), details column (SetPage.Header facts, grade, bar, 'N owned, N missing' line, pieces green owned / grey missing with item tooltips, 'Open set page'). Pure: List, Pick (chosen key kept; first set stands in when filtered out), RowLook, PieceSummary. Model redressed on a full refresh or a changed set, not on a filter click that keeps the set. Tests: test-wardrobe.lua (35).
Self-review (manual, code-review skill not invocable): no findings; load order (Wardrobe loads before SetPage.lua but calls it only from Build/Refresh) and column widths checked. 33 of 33 passed with --real; HEAD still db4186d. In-game check passed (owner, 2026-12-21), with one request: zoom for the model. Added to the shared model (set page and Wardrobe): mouse wheel zooms with SetPortraitZoom from 0 (whole character) to 0.7 in 0.1 steps (SetPage.Zoom, pure, rounded so steps don't drift), kept on the model and put back after SetUnit so a redress or another set keeps the zoom; hint now 'Drag to turn, scroll to zoom'. Tests: test-setpage +7 (50), test-wardrobe +1 (36); 32 of 32 passed. Zoom checked in game by the owner (2026-12-21). Also at the owner's request, committed separately (5e32afa): the set-progress popup stays until closed with an X, and looks learned while it is open are added to it.
Blockers: none.
