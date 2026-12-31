# ADR-037: A defeat is noticed by the kill message, or by looting the body

## Status

Accepted

## Context

Some enemies give their character card the first time they are defeated (PRD-004), Hogger first. The combat log, the usual
way to see a kill, is forbidden to addons in 12.x. The game can also hide which creature a message is about. The card
preview's loot test was run in WoW: Forever on 2026-12-31, on one creature killed alone. `PARTY_KILL`, `UNIT_DIED`,
`LOOT_READY` and `LOOT_OPENED` all arrived, and all four said which creature it was.

## Decision

- `CardDrop.lua` listens to `PARTY_KILL` and to `LOOT_READY`. Whichever comes first gives the card. The second does
  nothing, because the card is saved under the enemy's id at once.
- The creature is known by the number in its ID, looked up in the one list of NPCs (ADR-035), where an entry with `enemy`
  gives its card this way. Killing someone who plays cards gives nothing.
- A hidden ID is skipped before anything reads or compares it.
- A loot window on a living target is skipped: that is Pick Pocket.
- The window waits until the fight is over. The card doesn't.

## Alternatives Considered

- **Only the kill message:** it is about kills by the player's own group, so a kill finished by somebody outside it would
  be missed, although the player may loot the body.
- **Only looting:** a body without loot for the player opens no window with items, and the player may not loot at all.
- **`UNIT_DIED`:** it doesn't say who made the kill, so an enemy killed nearby by strangers could give the card.

## Consequences

- Not tried in a group yet. `PARTY_KILL` should cover a kill by any member, and looting covers the rest. A player who
  neither gets the message (perhaps from too far away) nor any loot from the body gets no card and must defeat the enemy
  again.
- If a later patch hides the creature in one of the two messages, the other still works. If it hides both, no card comes.
- Defeats from before this version don't count, as nothing recorded them.
- With the card messages off the card is given without a window.
