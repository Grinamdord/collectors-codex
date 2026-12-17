# Issue #4: PRD-001: Grades, free roll and editions

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 004
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/4

## Acceptance Criteria

- [x] The same inputs always give the same grade, band name and Masterwork flag; the vendor cap applies to vendor buys.
- [x] Band names, Masterwork chance, vendor cap and edition thresholds are one tunable table (PRD's proposed numbers as defaults).
- [x] The free roll runs once per account, marks each grade as a free roll, and never runs again.
- [x] Album cards show each set's grade, or a "so far" grade with "n of m pieces", and its edition.
- [x] A piece's tooltip or detail shows its grade, band name and how it was obtained.
- [x] Unit tests cover the engine, averages, editions and the run-once rule.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-15 — Session start
Files explored: PRD-001 (Grades section: bands, ~1% Masterwork, vendor cap 60 no Masterwork, editions Bronze <50 / Silver 50-74 / Gold 75-94 / Masterwork 95+, hash of account id + item + source + time, free roll at install counts for card/set grades not records), Album.lua (Card, tiles, TileTooltip, Data cache + ATT Recount), SetCatalogue.lua (pieces: id, n, e, ap, k; IsCollected by mode; Count), SetPage.lua (Rows, RowTooltip, piece rows), Core.lua (db.created = install time), ADR-002 (owned checked live in ATT), Toast.lua (primes Album.Data 8 s after login).
Decisions made: (owner) account identifier = a random ID made once and saved in CollectorsCodexDB; an edition shows only on finished sets (unfinished show "so far" + n of m); vendor buys scale their roll into 0-60 (no Masterwork). Plan proposed (awaiting approval): new Grades.lua (FNV-1a + murmur fmix32 in arithmetic, tunable table, Roll/Keep/SetGrade, run-once free roll at db.created time), Album tiles/tooltip, SetPage rows/tooltip, tests + --real free-roll count.
Blockers: none.
Built (plan approved): Grades.lua (TABLE, SOURCES, Fnv1a/Fmix/Hash in float arithmetic, Band, Edition, Inputs, Roll, Keep, SetGrade, Text, DB with random account ID, Of, FreeRoll at db.created, run-once via freeRollAt); .toc loads it after SetCatalogue.lua; Album: GradeOf, Card(s, g) count line ("Gold · 82" / "3 / 6 · 61 so far" / "Complete" when ungraded), GradeLine, edition colours on finished tiles, tooltip grade line + per-piece grades, free roll + chat line in Data() after Recount; SetPage: Rows grade/obtained/at, Header grade/edition, TooltipLine on the item tooltip, row grade text, "Free roll · <source>", header grade line. Tests: test-grades.lua (42), album/setpage extended, --real free-roll pass (246 pieces graded on the owner's data, each once; 16 finished sets: 7 Bronze, 9 Silver; second run returns nil).
Gotcha: fengari has 32-bit integers that wrap above 2^31; float constants keep the hash identical to WoW's float-only Lua 5.1.
Self-review (manual, code-review skill not invocable): no findings. Free roll grades pieces GAH's scan already marks collected even if ATT is late at login (Recount only adds). Known limit: only pieces in the current catalogue (min set size) get a free roll.
Automated checks: 25 of 25 passed (node tests/run-all.js --real); HEAD still 4dd48fb.
HITL (2026-12-16): owner confirmed in game after a full restart: "everything looks good" (free-roll chat line once, edition tiles and colours, so-far counts, Album and item tooltips, set page grades).
