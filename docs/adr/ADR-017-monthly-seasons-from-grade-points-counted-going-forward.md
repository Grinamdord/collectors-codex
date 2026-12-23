# ADR-017: Monthly seasons score grade points counted going forward, and each client keeps its own Hall of Fame

## Status

Accepted

## Context

Issue #15 adds monthly seasons and a Hall of Fame (PRD stories 6, 47 and 48). A season runs for a calendar month and
ranks Codex users. When it ends, the winners go into the Hall of Fame, which also lists record holders and Masterwork
finds. There's no server, so like the noticeboard (ADR-016) every client builds its own copy from whispers. Saved
grades keep only each piece's best roll, not when each copy came, so a month's score can't be rebuilt from them.

## Decision

- **Points (the owner's choice):** points come from grades.
  - A real set piece adds its grade / 10, from 1 to 10.
  - A Masterwork roll adds +10.
  - Each realm record taken this month adds +20.
  - The free roll counts for nothing.
- **Once per item per season (the owner's choice, from review):** an item counts once.
  - A later copy adds only what its better grade improves on, so repeat copies can't farm points.
  - Every Masterwork roll still adds +10 and is shared as a find.
- **Counted going forward:** `Season.OnRoll` is called from Tracker for each real roll, and `Season.OnRecordsWon` from
  Records for newly won records. The season is saved in `db.season` (month, points, pieces, Masterworks, the record
  sets counted, each item's points).
- **The month:** the realm calendar (`Calendar.Now()`, as in ADR-015). When the month changes, the standings heard
  are ranked, the top 3 go into the Hall of Fame (once per month, 24 seasons kept), and everything restarts.
- **Messages:**
  - `P` (account, name, month, points, at) is an account's standing. It's sent 30 seconds after the first change,
    so a run of loot sends one message.
  - `F` (name, account, item ID, item name, at) is a Masterwork find. The Hall keeps the last 50 finds, up to 31
    days old.
  - A standing for another month is ignored, and a newer standing replaces an older one. An account's own standing
    is never taken from a copy.
- **Late joiners:** a Records sync hook (as in ADR-016) sends up to 30 standings and 20 finds after answering a `W`.
  A newly confirmed user is sent this account's standing.
- **Where (the owner's choice):** views on the Community tab (Noticeboard, Season, Hall of Fame), added with
  `Community.AddView`. The Card's streak line adds "Season: 3rd of 7, 142 points".

## Alternatives Considered

- **Score sets completed, or new pieces only:** the owner chose grade points, which keep rewarding good rolls.
- **Rebuild a month from saved grades:** saved grades keep the best roll only, not each copy.
- **Count every copy:** repeat loot of one item would decide the season.
- **Hall of Fame on a seventh tab or the Card:** the PRD's Community page already holds the noticeboard.

## Consequences

- Each client archives the winners from the standings it heard. Two clients can list different winners, and past
  winners aren't sent to newcomers.
- Relayed standings and finds aren't signed, so a forged standing or find is possible (as with notices).
- A record's month is read from the computer's own clock, so a record won in the last hours of a month can count
  for the wrong one.
- Points aren't counted for loot from before the update.
- Unverified at close: a second player's standing and finds arriving. The views, the Card line, points for a new
  piece and the repeat rule were checked in game on one character.
