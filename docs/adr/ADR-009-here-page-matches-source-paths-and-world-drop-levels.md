# ADR-009: The Here page matches a zone by source-path names, then by world-drop level

## Status

Accepted. Amended 2026-12-29 (#44): on Retail, world drops follow the character's level (see the last section).

## Context

Issue #7 adds a Here page that lists the sets worth chasing in the zone the player is standing in. The only source
data the Codex has is GAH's saved copy of ATT's source paths for each piece ("Dungeons & Raids > Scholomance > Ras
Frostwhisper", "World Drop > Mail"). A survey of the owner's real data (573 sets, 4219 pieces) showed that most set
pieces are world drops or crafted, and only a small share of source paths name a zone or dungeon. If the page only
matched zone names, most levelling zones would show nothing.

## Decision

The page lists two groups, using only unfinished sets with a look:

1. **From here:** sets with a piece whose source path has a whole " > " part equal to the current zone or subzone,
   ignoring capitals. It matches whole parts, not substrings, so "Westfall" doesn't match "Westfall Brigade".
2. **World drops:** sets with a "World Drop" piece whose own level (`Album.SetLevel`, the level that places the set
   in the Album's level groups) falls inside the zone's level range from `Zones.Range`. At most 25 are shown, the
   closest to done first. Cities, dungeons and Forever-only zones have no range, so they show only the first group.

Alts are suggested by armour type only. Looks are account-wide, so any alt of the right armour type collects for
everyone, and a set with no armour type suggests no one. Missing pieces show the saved ATT source path, as the set
page does.

## Alternatives Considered

- **Zone-name matching only.** Exact, but it leaves most levelling zones empty.
- **Asking ATT live for the zone's contents.** It would be richer, but it means reading ATT's internal tables by map
  ID beyond the read-only collected checks `AttBridge.lua` does now, and it ties the page to ATT's structure.
- **Suggesting alts by level as well as armour type.** Level doesn't matter for collecting a look, so it would hide
  alts that could collect.

## Consequences

- Zone names are compared with the client's English zone text, so another client language would match only by the
  world-drop level group.
- A crafted or vendor piece shows only when its path names the place, so a vendor set is listed only in its own zone.
- The hot zone in issue #13 can reuse `Here.Lookup` for any zone name.
- The set page's back button now returns to the page the set was opened from ("< Here", "< Card"). It goes to the
  Album when the set was opened with the window closed. This extends ADR-005.

## Amendment: Retail (#44, 2026-12-29)

Retail zones scale to the character, so the fixed ranges in `Zones.Range` don't fit there. PRD-003 asked for world
drops by the character's level. As far as we know, though, each zone scales only within its own range: a level 90 in an
old zone still meets low-level monsters. The owner therefore chose, on Retail:

- The character's level is first held to the zone's own scaling range (`C_Map.GetMapLevels`). A cave or building map
  with no levels uses the zone it lies in, but never the continent.
- World-drop sets within 5 levels either side of that level are listed, up to the game's max level.
- When the game gives no zone range, the character's own level is used. When the level isn't known, only sets with a
  piece from here are listed.

**Rejected:** always using the character's level. It is simpler and needs no map call, but at max level it would list
max-level sets in every old zone, which is where players go for old looks.

**Consequences:** Forever is unchanged. On Retail, cities and dungeons list world drops too, since the range no longer
comes from the zone list. The matching of source paths, the sorting and the limit of 25 are the same in both games.
What `C_Map.GetMapLevels` returns on a 12.x client had not been confirmed in game when this was written.
