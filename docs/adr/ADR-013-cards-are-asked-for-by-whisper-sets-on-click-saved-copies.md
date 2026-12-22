# ADR-013: Cards are asked for by whisper, set pieces only on click, and viewed cards are saved

## Status

Accepted

## Context

Issue #11 lets a player view another Codex user's card (PRD stories 10, 11, 52). It's the first feature on #10's
transport that sends more than a hello. A card with six best sets is longer than one 255-byte addon message. PRD-001
says the card is shared as a compact summary, with full set details sent only when a set is opened. Another player
may be offline, busy or in an instance, and may have hidden their card. Set keys come from each player's own GAH
data, so they can't be looked up on another client.

## Decision

- **Transport additions (Comms.lua):**
  - `Comms.Send` splits a long message into numbered parts (`~:<seq>:<i>:<n>:`, at most 20). They all go through
    the one queue, or none do.
  - The receiver joins the parts per sender, in any order, and drops an unfinished message after 60 s.
  - `Comms.Handle(kind, fn)` gives whispered message kinds to other files. Channel messages never reach handlers.
  - `Comms.UserFor` finds a confirmed user by full name, or by a first name only one user has.
- **Messages:**
  - `Q:card` is answered with `C:` (format 1): updated time, score, rank, title, sets finished, edition counts,
    pieces graded, alts, and the best sets with their keys.
  - `Q:set:<key>` is answered with `S:`: one set's pieces, each with item ID, grade, Masterwork flag and whether it's
    owned. It's sent only when the viewer clicks that set.
  - A hidden card answers both with `X:hidden` and nothing else. Without set data the answer is `X:none`.
  - Each asker gets at most one answer per request per 10 s.
- **"Updated":** the latest first or best date among the sender's grades, or their install time.
- **Viewer:** a no-tab `viewcard` page.
  - "Asking…" shows until the answer arrives.
  - After 10 s with no answer it shows the saved copy, marked "saved copy from <date>", or "No answer".
  - Saved copies live in `db.cards`, up to 50, oldest dropped. A `hidden` answer deletes the saved copy.
- **Menu:** "View card" appears only for confirmed users (the owner's choice), through `Menu.ModifyMenu` on the
  player, friend, party, raid and chat-roster menus, each in pcall. `/codex card First Last` does the same from chat.
  `/codex hidecard` hides the card.
- **Trust:** received text is shown with `|` turned into `/`, cut at 64 characters. Numbers are checked before use.
- **Self-whispers:** Comms now ignores only its own channel echo, not its own whispers. Viewing your own card runs
  the whole path on one character.

## Alternatives Considered

- **Send everything at once:** the card and every best set's pieces would be about 8 messages (12 s in the queue)
  for each view, mostly unread. PRD-001 asks for details only on opening.
- **Push cards to everyone on login:** it would flood the queue on a busy channel and send hidden players' data.
- **"View card" on every player's menu:** it could only fail for non-users. The owner chose confirmed users only.
- **No saved copies:** an offline player would show nothing at all.

## Consequences

- #12 (records and sync) and #14 (noticeboard) use `Comms.Send` and `Comms.Handle` with new kind letters.
- The menu line and player-to-player delivery are unproven until a two-player check, which wasn't done at close.
  #10's handshake has to work first, or no one is "confirmed".
- A card format change needs a new `Card.FORMAT`. Older clients refuse the new format instead of misreading it.
