# ADR-006: Grades are a fixed hash of four inputs

## Status

Accepted

## Context

Issue #4 gives every collected set piece a condition grade (0 to 100), a band name and a rare Masterwork flag. PRD-001
asks that the same inputs always give the same grade, so another Codex user can recompute a grade someone shares
instead of trusting it. WoW's Lua 5.1 has no bit operators and no random number generator that can be seeded and
shared. Once grades are saved and shared, changing how they are computed would change everyone's grades, so the
method has to be settled now.

## Decision

A roll hashes the text `"account|itemID|source|time"`, with the item number and time as whole numbers. The hash is
32-bit FNV-1a followed by MurmurHash3's fmix32 finaliser, written with plain arithmetic: XOR one nibble at a time from
a table, and multiplication in 16-bit halves so every step stays exact in a Lua number. The grade is the hash mod 101.
The Masterwork flag comes from a second hash of `"mw|"` plus the same text, below the chance in the tunable table.
Vendor buys scale the grade into 0 to the vendor cap (60) and never get Masterwork.

The account is a random 12-hex-digit ID made once and saved in `CollectorsCodexDB.grades`. Pieces collected before
the Codex was installed get a one-time free roll (source `free`), with the install time (`CollectorsCodexDB.created`)
as the time. Each item keeps its best roll, so a piece in two sets has one grade.

## Alternatives Considered

- **`math.random` seeded per roll.** The game's generator isn't specified, so another client or a web page can't
  reproduce it.
- **FNV-1a alone.** Neighbouring item numbers give related hashes, so a set's pieces would get similar grades;
  fmix32 spreads every input bit over the whole result.
- **The character or account name as the account input.** It would show who rolled a grade; a random ID doesn't.
- **Vendor grades clamped at 60.** Most vendor rolls would pile up at exactly 60; scaling keeps them spread out.

## Consequences

- Any language can recompute a grade from the four inputs; the tests pin published FNV-1a values and a known roll,
  so a change to the method fails them.
- The bands, Masterwork chance, vendor cap and edition thresholds can be retuned in `Grades.TABLE` without changing
  any saved roll. Changing the hash or the input layout would change every grade.
- The fengari test runtime has 32-bit integers that wrap above 2^31, so the arithmetic uses float constants to match
  WoW's float-only numbers.
- The free roll covers only pieces in the catalogue at the time it runs (sets of at least the minimum size).
