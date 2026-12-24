# PRD-002: Settings page

**Status:** Complete
**Completed:** 2026-12-24
**Docs Updated:** 2026-12-24
**Date:** 2026-12-24
**Author:** Synthesized from design session with the project owner

---

## Problem Statement

Every switch the Codex has is a chat command: `/codex setsize N` for the smallest named set, `/codex community` to
join or leave the community, `/codex hidecard` to keep the Collector's Card private, and `/codex minimap` for the
minimap button. A player has to know these commands exist, remember their exact words, and guess the current state
(is the community on? is my card hidden?). The code itself says these switches live in chat only "until a Settings
page exists". Nothing in the window shows what is set, and a new player never finds out the options are there.

## Solution

A Settings page in the Codex window, opened from a small gear button in the window's title bar. It lists every
setting with its current value and a one-line explanation: checkboxes for on/off choices, and a number with − and +
buttons for the minimum set size. A change takes effect at once and is saved, exactly as the matching `/codex`
command does today. The chat commands stay as shortcuts and change the same values, so the page and chat always agree,
and the page shows a change made from chat the next time it is drawn.

Each module that owns a setting registers it, the same way pages register with the window. The Settings page draws
whatever is registered, so a later feature adds its own setting without editing the page.

## User Stories

1. As a player, I want a Settings page in the Codex window, so that I can see and change the Codex's options without
   remembering chat commands.
2. As a player, I want to open Settings from a gear button in the title bar, so that it is reachable from every page
   without taking a content tab.
3. As a player, I want the gear to show a tooltip ("Settings"), so that I know what it opens before I click it.
4. As a player, I want the Settings page to open like the set page (no tab of its own), so that the tab row stays the
   six collection pages.
5. As a player, I want a way back from Settings to the page I came from, so that changing a setting doesn't lose my
   place.
6. As a player, I want every setting shown with its current value, so that I can tell at a glance how the Codex is set
   up.
7. As a player, I want a one-line explanation under each setting, so that I understand what it changes before I
   change it.
8. As a player, I want to change the smallest named-set size with − and + buttons, so that I can include or leave out
   small named sets without typing `/codex setsize`.
9. As a player, I want the set size limited to 2 through 10, with − disabled at 2 and + disabled at 10, so that I
   can't pick a size the Codex refuses.
10. As a player, I want a note that game sets are always included whatever the size, so that I don't think a size
    change hides the game's own sets.
11. As a player, I want the Album, Wardrobe and Here pages to show the new set list the next time I open them after
    changing the size, so that the change is visible straight away.
12. As a player, I want a "Community" checkbox, so that I can join or leave the Codex community channel from the
    window.
13. As a player, I want turning the community off to leave the channel and send nothing, exactly like
    `/codex community`, so that playing alone really is private.
14. As a player, I want the title bar's online count to change as soon as I flip the community switch, so that I can
    see it took effect.
15. As a player, I want a "Hide my card from other players" checkbox, so that I can keep my Collector's Card private
    without a chat command.
16. As a player who hid my card, I want other Codex users asking for it to be told it's hidden, as they are today, so
    that the page's switch behaves like `/codex hidecard`.
17. As a player, I want a "Show minimap button" checkbox, so that I can bring the button back after hiding it, even if
    I forgot the command.
18. As a player, I want the minimap button to hide or show the moment I change the checkbox, so that I see the effect
    without a `/reload`.
19. As a player, I want every change saved straight away, so that it is still set after `/reload` or the next login.
20. As a player, I want the chat commands to keep working, so that the shortcuts I already know aren't taken away.
21. As a player, I want a change made with a chat command to show on the Settings page, so that the page never shows
    a stale value.
22. As a player, I want `/codex` with no words to keep opening the window, so that nothing I'm used to changes.
23. As a player, I want settings grouped under short headings (Sets, Community, Interface), so that the page stays easy
    to scan as options are added.
24. As a player, I want settings listed in a stable order, so that I find each one in the same place every time.
25. As a player, I want the Settings page to work in combat for settings that don't move protected frames, and to say
    so when a change must wait, so that nothing errors mid-fight.
26. As a developer of a later feature, I want to register a new setting from its own file, so that adding an option
    never means editing the Settings page.
27. As a developer, I want a setting described by its key, label, help text, group, kind (on/off or number), getter,
    setter and, for numbers, its limits, so that the page can draw any setting the same way.
28. As a developer, I want one setter per setting shared by the page and the slash command, so that the two can't
    drift apart.
29. As a developer, I want the settings registry testable without the game, so that its ordering, limits and
    get/set behaviour are checked by the unit tests.
30. As a developer, I want a setting whose file didn't load (new file, no restart yet) simply left off the page,
    so that a missing file never breaks Settings.
31. As a player who updated without restarting the game, I want the gear to explain that Settings needs a full restart
    if the Settings file didn't load, so that I know why it's missing.

## Implementation Decisions

- **Settings registry (in Core).** Core gains `ns.RegisterSetting(setting)` and `ns.Settings()` (the registered
  settings in display order), next to the other shared helpers (ADR-019). Keeping the registry in Core means every
  owner module can register at load time, whatever its place in the .toc, and the tests already load Core.
  - A setting is a table: `key` (unique), `group` ("Sets", "Community", "Interface"), `order` (within the group),
    `label`, `help` (one line), `kind` (`"toggle"` or `"number"`), `get()` and `set(value)`; for `"number"` also
    `min`, `max` and `step`.
  - The registry clamps a number to its limits and rounds it to a whole step before calling `set`, and refuses a
    duplicate key. Listing is by group order, then `order`, then label.
- **Owner modules register their own settings and share one setter with their slash command.**
  - Core: the minimum named-set size (`sets.minPieces`, 2–10, step 1). Its setter is the existing set-size logic
    (`ns.SetSize`), which saves and redraws the open page.
  - Comms: the community switch, using `Comms.SetOn` / `Comms.IsOn` (joins or leaves the channel, updates the online
    count).
  - CardView: hiding the card, using `IsHidden` / `SetHidden`.
  - Minimap: the button's shown state. The toggle becomes a `SetShown(on)` / `IsShown()` pair that both the setting
    and `/codex minimap` use; the slash command keeps printing its confirmation line.
- **Slash commands stay**, as shortcuts to the same setters. `/codex setsize` with no number still says the current
  size.
- **Settings page (new file, Settings.lua).** A tabless page (`noTab`, like the set page, ADR-005) registered with the
  window. It builds rows from `ns.Settings()` each time it is drawn: a group heading, then per setting a checkbox
  (toggle) or a value with − / + buttons (number, each disabled at its limit), the label and the help line. A change
  calls the setting's `set` and redraws the page. A Back button returns to the page Settings was opened from, using the
  window's current page (`ns.CurrentPage`), as the set page's back button does.
- **Gear button (Window).** A small gear button in the title bar opens the Settings page. If the Settings file didn't
  load, the gear prints the usual "didn't load; restart the game fully" line (ADR-019's `Need` pattern) instead.
- **New file:** Settings.lua is a new addon file, so it loads only after a full client restart; the .toc lists it
  after the pages that own settings (before Minimap.lua is fine: the page reads the registry when drawn, not at load).
- **Combat:** toggling the minimap button and the checkboxes only shows or hides non-protected frames, so no combat
  guard is needed beyond what each setter already does; the page does nothing that moves protected frames.
- **Saved data:** no new tables. Each setting stays where its owner already saves it (`sets`, `community`, `card`,
  `minimap`).

## Issues

| Status | # | Issue | Description | Blocked by |
|--------|---|-------|-------------|------------|
| ✅ | 001 | [#35](https://github.com/Grinamdord/collectors-codex/issues/35) | Settings page with the set-size setting | — |
| ✅ | 002 | [#36](https://github.com/Grinamdord/collectors-codex/issues/36) | Community switch on the Settings page | [#35](https://github.com/Grinamdord/collectors-codex/issues/35) |
| ✅ | 003 | [#37](https://github.com/Grinamdord/collectors-codex/issues/37) | Hide-card switch on the Settings page | [#35](https://github.com/Grinamdord/collectors-codex/issues/35) |
| ✅ | 004 | [#38](https://github.com/Grinamdord/collectors-codex/issues/38) | Minimap-button switch on the Settings page | [#35](https://github.com/Grinamdord/collectors-codex/issues/35) |

---

## Related Open Issues

None. `docs/issues/` holds no open issue files: every PRD-001 issue, and the 14 analyze-file issues filed under it,
are closed and archived.

## Issue Consolidation Notes

None needed.

## Testing Decisions

- Good tests check what a player or another module sees: the settings listed and their order, a value after a set,
  the effect a setter has (redraw, channel left, card request refused, button hidden), and what the page shows. Not
  how a module stores things internally.
- **Settings registry** (test-core): registering, a duplicate key refused, listing order by group, order and label,
  number clamping and rounding (set size 2–10), get and set round trip.
- **Each owner's setting** (each owner's own test): set size redraws the open page and is saved; community off leaves
  the channel and empties the queue; hiding the card makes a card request answer "hidden"; the minimap button hides
  and shows and the choice is saved.
- **Settings page against stand-in frames** (new test-settings): rows built from a test registry, a checkbox click and
  a − / + step call the setter and redraw, the − and + buttons disable at the limits, and a value changed from outside
  the page shows on the next draw.
- **Slash commands route through the setters** (test-core): `/codex setsize`, `community`, `hidecard` and `minimap`
  end in the registered setters.
- Prior art: the shared harness `tests/lua/harness.lua` (`Test.Namespace`, `Test.Frame` stand-in frames, chat and
  timer stubs); test-setpage and test-wardrobe for a page against stand-in frames; test-core for the slash command;
  test-minimap, test-comms and test-cardview for the owners.
- In game: the gear opens Settings, each control changes its setting live, and the values survive `/reload`.

## Out of Scope

- New settings beyond the four that exist today (popup on/off, tooltip line on/off, grade tuning, counting mode). The
  registry makes them cheap to add later, each in its own issue.
- The session-only test switches (`/codex tracktest`, `/codex commtest`, `/codex testpopup`): they are debugging tools
  and stay chat-only.
- The set page's "Hide helm" / "Hide cape" boxes: they belong beside the model they change and stay on the set page
  and Wardrobe.
- Blizzard's own interface options panel (Settings API category): possible later, once the in-window page exists.
- Per-character settings: everything stays account-wide, as today.

## Further Notes

- The counting mode (looks or items) follows AllTheThings' own setting and is deliberately not a Codex setting
  (PRD-001).
- The window's tab row has room for a seventh tab (7 × 94 px) if the gear later proves hard to find; the owner chose
  the gear.

## ADR References

* ADR-020: Settings are registered by their owners in Core, with one setter shared by the page and chat (`docs/adr/ADR-020-settings-registered-by-their-owners-one-setter.md`)
