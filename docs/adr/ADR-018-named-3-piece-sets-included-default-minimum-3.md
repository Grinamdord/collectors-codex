# ADR-018: Named 3-piece sets are included: the default minimum set size is 3, and saved data is moved once

## Status

Accepted. Changes ADR-001's default minimum (4) to 3; the rest of ADR-001 stands.

## Context

ADR-001 made the set list named sets of at least N pieces plus the game's own sets, with N a setting (default 4,
`/codex setsize N`). PRD-001 left the named 3-piece sets for a later review (#16, story 24). The PRD counted 65 of
them; on the owner's data of 2026-12-23 there were 68. In groups:

- PvP rank pieces (29): Marshal's / General's hands, legs and feet; Field Marshal's / Warlord's head, shoulders and
  chest.
- Look-alike families (11): Silvered Chain and Filigreed.
- Level-53 hands, waist and feet trios (8).
- 20 others, such as Foreman, Green Leather, Warbear and Wizardweave.

`InitDB` writes the default into saved data on first run, so every existing account already holds a saved 4.

## Decision

- **All of them (the owner's choice):** every named 3-piece set is included. `SetCatalogue.DEFAULT_MIN` and Core's
  default become 3. That makes 641 sets on the owner's data.
- **The size stays a setting:** `/codex setsize N` (2 to 10) still changes it. Game sets are kept whatever the size.
- **One-time move:** on load, if `db.sets.threeReviewed` isn't set, a saved 4 becomes 3 and the mark is set.
  - Any other saved size was the player's own choice and is left alone.
  - A later choice of 4 isn't moved back.
- **Agreement with GAH:** `tests/real-sets.js` compares the Codex with GAH's Sets page at 3 and at 4, in both
  counting modes. Both match set by set.

## Alternatives Considered

- **Some (a chosen list by group):** would need a Codex-only include list. GAH's Sets page has no such list, so the
  two addons would stop agreeing.
- **None:** keeps 4 and leaves 68 real looks out of the Album, Here and set progress.
- **Change the default only, without moving saved data:** existing players, the owner included, would never get
  the decision.

## Consequences

- The Album, Here, the set page and set progress now include the 3-piece sets. A size change makes the new-piece
  notice skip one comparison, so the added sets don't each pop a notice.
- Card numbers and records that count finished sets can rise, since a 3-piece set is quicker to finish.
- `db.sets.threeReviewed` stays in saved data. Removing it would move a player's chosen 4 to 3 again.
- Checked in game by the owner on 2026-12-24: size 3 after `/reload`, the new sets in the Album, no notice flood, and
  a chosen 4 kept across `/reload`.
