# ADR-011: Luck expects one item from the mob's loot list per kill

## Status

Accepted

## Context

Issue #9 asks for a luck score on set pieces that drop from a rare or a boss (PRD story 22), such as "dropped in 3
kills, expected 20: lucky". The number of kills is available: GAH counts looted kills per NPC (`kills.npc[id].k`),
read only through `GahBridge.MobKills`. The expected number is harder. ATT has no drop rates for WoW: Forever. Its
"drop chances" option only divides a boss's loot list by its size. The combat log is forbidden, so the addon can't
count kills itself.

## Decision

- **Expected kills = loot-list size.** The expected number is how many look-db items share the rare's or boss's ATT
  source path (at least 1). It assumes one listed item drops per kill. This was the owner's choice.
- **Only a named mob counts.** A drop gets luck only when one of the piece's paths ends with the name of the mob it
  was looted from (case ignored). A rare path is "… > Rare > Name". A boss path is "Dungeons & Raids > Instance >
  Name". Wings, "Zone Drop", "Common Boss Drop" and nameless "Rare" paths never match.
- **Kills are read at the loot line.** `LOOT_READY` keeps the first creature source of each item for 60 s
  (`GetLootSourceInfo`). The "You receive loot" line reads GAH's count for that NPC. The kills taken are the count
  now minus the count at this piece's last drop from the same mob. A first drop counts every kill GAH has counted.
- **Verdict:** "first kill!" at 1 kill, "lucky" at half the expected kills or fewer, "unlucky" at double or more,
  otherwise "about as expected". It's saved in `db.luck[itemID]`.
- **Where it shows:** the drop's chat line, the set page's grade cell and the Wardrobe's slot text (the short word),
  and every item tooltip through a `TooltipDataProcessor` item post-call. The set page skips its own Codex line when
  that hook is in place, so the line doesn't show twice.

## Alternatives Considered

- **Real drop rates from another source (Wowhead and the like).** Nothing the addon can read in game has them, and
  WoW: Forever's tables may differ.
- **A fixed expected number for all rares and bosses.** It's simple, but it calls a 17-item boss list "unlucky" for
  a normal result.
- **`OnTooltipSetItem` hooks.** GAH found that they taint bag buttons.

## Consequences

- Only drops after this change get luck. Pieces already owned show none.
- A first drop's kill count includes every kill since GAH started counting (2026-12-05), not just this session's.
- The score depends on GAH: with no kills saved for the NPC, there's no luck.
- If ATT's paths change their shape, `Luck.MobOf` needs the same change. The real-data pass prints how many set pieces
  have a named rare or boss.
