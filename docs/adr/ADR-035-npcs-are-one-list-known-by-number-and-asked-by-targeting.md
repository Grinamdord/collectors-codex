# ADR-035: The card game's NPCs are one list, known by number and asked by targeting

## Status

Accepted

## Context

PRD-004 wants opponents to be found by exploring: some NPCs play cards, some hint at who does, everyone else says no. The
addon must know who the player's target is, on a client in any language, while 12.x can hide a target's ID. More than 50
opponents will follow (#64 to #69), and adding one should take one entry.

## Decision

- `CardNpcs.lua` holds one list. An entry has the NPC's number, name, place, side and lines, and either a playing style or a
  hint that leads to someone in the list by id. Players of cards are added to `CardOpponent.LIST` from there.
- The NPC is recognised by the number in the target's ID, never by name. A hidden ID is checked for first and reported.
- Asking is always the player's act: `/codex ask` or a button. Not in combat. Enemies always say no; neutral NPCs can be asked.
- Finds are saved by opponent id and hints by NPC number, for the account. The Opponents view shows only those.
- An opponent plays in the zone they live in. The marked tiles are kept per opponent until the match starts.

## Alternatives Considered

- **Recognise NPCs by name:** easier to write, but fails in other languages and for NPCs who share a name.
- **A line in the target's right-click menu:** fewer clicks, but `/codex ask` works in a macro already. Can be added later.
- **A random zone for each match:** more variety, but the zone would say nothing about the opponent.

## Consequences

- William Pestle (253), Marshal Dughan (240) and Innkeeper Farley (295) are confirmed in the game. ATT's data for Forever has
  NPC numbers but no names, so every new number must be checked by asking in the game.
- An opponent's zone must be one of the six in `CardMatch.ZONES`. Opponents elsewhere (#65 on) need more zones there.
- The tests fail on an incomplete entry and on a hint that leads nowhere.
- `/reload` doesn't load a new file: without `CardNpcs.lua` a saved match waits instead of being dropped.
- The message for a hidden ID has only been tested outside the game.
- The match page calls every opponent "he"; that must change before the first woman is added (#65).
