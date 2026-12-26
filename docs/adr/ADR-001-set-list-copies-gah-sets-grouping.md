# ADR-001: The set list is a Lua copy of GAH's Sets page grouping

## Status

Accepted. Amended by ADR-021 (transmog sets are added beside these scan sets, and replace a scan set they cover).

## Context

The Codex needs a list of sets: groups of named pieces of at least N pieces (N a setting, default 4), plus the game's
own item sets. Global Alt Helper (GAH) already groups items into sets on its web dashboard (`web/sets.js`), and the
PRD asks that the two addons agree. The Codex runs in game (Lua 5.1), so it can't call GAH's JavaScript.

## Decision

`SetCatalogue.lua` is a line-by-line Lua copy of `sets.js`'s rules. Game sets are grouped by set number, with a split
when a set has several looks for one slot. Named sets are grouped by name stem, then armour type, then runs of close
item levels, and need body pieces in 3 or more slots. Pieces that share a look count once in "looks" mode. The Codex
reads GAH's saved item scan (through `GahBridge.lua`) instead of scanning items itself. The only Codex-only rule is
the minimum size, which drops named sets below N pieces and never drops game sets.

`node tests/run-all.js --real` builds the sets from the real saved file with both the Lua copy and `sets.js`, in
both counting modes, and fails if they differ by a single set. At the time of writing they agree on 558 sets.

## Alternatives Considered

- **Grouping rules of the Codex's own:** free to differ, but then the two addons would disagree on what a set is,
  and players would see different counts in each.
- **GAH saving its set list for the Codex to read:** one source of truth, but it means changing GAH for the Codex,
  and the list would go stale between GAH's dashboard exports.
- **Scanning items in the Codex:** duplicates GAH's scan of ~10,000 items and its cost at logout.

## Consequences

- Any change to the grouping must be made in both files. The `--real` check catches drift, but only on the owner's
  computer, where the saved file and a GAH checkout exist.
- The Codex depends on GAH's item scan (`/gah scanitems`). Without it the Album shows a hint instead of sets.
