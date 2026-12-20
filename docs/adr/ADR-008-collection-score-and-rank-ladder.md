# ADR-008: Collection score from finished sets, editions and pieces, on a 12-title ladder

## Status

Accepted

## Context

The Collector's Card (issue #6, PRD-001 stories 2 and 3) shows a collection score and a rank title that grows with
the collection. Later issues show other players' cards (#11) and compare players across the realm (#12, #15), so the
score is what collectors will compare. Changing how it's counted after release would move everyone's rank at once.

## Decision

- **Score** = 10 points per finished set, plus a bonus for each finished set's edition (Bronze 0, Silver 5, Gold 15,
  Masterwork 30), plus 1 point per graded piece. Realm records will add to the score once they exist (#12).
- **Ranks** are a 12-title "Curator ladder" with fixed thresholds: Rummager 0, Gatherer 25, Hoarder 100, Collector 250,
  Curator 400, Archivist 700, Connoisseur 1100, Antiquarian 1600, Master Curator 2300, Grand Archivist 3200, Keeper of
  the Codex 4400, Living Legend 6000. The card shows the points needed for the next title.
- **Best sets** are the 6 finished sets with the highest grades. Ties are broken by Masterwork pieces, then by name.
- All the numbers live in one table (`Card.TABLE` in `Card.lua`), so tuning changes one place. The unit tests pin the
  owner's example (451 points).

The owner chose all three from the options offered (2026-12-18).

## Alternatives Considered

- **Finished sets only:** simple, but ignores grade quality, so a card full of Masterwork sets ranks the same as one
  full of Bronze.
- **Average grade:** rewards quality but punishes collecting more (one weak set lowers the score), which works against
  the PRD's goal of rewarding a growing collection.
- **Other title sets** (a fantasy ladder, plain numbered levels): the Curator ladder fits the museum theme of the
  Album and editions.

## Consequences

- The score only goes up as the collection grows. The per-piece point rewards progress on unfinished sets too.
- Edition bonuses make grade quality matter without letting it outweigh finishing sets.
- Thresholds are tuned to one real account (rank 5, Curator, at about 17 finished sets). They may need re-tuning
  before other players compare cards. After that, a change moves every player's rank, so it should come with a
  version note.
- Records from #12 must be added to this same formula, not a separate score.
