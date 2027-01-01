# ADR-038: A famous opponent waits for a win in the group, and cities borrow a board

## Status

Accepted

## Context

Each level group has famous and lesser-known opponents, and a famous one plays only after the player has beaten a lesser-known
one (PRD-004). Some of the group are enemies who are defeated in the world, not at cards. Famous opponents often live in
cities, which have no board and no level range. About 44 more opponents follow (#67 to #69).

## Decision

- Everyone with a card has a `group`, 1 for levels 1-10 and so on. A `famous` one refuses until the player has beaten someone
  else of the group who isn't famous. A card won from an enemy counts, and so does any earlier win at cards.
- A famous opponent who refuses is still found and listed, with a grey button and the reason. The reason names nobody.
- An opponent who lives where there is no board names one in `board`; the match is played there.
- New boards are added only at the end of `CardMatch.ZONES`, because a saved match names its board by number.
- An ability is a word in the entry. What it does is worked out on the board each time, never stored, except "held once".

## Alternatives Considered

- **Hide a famous opponent until they will play:** the player would meet them, ask, and have nothing to show for it.
- **Count only wins at cards:** simpler to explain, but drops take the places of lesser-known opponents in the group.
- **Boards for cities:** more variety, but each needs a rule and a line on the rules page, which is nearly full.

## Consequences

- Either faction's opponents count, as cards and wins belong to the whole account.
- Famous opponents think ahead. In simulated matches a new player beats Topper McNabb 17% and Gamon 5% of the time, against
  40% to 69% for the lesser-known four.
- Hex does what the prototype's ability for Umi Rumplesnicker did, so that opponent needs another one.
- Zalazane's and Master Gadrin's NPC numbers, the places, and a refusal haven't been checked in the game yet.
