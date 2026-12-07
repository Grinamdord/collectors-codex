# Issue #17: PRD-001: Addon icon (the Collector's Card)

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 017
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/17

## Acceptance Criteria

- [x] The icon is drawn as `art/icon.svg` (option C: the Collector's Card) and a script turns it into the game's icon texture.
- [x] The .toc uses it, so it shows in the AddOns list at character select and in the AddOns menu on the minimap.
- [x] It reads clearly at 16 and 32 pixels.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-06 — Session start (with #17/#18 together)
Files explored: GAH tools/build-art.ps1 (Edge headless SVG->PNG, System.Drawing -> 64x64 TGA), GAH minimap button (GlobalAltHelper.lua CreateMinimapButton/PositionMinimapButton), art/drafts/icon-options.html (option C)
Decisions made: art/icon.svg = option C; tools/build-art.ps1 adapted from GAH (Edge headless -> media/icon.tga 64x64 + art/curseforge-logo.png 400x400); .toc IconTexture. Self-review (manual): no findings; logo render checked.
Blockers: none
HITL (2026-12-07): owner confirmed in game: icon in the AddOns list, the AddOns menu and on the minimap button, clear at size.
