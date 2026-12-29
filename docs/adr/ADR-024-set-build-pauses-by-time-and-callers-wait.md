# ADR-024: The set build pauses by time spent, and work that needs the sets waits for it

## Status

Accepted.

## Context

GAH's item scan on Retail holds many times Forever's ~11,000 items, and ADR-021 adds thousands of transmog sets. Building
the set list in one frame would freeze the game (#45). How long a Retail build takes isn't known yet, and it depends on
the computer.

A build over several frames also makes "no sets yet" a normal state. Until now `Album.Data` returned nil only when GAH
had no scan, so the tracker dropped waiting loot, the popup skipped its snapshot, realm records skipped their login
update and card requests were answered with "none".

## Decision

- **The build steps take an optional `pause` function** and call it between small steps: copying GAH's items, grouping,
  reading transmog sets, merging and finding expansions. Without it they run in one go with the same result, so they
  stay testable without the game.
- **The Album runs the build as a coroutine** and gives it 8 ms per frame. The first share runs at once, so a small
  build is still ready within the call that asked for it.
- **While it runs, `Album.Data` returns nil and "Building sets…"**. The pages show that text, and the open one is
  redrawn when the build ends. A changed setting or a new scan starts the build again.
- **`Album.WhenReady(label, fn)` keeps work until the sets are ready**, then runs one entry per frame. Any code that
  isn't a page and gets nil from `Album.Data` must use it, or its work is lost.
- **A failed build isn't tried again** until the scan or a setting changes, so a redraw can't repeat it forever.

## Alternatives Considered

- **A fixed number of items per frame:** simpler, but too slow on a fast computer or too long a frame on a slow one, and
  there is no Retail measurement to choose the number from.
- **Splitting only on Retail:** keeps Forever untouched, but makes two paths to test, and the first share already lets a
  short build finish at once.
- **Showing the old sets during a rebuild:** no waiting text, but the list would ignore a setting just changed, and there
  are no old sets at login, when most of the waiting work is asked for.
- **Saving the built sets between sessions:** no build at login, but a large saved file and another copy that can be out
  of date.

## Consequences

- Lua 5.1 can't pause inside a sort, `pcall` or `gsub`. The items are therefore sorted in blocks of 1,024 item numbers,
  and `pause` must never be called in those places. The final sorts of the sets by name stay in one piece.
- GAH can change its data between two frames, so the item numbers are listed before any record is copied.
- Checking the owned pieces with ATT each time a page opens still runs in one frame. On Retail it may cause a short hitch
  when the sets appear.
