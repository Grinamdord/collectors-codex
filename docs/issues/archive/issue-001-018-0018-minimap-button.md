# Issue #18: PRD-001: Minimap button

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 018
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/18

## Acceptance Criteria

- [x] A minimap button opens and closes the Codex window, with a tooltip on hover.
- [x] It can be dragged around the minimap's edge; its position is kept after /reload and logging out.
- [x] `/codex minimap` hides or shows it, and that choice is kept.
- [x] It uses the Codex icon once one exists, and a stand-in from the game's own icons until then. (Built with #17, so it uses the Codex icon directly; no stand-in needed.)
- [x] No new globals except the button's frame name; the test run's globals check passes.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-06 — Session start (with #17/#18 together)
Files explored: GAH tools/build-art.ps1 (Edge headless SVG->PNG, System.Drawing -> 64x64 TGA), GAH minimap button (GlobalAltHelper.lua CreateMinimapButton/PositionMinimapButton), art/drafts/icon-options.html (option C)
Decisions made: Minimap.lua like GAH's button (no library), default angle 160 (GAH uses 200), settings in CollectorsCodexDB.minimap {angle, hidden}; /codex minimap in Core.lua; uses the #17 icon (built together, so no stand-in). Tests: test-minimap.lua (18), test-core +2. Self-review (manual): no findings.
Blockers: none
HITL (2026-12-07): owner confirmed in game: click open/close, tooltip, drag kept after /reload, /codex minimap hide/show kept, plain /codex still opens the window.
