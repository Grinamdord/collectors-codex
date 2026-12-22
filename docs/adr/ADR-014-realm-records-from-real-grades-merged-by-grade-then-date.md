# ADR-014: Realm records come from real grades on finished sets, and every client merges them by grade, then date

## Status

Accepted

## Context

Issue #12 adds realm records (PRD stories 5, 19, 29, 41-43). A record is the best grade for a set on the realm, with
its holder and date. Nothing holds the records centrally: each client sees only what other Codex users whisper to
it, on #10's transport. PRD story 19 says free-roll grades (given at install to pieces already owned) count for a
player's own card but not for records. A set's grade is worked out per piece, and some pieces may still be free-roll
grades or not collected yet.

## Decision

- **Real grades (Grades.lua):** each piece keeps a `real` roll beside its best roll: the best roll that wasn't the
  free roll, as `{ g, mw, at }`. A free roll never replaces it. Older saved data without `real` counts its best
  roll as real unless its source is `free`.
- **A player's own record grade (Records.Own):**
  - It exists only when every piece with a look is collected and has a real grade (the owner's choice).
  - The grade is the rounded average of those real grades. The date is the latest of their dates.
  - A free-roll piece must be obtained again before the set counts.
- **Merge rule (Records.Better):** a higher grade wins; at the same grade the earlier date wins. Every client applies
  the same rule to its own and received records, so all of them end up holding the same winner.
- **Messages:**
  - `R` carries records, 6 fields each: set key, set name, grade, holder, account ID and date. A batch is cut into
    as many single (unsplit) messages as needed, each checked with `Comms.Encode`, so one lost message loses only a
    few records.
  - `W` asks for a sync. It's answered with every record the client knows, newest first, at most 150 (about the
    queue's 50 messages). The same asker is answered at most once per 60 s.
  - A client asks the first 2 users it confirms each session for a sync. Comms gained `Comms.OnUser(fn)`, a hook
    called in pcall for each newly confirmed user.
- **When own records are worked out (Records.Update):** 15 s after login, and 3 s after a set piece gets a real
  grade (behind a timer, because it reads ATT's fresh collected state, which the tracker doesn't ask for at loot
  time). New or better own records are whispered to every confirmed user online.
- **Telling the player:** taking another account's record prints one line. A received record that beats one of this
  account's prints one quiet line: "<holder> took the realm record for <set>: 90 Superb (yours was 85)." There's no
  popup and no sound.
- **Shown in:** the Album tooltip, the set page and Wardrobe, the Here page's info line, and the Card ("Realm records
  held: N · names"). `/codex records` reports how many known records this account holds.
- **Card score:** each record held adds 20 points (the owner's choice).
- **Trust:** received text has `|` turned into `/` and is cut at 64 characters. Grades, dates and keys are checked
  before use. Records are saved in `db.records.sets`.

## Alternatives Considered

- **Count free-roll grades:** every install would start with records nobody earned, which story 19 rules out.
- **A record for a part-finished set, or from the best pieces only:** it would compare unlike things (a set with
  three pieces against a full one). The owner chose finished sets with every piece real.
- **The later date wins a tie:** a record could be taken by matching it, not beating it. The first to reach a grade
  keeps it.
- **Sync from everyone online:** each answer is up to 50 messages through one slow queue. Two answers cover a newcomer.
- **Work records out at loot time:** it would ask ATT for a full check in the middle of looting, which the tracker
  avoids.

## Consequences

- #15 (Hall of Fame and seasons) builds on `db.records` and the `R` message.
- Records are only as honest as the clients sending them. A forged `R` with this account's ID would show as "yours";
  nothing signs a record.
- Named-set keys come from each player's GAH data and may differ between players. Game sets share their keys.
- Player-to-player delivery, the sync and the beaten line are unproven until a two-player check, which wasn't done at
  close.
- A change to the `R` fields needs every client updated, as older clients would misread it.
