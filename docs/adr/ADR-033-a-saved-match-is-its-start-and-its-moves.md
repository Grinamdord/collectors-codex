# ADR-033: A saved match is its start and its moves

## Status

Accepted

## Context

A card match must survive a reload (PRD-004). Saved data can be damaged or come from an older version, and a damaged match
must be dropped without an error. ADR-029 says that cards are never saved.

## Decision

- The save holds how the match began (opponent id, zone, marked tiles, first side, both hands) and every move as hand
  place and tile. It holds no board, no score and no log.
- Loading plays the moves again through `CardMatch.Place`. Anything that isn't allowed means the save is damaged: it is
  dropped with one chat line and doesn't count as a loss.
- A card is saved as its set's key with the edition and grade it had when the match began. The card itself is made again.
- While the sets are still being built, the save waits.
- A finished match isn't saved. Only the win or loss is kept, by opponent id, and a draw counts as neither.

## Alternatives Considered

- **Save the board as it stands:** quicker to load, but every field needs its own check, and a damaged board that looks
  possible would be accepted.
- **Use each set's edition of today:** simpler, but regrading a set in the middle of a match would change cards already
  on the board.

## Consequences

- The log and sudden death come back without being saved.
- `CardMatch.Place` must stay free of chance: the same moves must always give the same match.
- An update that changes the rules or the zone order can make a match in progress play out differently, or be dropped.
- An opponent's id must never change, or its results are lost. New opponents (#62) must be added to `Opponent.LIST`.
- Character cards (#63) have no set key, so a saved hand needs another way to name them.
