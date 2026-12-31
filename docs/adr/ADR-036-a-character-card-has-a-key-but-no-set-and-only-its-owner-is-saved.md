# ADR-036: A character card has a key but no set, and only whose card was won is saved

## Status

Accepted

## Context

Beating an opponent must give something, but never a set card: those come only from finished sets (ADR-029). PRD-004 gives
the opponent's own card instead, with a special ability and at most one in a hand. Until now every card had a set, and the
pages, hands and saved matches knew a card by its set's key. More than 50 opponents will follow, each with a card.

## Decision

- Every card has a `key`: its set's key, or `npc:<opponent id>` for a character card. Code that tells cards apart uses the
  key. A character card has `char` (the opponent's id) and no `set`.
- The card is written in the opponent's entry in `CardNpcs.lua`: cost, four numbers, ability, line and painting.
- A win saves only the opponent's id (`setCards.won`). The card is made from the entry each time.
- Abilities are listed in `CardRules.ABILITIES` and played in `CardMatch.lua`. Each is added with the first opponent who has it.
- An opponent always holds their own card, paid for from their budget.
- Marked tiles don't touch a character card; zone rules do. It has a frame, body, badge and coin that no set card has.

## Alternatives Considered

- **A made-up set for each character card:** the old code would have kept working, but the card would show up wherever sets
  are listed or counted, and "a win never gives a set card" would be hard to check.
- **Save the whole card:** a later change to its numbers would leave old copies in players' data.
- **Build all of the prototype's abilities now:** nobody could win or play them yet.

## Consequences

- Code that reads `card.set` must first allow for a card without one.
- An opponent's id is saved in players' data, so it must never change.
- Changing a card's numbers changes it for everyone who has it, also in a match that is going on.
- Both sides can hold the same character card, and after sudden death one side can hold both. The one-card limit is for
  choosing a hand, not for cards captured in play.
- With William Pestle's card on his side he is about as hard as before: a new player wins 61% (57% before), one who counts
  flips 63% (55%), one who thinks ahead 98% (100%), in simulated matches.
- Matches won before #63 gave no card; the next win against that opponent does.
- The one-card limit can't be tried in the game until a second character card can be won (#64, #65); tests cover it.
