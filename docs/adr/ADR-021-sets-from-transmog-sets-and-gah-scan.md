# ADR-021: Sets come from Blizzard's transmog sets and GAH's item scan, and a transmog set replaces a scan set it covers

## Status

Accepted. Amends ADR-001: GAH's grouping still builds the scan sets, but the set list is no longer only GAH's.

## Context

Supporting Retail raised the question of where its sets come from. Under ADR-001 every set comes from Global Alt
Helper's item scan, grouped by a Lua copy of GAH's Sets page: game sets (the game's item sets) and named sets
(alike-named pieces). GAH has no Sets page on Retail, and Retail players know Blizzard's own appearance sets from the
Collections window's Sets tab, which the game lists directly. The owner chose to use both sources, and in both games:
Forever's transmog collecting is Retail-style, so its Sets tab is read wherever the game has sets there.

## Decision

- The set list has two sources in both games:
  - **transmog sets**, read from the game wherever it has them;
  - **scan sets** (game sets and named sets), built from GAH's item scan by the ADR-001 grouping, unchanged.
- When a transmog set already covers a scan set's looks, only the transmog set is shown. A scan set that only partly
  overlaps a transmog set stays.
- GAH stays a required dependency in both games, since the scan sets still need its item scan.

## Alternatives Considered

- **Transmog sets only on Retail:** no item scan and no GAH dependency there, but the owner wanted the named sets on
  Retail too, and two different rules for the two games.
- **Scan sets only (ADR-001 unchanged):** one rule and an exact match with GAH's Sets page, but it misses the sets
  Retail players expect, and GAH's grouping was never tuned for Retail items.
- **Both sources, showing both cards when they overlap:** simplest, but the same pieces would be shown twice and
  counted twice towards the card's score and realm records.
- **Both sources, the scan set winning an overlap:** keeps the GAH grouping wherever they overlap, but shows players a
  different name and shape than the game's own Sets tab.

## Consequences

- Forever's set list stops matching GAH's Sets page exactly wherever a transmog set replaces a scan set. The `--real`
  check has to compare only the scan sets with `web/sets.js`, before the transmog sets are merged in.
- A finished scan set that a transmog set replaces disappears from the Album. Its pieces keep their grades, but its
  set grade, edition and any realm record now belong to the transmog set, so the card's score and records can change
  once, in the version that adds transmog sets.
- What counts as "covers its looks" must be one fixed rule on every client, because records and seasons compare sets
  between players.
- On Retail the GAH scan reads every item AllTheThings knows, far more than Forever's ~11,000, so the first scan and the
  set building are slower there.
