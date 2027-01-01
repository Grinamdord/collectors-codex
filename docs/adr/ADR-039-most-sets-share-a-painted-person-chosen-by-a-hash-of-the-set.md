# ADR-039: Most sets share a painted person, chosen by a hash of the set

## Status

Accepted

## Context

A finished set of five or more items gives a card with a painted person. There are over 500 such sets, every painting costs
money and download size, and 25 sets have a person of their own. All players must see the same person on the same set.

## Decision

- `People.SHARED` holds 30 people, each for one armour type and one level group of ten levels.
- A set without a person of its own takes one from the nearest group of its armour type. A hash of its key chooses which.
- A shared card's title is the set's name, and the person's role stands on the plate below. A set's own person gives the title.
- Opponents may use every set of their armour type.
- The choice isn't saved in the player's data; it is kept on the set in memory, as hashing for each match was slow.

## Alternatives Considered

- **A painting for every set:** about 28 dollars and 35 MB, and hundreds of pictures to check.
- **The role as the title, as on the first 25:** a player would own many cards with the same name.
- **A random person, saved for each player:** two players would see different people on the same set.

## Consequences

- Adding a person to a group changes who some sets of that group show.
- A set without an armour type still shows its main item's icon. The owner's game data has none of five or more items.
- In the owner's data each shared person stands for 11 to 24 sets.
- The pictures haven't been seen in the game yet.
