# ADR-016: Hunt notices are one per poster, whispered to every user, and brought to newcomers with the records sync

## Status

Accepted

## Context

Issue #14 adds a hunt noticeboard (PRD story 46): a Codex user posts a short notice with where they are, and other
online users see it until it expires. It's the third feature on #10's whisper transport, after cards (#11) and
records (#12). There's no server, so every client keeps its own board. Players come online at different times, and
the PRD plans a Community page that will later hold the Hall of Fame (#15).

## Decision

- **Where (the owner's choice):** a sixth tab, Community, with a text box, Post and "Remove mine". The zone comes
  from where the player is. `/codex post <text>` and `/codex unpost` do the same from chat.
- **A notice:** `{ poster, at, zone, text }`.
  - `at` is server time (`GetServerTime()`), so ages and expiry agree between clients.
  - The text is cut to 80 characters and the zone to 40, on one line, with `|` shown as `/`.
- **Lifetime and limit (the owner's choice):** 1 hour, one notice per poster.
  - A newer notice replaces the older, and an older copy changes nothing.
  - A poster's own new notice is dated after their last notice and last removal, even within the same second, so
    other boards always take it.
- **Messages:**
  - `N` (poster, at, zone, text) is whispered to every confirmed user when posting.
  - `D` (at) removes a notice. It's applied only to the sender's own notice, since the game names a whisper's
    sender, so nobody can remove another player's notice.
  - A removal mark is kept for an hour, so a relayed old copy can't bring a removed notice back.
  - Received notices that are expired, or dated more than 5 minutes ahead, are refused. A removal dated further
    ahead is limited to now plus 5 minutes.
- **Late joiners (the owner's choice):** Records gained `Records.OnSync(fn)`. After answering a `W` sync request, it
  calls each hook in pcall, and Community sends up to 20 live notices to the asker as `N`. There's no extra request
  kind.
- **Saved:** the board is kept in `db.board` (notices and removal marks, pruned on each read), so it survives
  `/reload`.
- **No chat line** when a notice arrives; it only appears on the board.

## Alternatives Considered

- **Board inside the Here page, or chat only:** the owner chose a tab, which the PRD's Community page also
  plans for.
- **Several notices per player, or 30 minutes / 2 hours:** one per player keeps the board from being flooded. An
  hour outlasts a farming session without leaving stale notices up for long.
- **Only notices posted after you log in:** the board would start empty every session.
- **Broadcast on the channel:** Forever refuses addon messages on custom channels (#2, ADR-012).
- **Accept relayed removals:** anyone could then take down anyone's notice.

## Consequences

- A relayed notice's poster name comes from the relaying client, so a forged notice "from" another player is
  possible. A forged removal isn't.
- Each post sends one whisper per confirmed user through the shared queue of 50. On a busy realm a post can reach
  only part of the users at once, and the Post result line says how far it got.
- #15's Hall of Fame can go on the same Community tab.
- Unverified at close: a second player receiving, seeing and losing a notice, and a late joiner getting the board.
  Posting, replacing, the countdown, removing and keeping the board across `/reload` were checked in game on one
  character.
