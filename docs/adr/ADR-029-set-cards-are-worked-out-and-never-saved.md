# ADR-029: Set cards are worked out from finished sets of five or more items, and never saved

## Status

Accepted

## Context

The card game (PRD-004) is played with cards of the people who wear the player's finished sets. The owner doesn't want
more to collect: a card must come from a finished set and nothing else. An earlier prototype gave cards for sets the
player hadn't finished, which broke that rule. The owner also found a card for a set of only a few items a mistake.

## Decision

- A set gives a card when it is finished by the Album's own count and has at least five items (`People.MIN_ITEMS`).
- The list of cards is worked out on every showing. Nothing about set cards is written to the saved data.
- The person on a card is looked up by the set's key alone, so a set shows the same person to everyone.
- The Cards tab registers itself on Forever only.

## Alternatives Considered

- **Save each card when its set is finished:** a card would survive ATT's counting mode or the set list changing, but it
  could also outlive the set, and saved data could hold cards nobody earned.
- **A card for every finished set:** two more cards for the owner today, but 115 of the 653 sets have fewer than five
  items, and a card would mean less.
- **Look the person up by name:** two sets can share a name (Zephrali cloth and leather).

## Consequences

- A set that is no longer finished (ATT's counting mode changed, or a patch added a piece) loses its card until it is
  finished again. Saved hands (#60) must cope with a card that is gone.
- If the game starts listing one of these sets as a transmog set, its key changes (ADR-021) and its person must be moved
  to the new key. `node tests/run-all.js --real` notices a key that no longer exists in the scan.
