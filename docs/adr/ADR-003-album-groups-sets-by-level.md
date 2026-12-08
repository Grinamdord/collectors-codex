# ADR-003: The Album groups sets by level, one group per set

## Status

Accepted

## Context

The PRD asked for the Album to be filtered by zone. On real data most set pieces are world drops, crafted, sold by
vendors or PvP rewards, and few name a zone. The owner noted that set pieces "usually drop from multiple zones but
are grouped together by level". The Album then became a journal with a sidebar of groups and a finished/total count
for each. Placing a set in every level range it touched listed 233 of 558 sets twice (incident-004).

## Decision

- The Album's groups are level ranges of ten (1–10 up to 51–60), plus "Within reach" and "All sets".
- Each set has one level: the median of its pieces' levels (the lower middle for an even count). It appears in the
  one range holding that level; level 60 and above joins 51–60. Sort by level uses the same level.
- "Within reach" is the starting view. It shows sets whose lowest piece is at most the highest character's level
  plus 5, since one wearable piece is enough to start a set.
- Each range shows its "Levelling zones", from a built-in table of classic zone levels. These are places to level,
  not where the set drops.

## Alternatives Considered

- **Filter by zone (the PRD's wording):** meaningless for world drops, which come from any monster of about the right
  level.
- **A set in every range it overlaps:** the first version. Sets appeared twice and the counts didn't add up.
- **Lowest or highest piece level:** one odd piece could move a whole set to another range. The median reflects where
  most of the set is wearable.

## Consequences

- The sidebar's counts add up to the whole Album. The `--real` test checks this.
- A set whose pieces span two ranges is listed only in the range of its median level, so a player at the low end may
  find it one group higher.
- Forever-only zones aren't in the zone table until their levels are known. Real per-piece locations belong to the
  Here page (#7).
