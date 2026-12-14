# ADR-005: The set page is a page without a tab, reached by clicking a set

## Status

Accepted

## Context

Issue #20 adds a page for each set: its pieces, and the current character wearing them. It's opened from an Album
tile or the set-progress popup (#19). The window's pages so far each had a tab, and the window reopened on the last
page shown. A set page needs a set chosen by a click, so a tab for it, or reopening on it after a reload, has nothing
to show.

## Decision

Pages can register with `noTab`. Such a page gets a content frame but no tab, doesn't take a slot in the tab row, and
isn't saved as the page to reopen on. The set page is the first: `ns.ShowSet(key)` records the set and opens the
page, and its "< Album" button goes back to the Album, which keeps its group, filters, search and scroll while
hidden. The model is a `DressUpModel` set to the player, undressed, then wearing only the set's pieces that have a
look. "Hide helm" and "Hide cape" (saved account-wide) leave those pieces off. If the model can't be made or dressed,
the page says so and still works.

## Alternatives Considered

- **A "Sets" tab with a set picker.** It duplicates the Album's search and filters, and it opens empty.
- **The game's own dressing room (`DressUpFrame`).** It shows the pieces but not owned or missing pieces or sources,
  and it's a Blizzard frame the Codex would be driving from outside.

## Consequences

- Later detail pages (for example a piece or a zone) can reuse `noTab` and `ns.OpenPage`.
- After a reload the window opens on the Album, not on the last set looked at.
- The model always shows the set on the character you're playing; other characters' looks aren't shown.
