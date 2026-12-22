# ADR-012: The community finds users through a channel roster and a whisper handshake, sending through one queue

## Status

Accepted

## Context

Issue #10 is the community transport behind every later community issue (cards, records and sync, the
noticeboard). WoW has no realm-wide addon channel, and a guild-only community would leave out most players. #2
found that `JoinTemporaryChannel` and the channel roster work on Forever, and that addon whispers work. It also found
that addon messages on a custom channel reached only their own sender, which The Fishing Log says Forever
rejects. Anyone can `/join` a public channel by hand. The server limits addon messages to about 10 in 10 seconds.
PRD story 49 says nothing may be sent in combat or in instances.

## Decision

- **Channel:** `CollectorsCodex`, with fallbacks `CollectorsCodex2` and `CollectorsCodex3` if a join hasn't worked
  after 5 s. The prefix is `CCodex`. The names were chosen by the owner. The channel is only read, never talked in.
  It is joined 8 s after login and hidden from the chat windows.
- **Who counts:** a channel member counts as a Codex user only once their Codex has whispered a hello (`H:<version>`)
  or an answer (`A:<version>`). Each new member gets one hello and each hello gets one answer, per session. A member
  who leaves the channel stops counting and is greeted again on return.
- **One queue:** everything goes out through `Comms.queue`, at most one message per 1.5 s (about 6 in 10 s). It is
  first in, first out, drops duplicates and holds at most 50 messages. A message waits while sending is blocked
  (community off, combat, an instance or chat lockdown) and goes out afterwards.
- **Format:** a kind letter, then `:`-separated fields, with `%`, `:`, `|` and newlines percent-escaped. Anything over
  255 bytes is refused.
- **Trust:** secret values, other prefixes and the player's own echoed messages are ignored. Of another player's
  message, only the version number is kept.
- **Off:** `/codex community` (saved per account, on by default) leaves the channel, empties the queue and forgets
  the users. Nothing is sent while it is off.
- **Display:** "N Codex users online" at the left of the window's title bar (the owner chose it over a footer, which
  would overlap the pages) and in the minimap tooltip.

## Alternatives Considered

- **Count everyone in the channel.** It sends nothing, but anyone who joins by hand would count.
- **Addon messages over the channel.** One message would reach everyone, but #2 saw it reach only its sender, and
  The Fishing Log says Forever rejects it. One channel hello per join still tests it; `/codex commtest` shows the
  result.
- **A guild or party transport.** The community is realm-wide by design (PRD).

## Consequences

- Later community messages (cards, records, notices) are new kind letters through the same queue. Big sends must
  stay small, or be spread over time, to fit 1 per 1.5 s.
- The count lags a join or leave by up to about 30 s (the roster poll) plus the queue.
- If the roster gives only first names, `Comms.FullName` completes them from the GUID. This is unproven until the
  two-player check, which hadn't been done at close.
