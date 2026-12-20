# Issue #7: PRD-001: Here page for the current zone

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 007
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/7

## Acceptance Criteria

- [x] The page updates when the zone changes.
- [x] It lists the sets with a piece from this zone, with owned and missing pieces.
- [x] Each missing piece shows its source from ATT.
- [x] Each set suggests the alts that can wear it.
- [x] Unit tests cover the zone-to-sets lookup and the alt suggestion.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-19 — Session start
Files explored: PRD-001 stories 31-36 and the #2 API notes, Zones.lua (classic zone level ranges), AttBridge.lua (collected checks only), GahBridge.lua (Alts with armour type; Items copies GAH's ATT-derived `from` source paths), SetPage.lua (shows p.from[1] as the source), Album.lua, Card.lua. Survey of the real data (scratch script, 573 sets, 4219 pieces, 4284 source lines): World Drop 2338, crafted ~720 (Leatherworking 331, Tailoring 196, Crafted Item 172, Blacksmithing 20), Premier PvP Gear 359, Tier 0.5 Sets 194, Outdoor Zones 161 (mostly "Outdoor Zones > Zephras Isle > Zone Drop" and "Common Vendor Items"), Dungeons & Raids 133; only a small share of lines name a zone or dungeon. 74 pieces have no source.
Decisions made (owner, 2026-12-20): the page lists (1) sets with a piece whose source path names the current zone or dungeon, then (2) world-drop sets that fit the zone's level range from Zones.lua (cities and zones without a range show only the first part); alts suggested by armour type only, for sets still missing pieces (non-armour sets suggest no one); missing pieces show GAH's saved ATT source paths, as the set page does.
Blockers: none.
Built (plan approved): new Here.lua (tab after the Album). Pure parts: Places (zone + subzone, lower-case), LineNames (whole " > " parts), HereLine, IsWorldDrop, Missing (pieces from here first; one per look when counting looks), Lookup (named = a piece's source names the zone or subzone; level = a world-drop piece and Album.SetLevel inside Zones.Range; unfinished sets only, fewest left first), Alts / BringText (armour type only, 4 names then "+N", "No alt collects X", nothing for non-armour sets), PieceText, Header, Rows (world drops capped at 25 with an "and N more" note), InfoText. Page: header, scrolling set blocks (icon, name, info, Bring line, up to 8 missing pieces with sources, click opens the set page). Follows ZONE_CHANGED_NEW_AREA / ZONE_CHANGED / ZONE_CHANGED_INDOORS while on screen, without the ATT re-check; opening the tab does the full check. Zones.Range(name) added. Set page back button returns to the page the set was opened from (Window.lua ns.CurrentPage; SetPage.back; "< Here", "< Card"; the Album when opened with the window closed). Tests: test-here.lua (45), test-zones (+3), test-window (+2), test-setpage (+6); real-sets.js prints "here: Westfall 0 from here, 38 world-drop; Scholomance 14 from here, 0 world-drop".
Self-review (manual, code-review skill not invocable): a test caught `local id, title = a and f()` dropping the title (Lua keeps only the first result after `and`); fixed. 31 of 31 passed with --real; HEAD still ec8b51a.
