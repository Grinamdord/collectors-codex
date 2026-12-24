# ADR-019: Shared helpers live in Core.lua, and every test namespace loads Core

## Status

Accepted.

## Context

PRD-001's pages were built one issue at a time, and each wrote the small helpers it needed for itself. The closing
analyze-file sweep (issues #21-#34) found:

- the 1-pixel border written 4 times;
- received text cleaned 4 different ways (two of them let a line break through);
- the send-to-everyone loop, the server clock, key counting, the combat check, the class-coloured name and the
  once-a-minute timer each written 2 to 4 times;
- the dot, dash and gold-colour constants declared in up to 8 files.

The helpers needed one home. Two limits shaped the choice:

- New addon files only load after a full client restart, so an existing file is the cheapest home.
- Each Lua test loads only its own addon file (plus any it chooses) into a namespace it builds itself.

## Decision

- **One home:** the shared helpers are in Core.lua. Core is first in the .toc, so a page can read them when it
  loads (for example `local DOT = ns.C.DOT`). They are:
  - `ns.C` (DOT, DASH, GOLD), `ns.Trim`, `ns.PathParts`, `ns.SafeText`, `ns.Safe`, `ns.InCombat`, `ns.ServerNow`,
    `ns.Count`, `ns.ClassName` and `ns.Every`;
  - `ns.UI.Border` and `ns.UI.Paint`.
- **Two exceptions, kept where they are:**
  - Sending to every user is `Comms.SendAll`, because that is Comms' job.
  - The set header and piece-row fill are `SetPage.FillHeader` and `SetPage.FillPieceIcon`, which the Wardrobe
    calls.
- **Tests load Core:** every Lua test builds its namespace with `Test.Namespace { ... }` from
  `tests/lua/harness.lua`. This loads Core.lua first, with a stand-in `CreateFrame` and `SlashCmdList` that are
  swapped in only while Core loads, and then copies the test's own stand-ins over it.
  - `tests/real-sets.js` does the same through an `NS()` prelude in its one `runLua` runner.
  - The harness also holds `check` and `Done`, the stand-in frames, the chat and timer stubs, and the two
    sample item sets.
- **Left out on purpose:** SetCatalogue keeps its own literal dash. It mirrors GAH's `web/sets.js`, and the
  real-data comparison loads it on its own.

## Alternatives Considered

- **Window.lua as the home.** Pages already call Window's `RegisterPage` when they load, but Window loads after
  Core and has frames of its own to build. Its tests would also have to load Window, which makes and registers UI.
- **A new Shared.lua.** It would be the cleanest home, but it needs a full client restart, and it would add a
  file to the load order every test has to replicate.
- **Helpers stay with their first user** (for example Luck.Parts). Here.lua loads before Luck.lua, so the Here
  page couldn't use it when it loads, and each test would have to load the owning page as well.
- **Each test keeps its own namespace and stubs the few helpers it needs.** That is the same duplication again,
  this time in 23 test files.

## Consequences

- Every page shares one look and one rule. For example, received text can no longer differ between the Card and
  the noticeboard.
- **A new test must build its namespace with `Test.Namespace`.** A test that builds `ns` by hand fails at the first
  `ns.C` or `ns.SafeText` it reads.
- **A new shared helper goes in Core.lua**, with a check in test-core.lua.
- Core.lua is no longer only saved data and the slash command. Its helper section is the first place to look before
  writing a small utility in a page.
