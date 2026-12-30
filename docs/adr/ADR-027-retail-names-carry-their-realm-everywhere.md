# ADR-027: On Retail every community name is "Name-Realm", made in one place

## Status

Accepted. Replaces ADR-022's community switch (`ns.Game.Community()`) with one for the daily picks only, which ADR-028 then removed.

## Context

PRD-003's release 2 turns the community on for Retail. A connected-realm group shares one community (ADR-026), so two
players there can have the same name. Retail also gives one player in different forms: a bare name for the player's own
character, "Name-Realm" for the sender of an addon message, and a name with a separate realm in right-click menus.
Forever has no realms in names; its names are two-part ("First Last").

ADR-022 kept every community file off on Retail with one switch. Turning everything on together wasn't possible: the
Daily Commission and hot zone pick from a list of classic zones until #49 gives Retail its own.

## Decision

- **`Comms.Qualify(name, realm)`** is the one place a Retail name becomes "Name-Realm", with the realm in the game's
  short form. The own name, channel members, message senders, lookups and menus all go through it. On Forever it
  returns the name as it is.
- **A bare name means the player's own realm**, as it does in the game.
- **A secret realm, or a realm not known yet, gives no name at all.** Assuming the own realm could name another player.
- **A name with a realm never finds a namesake.** Only a name typed bare may fall back to the one Codex user in the
  group who has it, after the own realm has been tried.
- **`ns.Game.Daily()`** replaces `ns.Game.Community()`. It covers the Commission, the hot zone and the streak only.
- **The realm clock is `ns.RealmNow()` in Core.lua**, so seasons change month by realm time where Calendar.lua is off.

## Alternatives Considered

- **Bare names for the own realm, a realm only for others.** Shorter, and how the game shows them. But a name sent to a
  player on another realm would then mean someone on theirs.
- **The player's GUID as the key.** Unique, but a whisper needs a name, and every message and saved record would change.
- **Adding the realm only when showing a name.** Keys and message senders would still not match the player's own name.

## Consequences

- New community code must take names from Comms, or pass them through `Comms.Qualify`.
- Names on Retail are longer, so lines in narrow places (the Hall of Fame's columns) wrap sooner.
- #49 turns the daily picks on for Retail by changing or removing `ns.Game.Daily()`.
- Still to check in game: a second Retail player, ideally on a connected realm, exchanging cards, records and notices.
