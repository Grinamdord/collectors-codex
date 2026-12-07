# Issue #1: PRD-001: Addon shell and Roster page

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 001
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/1

## Acceptance Criteria

- [x] The addon lists ATT and GAH as required dependencies and does not load without them.
- [x] A slash command and an addon-compartment entry open and close the Codex window.
- [x] The Roster page lists every alt GAH knows on this account, with class, level and armour type.
- [x] The Codex never writes to GAH's saved data (checked by a test on the GAH reader).
- [x] Account-wide saved data for the Codex exists and survives a /reload.
- [x] Test runner and globals check run with one command and pass.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-06 — Session start
Files explored: GAH GlobalAltHelper.toc, GlobalAltHelper.lua (WriteCharacter: name, realm, class, classFile, level, faction, hidden flag), GAH tests/run-all.js + package.json (fengari runner pattern)
Decisions made: armour type by class only, no level rule (user: looks are account-wide); hidden GAH alts left out entirely; /codex + AddOns-menu entry, no minimap button. Built: .toc (deps ATT+GAH, SavedVariables CollectorsCodexDB), Core.lua, GahBridge.lua (read-only copies), Window.lua (page registry + tabs), Roster.lua; tests (core 11, gahbridge 16, roster 8, globals check on all 4 files); CLAUDE.md; AddOns junction. Self-review (manual; code-review skill not invocable): no findings. Real data: 20 saved, 18 shown, 0 without armour. CORTEX delegation skipped (project isolation).
Blockers: none
HITL (user): window opens, Roster shows 18 alts with hidden alts left out (incident-002 false alarm: level-1 alts mistaken for bank alts), drag/Escape/AddOns menu/character-select checks good. Found: first /codex did nothing (new frames start shown; incident-003) - fixed with win:Hide() after creation + tests/lua/test-window.lua (7). Realm column removed (GAH saves it blank on Forever).
