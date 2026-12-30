# ADR-032: The match rules are one module without game calls

## Status

Accepted

## Context

A card match (PRD-004) is played by the player, by a computer opponent that tries moves ahead, and by tests. The page also
shows what a move would do before it is made. If each of these had its own idea of the rules, they would drift apart. The
prototype flipped chained cards one after another, so the result could depend on their order.

## Decision

- `CardMatch.lua` holds all rules and works on plain tables. It calls no game function, makes no frames and saves nothing.
- `CardOpponent.lua` picks hands and moves by playing on copies of the match with those rules.
- `CardTable.lua` is the page. It shows a match and passes moves on. Its preview is a real move on a copy.
- Random numbers are passed in, so tests can fix them.
- Flips happen in steps: the placed card's, then the chain's. All comparisons of a step use the numbers from before any
  of its flips. A plate card hit twice in one step holds once.

## Alternatives Considered

- **Rules inside the page:** less code at first, but untestable without frames, and the opponent couldn't use them.
- **Flipping one card at a time:** the result would depend on the order, which a player can't see or predict.

## Consequences

- Zone rules, sudden death (#58) and character abilities (#63) go into `CardMatch.lua` only.
- Trying a move copies the match, which costs time. An easy opponent needs at most 45 copies; a harder one (#59) must
  spread its thinking over frames.
- A match is only in memory for now, so `/reload` drops it (#61 saves it).
- Plate's rule hasn't been seen in the game yet: the owner has no plate cards. Tests cover it.
