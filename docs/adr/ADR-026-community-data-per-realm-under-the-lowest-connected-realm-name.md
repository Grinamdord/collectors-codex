# ADR-026: On Retail the community's data is kept per realm, under the group's lowest realm name

## Status

Accepted.

## Context

PRD-003's release 2 brings the community to Retail, where one account can play on many realms, and Blizzard joins
some realms into connected-realm groups whose players meet each other. Records, seasons and hunts only make sense
among players who can meet, so one realm's data must not mix into another's, while a connected group counts as one
realm (stories 30-32). Forever has one saved table for everything, and existing players' data must stay as it is.

## Decision

- **The realm key** (`ns.Game.RealmKey()`) is the lowest name, in sort order, among the game's connected-realm list and
  the player's own realm. Each client in a group gets the same list, so each works out the same key without a message.
  Forever has no key.
- **Only after login:** the own realm comes from `GetNormalizedRealmName`, which, like the list, answers from login on.
  `GetRealmName` answers earlier, when the group isn't known, and could give the wrong key, so it isn't used.
- **`ns.RealmDB()`** is the one way to the community's saved data: `CollectorsCodexDB` itself on Forever,
  `CollectorsCodexDB.realms[key]` on Retail. With no key yet, it's a table that isn't saved.
- **Kept per realm:** realm records, own season points, standings, the Hall of Fame, hunts, the streak, and the saved
  cards of other collectors (PRD-003's "roster"; nothing else about them is saved).
- **Kept per account:** grades, luck, the community on/off choice and the hidden-card choice.

## Alternatives Considered

- **The player's own realm name as the key.** Simpler, but it splits a connected group that plays together.
- **A realm key on Forever too.** One shape for both games, but it means moving existing players' data for no gain;
  PRD-003 rules it out.
- **A realm field on every record, notice and standing.** Every reader would have to filter, and one that forgot would
  mix realms.

## Consequences

- New community data must go through `ns.RealmDB()`, never `ns.InitDB()`. tests/lua/test-realmdata.lua checks every
  kind saved today, and needs a new kind added to its list.
- If Blizzard changes a group's realms, its lowest name can change. That group then starts with fresh data; the old
  data stays in the file under the old key. There is no migration.
- The key is a plain realm name with no region.
- The community itself is still off on Retail until #48, so nothing is saved per realm yet. `/codex gameinfo` shows the
  key and the group. The real client's list hasn't been checked in game yet; that must be done before #48 relies on it.
