# ADR-007: A piece's source comes from loot lines and paired signals

## Status

Accepted

## Context

Issue #5 grades a set piece when it is obtained, and the source (drop, quest reward, crafted, vendor buy) is one of
the four inputs to its grade (ADR-006). Vendor buys are capped lower, so the source must be right, and once a grade is
saved it can't be fixed. On the 12.x engine the combat log is forbidden. Issue #2 checked which signals WoW: Forever
actually gives. The player's own loot chat lines do arrive. So does `QUEST_LOOT_RECEIVED`, sometimes just after its
chat line. A hook on `BuyMerchantItem` fires 0.2 to 0.8 seconds before the "You receive item:" line.

## Decision

The source comes from the chat line's own kind where that is enough:

- "You receive loot:" is a drop.
- "You create:" is crafted.

A "You receive item:" line is ambiguous. It waits one second, then pairs with a quest or vendor signal for the same
item within two seconds of it. Each signal pairs with one line only, and a quest signal is tried first. A line with
no signal is skipped and gets no grade. That covers NPC hand-overs and similar cases (owner, 2026-12-17).

The patterns are built from the client's own `LOOT_ITEM_*_SELF` format strings, trying the "x3" forms first. Grading
and the chat line wait until combat ends. The time hashed into the grade is still the moment the piece was obtained.

## Alternatives Considered

- **The combat log.** It is forbidden on the 12.x engine, and it doesn't name quest or vendor sources anyway.
- **Bag-change events (`BAG_UPDATE`).** They show that something arrived but not how, so every piece would still
  need the chat line.
- **Grading unsignalled "You receive item:" lines as drops.** Hand-overs would get uncapped drop grades.
  Skipping them loses a grade but never records a wrong one.
- **English text patterns.** They would only work on English clients; the client's own format strings work in any
  language.

## Consequences

- An "x3" line rolls once for the item, not once per copy.
- Some items get no grade at all: hand-overs and anything else the Codex can't name a source for.
- Only pieces in the Album's catalogue are graded, so pieces in sets below the minimum size wait for #16.
- `/codex tracktest` (session-only) prints the detected source for any item. This lets the rules be checked in game
  after client updates.
