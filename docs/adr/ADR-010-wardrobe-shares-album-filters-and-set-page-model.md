# ADR-010: The Wardrobe shares the Album's saved filters and the set page's model

## Status

Accepted

## Context

Issue #8 asks for a Wardrobe page of sets with a try-on (PRD story 39), with "the same filters as the Album". By the
time it was picked up, the Album (filters, sort, search) and the set page from #20 (the character wearing one set,
owned and missing pieces) already let a player see any set. The owner chose a page for browsing looks: a set list
beside one large model that changes outfit on a click, without leaving the page.

## Decision

- **Filters:** the Wardrobe's Level, Armour, Show and Sort buttons read and write the Album's own saved choices
  (`Album.Settings`), and its list is `Album.Filter` then `Album.Sort`. Changing a filter on either page changes it on
  both. The search box is each page's own and isn't saved, as the Album's isn't.
- **Model:** the model code moved from local functions to shared `SetPage` functions (`Panel`, `AddModel`, `Dress`,
  `ShowModel`, `NewHideBox`, `TickHideBoxes`, `RowTooltip`, `Zoom`). Both pages use the same model, the same saved
  hide-helm and hide-cape choices and the same mouse-wheel zoom. The delayed second dressing checks the page's own shown
  set (`frame.set`), not `SetPage.key`, so it works on any page with a model.
- **Choice:** the chosen set lasts for the session. When a filter hides it, the first listed set stands in, and the
  choice returns when the filter is cleared. A filter click that keeps the same set doesn't dress the model again, so
  a turned or zoomed model stays as it is.

## Alternatives Considered

- **No new page.** The Album and the set page already cover story 39, but changing sets means going back and forth
  between pages, which is slow for comparing looks.
- **A try-on preview inside the Album.** It would crowd the Album's grid and fight with its tooltips.
- **Separate Wardrobe filters.** Two sets of saved choices for the same lists would drift apart. The issue asked for
  the same filters.

## Consequences

- A filter change made on one page shows on the other the next time it opens.
- A change to the model (dressing, hide choices, zoom) changes both pages together. Its tests live in
  `test-setpage.lua`.
- The Wardrobe loads before `SetPage.lua` in the .toc, so it may call `ns.SetPage` only after loading (Build and
  Refresh), never while its file loads.
