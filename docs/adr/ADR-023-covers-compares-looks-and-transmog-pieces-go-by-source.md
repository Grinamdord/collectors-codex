# ADR-023: "Covers" compares looks only, and transmog-set pieces are checked by source

## Status

Accepted. Settles the "covers its looks" rule ADR-021 left open. ADR-006 is unchanged.

## Context

Issue #42 merges the game's transmog sets into the scan sets. ADR-021 says a transmog set replaces a scan set whose
looks it covers, and that the rule must be the same on every client, because records compare sets between players.
Two facts about the game data make this harder:

- The game often has several items with the same look, so a transmog set can list a different item than the scan set
  it replaces. Grades are kept per item number (ADR-006).
- On Retail, a set's variants (Normal, Heroic and so on) can share one item number and differ only in the appearance
  source, so asking whether the item is collected doesn't say which variant's look is.

## Decision

- **Covers:** every appearance number in the scan set is also in one transmog set. Names are never compared, and a set
  with no looks is never covered. When several transmog sets cover it, the lowest set number takes over its set grade
  and realm record. The result doesn't depend on input order.
- **Item shown:** where a replaced scan set used a different item for a look, the transmog set shows that item, so the
  piece keeps its grade. With several candidates, the most collected one wins, then the lowest item number.
- **Owned state:** a transmog-set piece is checked, and tried on, by its source number. Scan pieces still go by item.
- **Variants:** each variant is its own set with the variant in its name. Variants that share an item number share
  that item's grade.

## Alternatives Considered

- **Matching sets by name as well:** names differ between the game's item sets and its transmog sets, and by language.
- **Always showing the game's own item for a look:** simpler, but finished sets would lose the grades their pieces have.
- **Grading by source instead of by item:** gives each variant its own grade, but changes the hash inputs of ADR-006
  and so every saved grade.
- **One set per variant group:** a shorter list, but the variants are different looks and are collected separately.

## Consequences

- Every client with the same game data and item scan finds the same scan sets covered.
- Which item stands for a look can depend on what the player has collected, so two players can see different items for
  the same look in one transmog set.
- Getting a shared item in one variant grades that item for all its variants, although only the collected variant's
  look counts as owned.
- Forever has no usable transmog sets yet (#39). Replacing a finished set there, moving its realm record and the
  one-time chat line are covered only by tests with faked data, and should be checked in game when it gets some.
