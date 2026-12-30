# ADR-022: Game info lives in Core, and the community files stop at load on Retail

## Status

Accepted. The community switch was replaced in ADR-027; the community now runs on Retail.

## Context

PRD-003 makes the Codex run on Retail as well as Forever. Release 1 is solo on Retail: no channel, cards, records,
seasons or daily Commission, because those are kept per Forever realm and Retail has many realms (release 2, #47 and
#48, keeps them per realm). Two questions had to be settled:

- How the Codex tells the two games apart, in a way the tests can fake.
- How the community parts stay off on Retail without a Retail check in every page and every command.

## Decision

- **`ns.Game` in Core.lua** is the one place that tells the games apart (`IsRetail`, `Name`, `MaxLevel`,
  `Community`). It is Retail when `GetBuildInfo`'s version doesn't start with "1." (Forever reports "1.60.1"), the
  same rule GAH uses. No version counts as Forever, so the tests and anything unknown keep Forever's behaviour. It
  sits in Core so every test namespace has it (ADR-019) and no new addon file needs a full restart.
- **Records.lua, Calendar.lua and Season.lua stop at load** where `ns.Game.Community()` is false, so `ns.Records`,
  `ns.Calendar` and `ns.Season` stay unset. Their callers already skipped a missing module, so they need no Retail
  checks of their own.
- **Community.lua registers a one-line tab instead** ("The community isn't on Retail yet…") and then stops, so the tab
  stays where players expect it.
- **`Comms.IsOn()` is false on Retail** whatever the saved choice, and `Comms.SetOn` does nothing. The saved choice is
  kept for when Retail gets the community.
- **A setting may carry `available`** (ADR-020's registry). `ns.Settings()` leaves out a setting whose `available`
  returns false, so the community switches are off the Settings page on Retail.
- **The community `/codex` words answer "Not on Retail yet."** on Retail, and the Card and Here show
  "Daily Commission: Not on Retail yet."

## Alternatives Considered

- **A Retail check inside each community feature.** This needs many scattered checks, and any one that's forgotten
  would join a channel or count a record on Retail.
- **Separate .toc files or load lists per game.** These are harder to keep in step. Turning the community on for
  Retail in release 2 would also mean editing load lists instead of one function.
- **Asking the client directly wherever it matters.** The rule would be spread out, and it's harder to fake in tests.

## Consequences

- Release 2 turns the community on for Retail by changing `ns.Game.Community()` (and keying the data per realm);
  the files and settings come back with it.
- Any new community module should stop at load in the same way, and its callers must keep skipping a missing module.
- Nothing played on Retail in release 1 counts towards season points, the streak or records. That is deliberate (owner's
  choice), not a gap.
- The Retail in-game checks wait until the Codex runs on a Retail client (#39 sets the .toc Interface line). Until
  then, tests/lua/test-retail.lua covers them with a faked Retail client.
