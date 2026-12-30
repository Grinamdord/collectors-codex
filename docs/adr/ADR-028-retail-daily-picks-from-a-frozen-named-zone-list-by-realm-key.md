# ADR-028: Retail's daily picks come from a frozen list of 92 zones, hashed with the realm key

## Status

Accepted. Extends ADR-015 to Retail, and removes the daily-picks switch ADR-027 left (`ns.Game.Daily()`).

## Context

ADR-015 picks the Daily Commission and hot zone from a frozen list of classic zones, hashed from the date alone.
Retail needs outdoor zones from every expansion, each with an expansion and a level range (PRD-003, stories 33 and 34),
and its community is kept per connected-realm group (ADR-026). The Commission is matched by comparing zone names, so a
zone whose name is shared, uncertain or out of reach gives a Commission that can't be done fairly.

## Decision

- **The list** is `RETAIL_ZONES` in Calendar.lua: 92 zones as { name, expansion, lowest level, highest level }, oldest
  expansion first. The values come from the Retail client's own data tables (12.1.7).
- **Left out:**
  - starting zones, cities, PvP zones and tiny areas;
  - zones that may need a questline first (the owner's choice), such as Nazjatar and Zereth Mortis, since a locked
    Commission would break the streak;
  - Nagrand, Shadowmoon Valley and Isle of Quel'Danas, since two zones share each name;
  - Stranglethorn and Vashj'ir, which are split into sub-zones, so the name the game gives there isn't certain.
- **The hashed text** gets the realm key in front of the date on Retail: `C:<key>:<date>` and
  `H:<key>:<date>:<window>`. A connected group shares its picks, and other realms get their own (the owner's choice).
  Forever has no key, so its text, list and picks are unchanged.
- **Shown:** the pages name each zone's expansion on Retail; `/codex today` also shows its levels.

## Alternatives Considered

- **Date only, the same picks on every realm:** simpler, but the issue asks for picks by realm key.
- **Include the questline zones (107 zones):** more variety, but some players couldn't do that day's Commission.
- **Match by map number instead of name:** would allow the shared names and other game languages, but Forever and the
  Here page match by name, and a piece's zone is kept as a name when it's looted.
- **Pick by the player's level:** players on one realm would no longer share a goal.

## Consequences

- Any change to the list moves every Retail player's picks, so players on different Codex versions see different zones
  until they update. The tests pin picks for two realm keys.
- A new expansion's zones are added by hand in a new Codex version, after checking for shared names.
- Commissions complete only on English clients, as on Forever.
- Low-level characters can be sent to zones above their level; the levels in `/codex today` show this.
- If a group's realm key changes (ADR-026), its picks change too.
- Still to be seen in game: a Commission completed on Retail, and two players on one realm with the same picks (#50).
