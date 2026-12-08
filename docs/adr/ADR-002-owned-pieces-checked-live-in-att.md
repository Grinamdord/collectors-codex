# ADR-002: Owned pieces are checked live in ATT, and counting follows ATT's mode

## Status

Accepted

## Context

A set card shows how many pieces are owned. GAH's saved item scan has a collected flag per item, but it is only as
fresh as GAH's last scan. On WoW: Forever, many looks are tracked under Forever's own appearance source numbers,
which the game's item-number lookup misses. A look can also be owned through a different item with the same
appearance. AllTheThings (ATT) counts that either way, depending on its "Completionist" setting.

## Decision

All ATT reads go through `AttBridge.lua`, read-only.

- **Mode:** ATT's Completionist setting, asked live. If ATT can't be asked, GAH's saved copy of the setting is used,
  and failing that "looks". Completionist counts only an item's own look; "looks" mode also counts a look owned
  through another item.
- **Owned:** each time the Album opens, every piece not already marked owned in GAH's scan is re-checked. A piece is
  owned if the game says its source is collected, or if any ATT entry for the item has a source number that ATT's
  account data marks as collected (`Sources[id] == 1`) or the game reports as collected. ATT's item list is fetched
  once per check, and every call is wrapped in `pcall`.
- A filter click re-uses the last result and skips the check.

## Alternatives Considered

- **GAH's saved flag only:** cheap, but stale until GAH rescans, and wrong for looks collected under Forever's own
  numbers.
- **The game's transmog API only:** misses Forever's own source numbers.
- **Our own counting mode setting:** another setting to keep in step with ATT, and counts that disagree with ATT's.

## Consequences

- The Album's counts match ATT's, and looks learned since GAH's last scan show on the next open.
- The Codex relies on ATT internals that aren't a public API (`SearchForFieldContainer`, `ATTAccountWideData`). An ATT
  update can break them; the `pcall`s make that show as uncounted pieces rather than an error.
- Opening the Album runs several thousand lookups. Filter clicks are kept instant by skipping them.
