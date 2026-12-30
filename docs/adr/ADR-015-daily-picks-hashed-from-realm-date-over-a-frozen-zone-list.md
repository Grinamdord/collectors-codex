# ADR-015: The Daily Commission and hot zone are hashed from the realm date over a frozen zone list

## Status

Accepted. Retail has its own zone list and adds the realm key to the hash (ADR-028).

## Context

Issue #13 adds a Daily Commission, a two-hour hot zone and a daily streak (PRD stories 7, 36, 44, 45). PRD-001 says
both goals are "derived from the server date and time by a hash, so everyone gets the same without messages". Each
player's set list is built from their own GAH data, so a set can't be picked the same way for everyone. The PRD
doesn't say what completes the Commission, which clock sets the day, or what the hot zone's "bonus" is. The game's
Lua 5.1 has no bit operators and only doubles. The tests' Lua (fengari) keeps whole numbers as 32-bit integers.

## Decision

- **What is picked:** zones, from `Calendar.ZONES`, a frozen list of the 33 classic levelling zones without the six
  race starting zones, each of which serves one faction. The list is apart from Zones.lua, so an edit there can't
  change the picks.
- **Clock (the owner's choice):** realm time, from `C_DateAndTime.GetCurrentCalendarTime()`. The day changes at
  realm midnight, and hot zone windows start on even realm hours. Without that call, the computer's clock is used.
- **Hash:** start at 7.0, then for each byte `h = (h * 31 + byte) % 2147483647`, then `h * 48271 % 2147483647`.
  Every value stays below 2^53, in float maths, so the game and the tests agree. The Commission comes from
  `"C:<yyyy-mm-dd>"`, and the hot zone from `"H:<yyyy-mm-dd>:<window 0-11>"`. A hot zone equal to the Commission
  moves to the next zone in the list.
- **Commission (the owner's choice):** getting a set piece, not a free roll, while in today's zone. The tracker keeps
  the zone at loot time, so a piece graded after combat counts where it was looted. Done once a day, with one chat
  line.
- **Streak:** saved as `db.streak = { count, last, best }`, with days counted from 1970-01-01.
  - A Commission done the day after `last` adds 1. A later day starts again at 1.
  - The streak shows 0 once a whole day passes without a Commission.
- **Hot zone (the owner's choice):** marked only, with no bonus. Grades stay checkable from their inputs (story 20).
- **Shown in:** the Card (the streak and today's line), the Here page (top right; gold when you're in the hot zone or
  the Commission zone), and `/codex today`. The time left is redrawn every 30 s while a page is open.

## Alternatives Considered

- **Pick a set:** set lists and named-set keys differ between players, so they wouldn't all get the same set.
- **Pick a level range:** fair to every level, but it doesn't send players to the same place (story 45).
- **UTC days:** the same for everyone, but the day could change in the middle of a realm's evening.
- **Send the picks by message:** needs someone online to decide, and the PRD asks for no messages.
- **A grade or score bonus in the hot zone:** grades would no longer follow from their inputs alone.
- **Reuse `Grades.Hash`:** it would tie the daily picks to the grade engine's hash, which may have its own reasons
  to change.

## Consequences

- Changing `Calendar.ZONES`, the hash or the key texts changes everyone's picks. Players on different Codex versions
  would then chase different zones. The tests pin the picks for fixed dates to catch this.
- The shared card (`C:` format 1) doesn't carry the streak yet. Adding it needs a new card format (#15 or later).
- Zone names are compared as English text, like the Here page.
- Unverified at close: completing the Commission in game, the streak across days, the in-zone gold marks, and two
  players seeing the same picks. The owner's `/codex today` matched picks worked out separately in JavaScript.
