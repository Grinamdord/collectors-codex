# ADR-020: Settings are registered by their owners in Core, with one setter shared by the page and chat

## Status

Accepted.

## Context

Before PRD-002, every Codex switch was a chat command (`/codex setsize`, `community`, `hidecard`, `minimap`). PRD-002
adds a Settings page that shows them all. Two needs shaped how the page gets its list:

- Later features will add more settings, and adding one shouldn't mean editing the page.
- The page and the chat commands must never disagree about a value or do different things when it changes.

## Decision

- **A settings list in Core.lua:**
  - `ns.RegisterSetting{ key, group, order, label, help, kind = "toggle" | "number", get, set, min, max, step }`;
  - `ns.Setting(key)` and `ns.Settings()`, which lists by group (Sets, Community, Interface, then others by name),
    then `order`, then label;
  - `ns.ChangeSetting(key, value)`, which forces a toggle to true or false and rounds a number to a whole step within
    its limits before calling the setter.
- **Core is the home**, beside the shared helpers (ADR-019). It loads first, so an owner can register at load time
  wherever it sits in the .toc, and every test namespace already loads it.
- **Each owner registers its own setting.** Core owns the set size; Comms, CardView and Minimap register theirs
  (#36-#38).
- **One quiet setter per setting.** It saves the value and applies it, and prints nothing.
  - The page calls it through `ns.ChangeSetting` on every click.
  - The chat command is a shortcut: it checks its own input, prints its confirmation line, then calls the same
    setter. For the set size the setter is `ns.SetMinPieces`.
- **The Settings page (Settings.lua) builds its rows from `ns.Settings()` every time it is drawn.** A setting whose
  file didn't load is therefore simply missing from the page. The page is tabless (ADR-005) and opens from a gear in
  the title bar.
- **No new saved tables.** Each value stays where its owner already saves it.

## Alternatives Considered

- **The page holds a fixed list of the four settings.** Simpler today, but every new option would edit the page, and
  the page would have to know each owner's internals.
- **The page calls the slash handler with a command string.** No new API, but toggle commands flip rather than set a
  value, every click would print to chat, and the page couldn't read limits or help text.
- **The registry in Settings.lua.** Settings.lua is a new file that only loads after a full client restart, so owners
  registering into it would fail until then. Core always loads.
- **Blizzard's own Settings API panel.** Out of scope for PRD-002; possible later, reading the same registry.

## Consequences

- A new setting is one `ns.RegisterSetting` call in the owner's file, plus its tests, with no change to the page.
- Chat and page can't drift apart, because both end in the same setter. The tests check that each slash command
  reaches it.
- Setters must stay quiet. Any chat line belongs to the slash command, not the setter, or the page would print on
  every click.
- The registry has no unregister and no scrolling; a page with many more settings will need a scroll frame.
