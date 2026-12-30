# ADR-031: A card's four numbers add up to a fixed total for its cost

## Status

Accepted

## Context

A set card has a cost (1 point per 10 levels) and four side numbers. The prototype worked out each side by itself: a share
of a total, plus -1, 0 or +1 from a hash, then rounded. The rounding swallowed the cost: cost 2 cards averaged the same
total as cost 1 cards, and two cards of one cost could differ by several points. In computer matches, hands of cost 2 won
only 29% against hands of cost 1. Rounding had already swallowed the edition's bonus once, so that was made a separate +1.

## Decision

- Each cost has a fixed total: 15, 16, 18, 19, 21, 23 for cost 1 to 6.
- The armour type's shape shares the total over the sides in whole numbers, so they always add up to it.
- A hash of the set's key turns the shape and moves up to two points from one side to another. It never adds or removes any.
- The edition is added last: +1 on the strongest 0, 1, 2 or 4 sides (Bronze, Silver, Gold, Masterwork), never on the cost.
- All of this is in `CardRules.lua`, which makes no game calls. The Cards tab and the match both use it.

## Alternatives Considered

- **Keep the prototype's formula:** a higher cost would often buy nothing, and the 15-point budget would mean little.
- **Bigger totals per cost with the same rounding:** hides the problem, but cards of one cost would still differ in worth.

## Consequences

- Cost 2 hands beat cost 1 hands 59% of the time. Against the same hand in Bronze, Silver wins 53%, Gold 74%, Masterwork 91%.
- The numbers follow from the set's key, level, armour type and edition alone. Changing the totals, the shapes or the
  order in which the hash is used changes every card, so the tests hold fixed values.
- A set whose level changes in a patch can change cost.
- The opponents' difficulty table in PRD-004 was measured with the old formula and must be measured again.
- Gold and Masterwork cards haven't been seen in the game yet: the owner has none. Tests cover them.
