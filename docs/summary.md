# Collector's Codex — Project Summary

## Vision

Collecting appearances on WoW: Forever is a long and mostly solitary grind. AllTheThings tells you what's missing and Global Alt Helper tells you which alt holds what, but neither makes collecting fun to look at or gives you a reason to talk to the people farming the same zone.

Collector's Codex adds the missing game layer for transmog collectors who already use those two addons. Every set piece you obtain gets a grade from Battered to Pristine, with a rare Masterwork roll. Sets fill an album with Bronze to Masterwork editions, and your whole account shows on one Collector's Card. Grades are worked out from fixed inputs, so anyone can recompute them.

The Codex is also social without a guild or a server. Codex users on the same realm find each other and share cards, realm records, hunt notices and monthly season standings. Everyone gets the same Daily Commission and hot zone, so there's always something to chase together.

It started big on purpose: the first version has all of it, to be cut back once it's been played with.

---

## Current State

<!-- SUMMARY:current-state:START -->
The first version (PRD-001) and the Settings page (PRD-002) are built. Everything below works on one character in game; the parts that need a second
Codex user have so far been tested only in automated tests.

**Sets and the album.** The Codex groups your items into sets the same way Global Alt Helper's Sets page does: the
game's own sets plus groups of at least three alike-named pieces (the size is a setting). The Album shows one card
per set with its progress, grade and edition, with filters for armour type, level and progress, a search, and sorting. Clicking a
set opens its own page, with your character wearing it. The Wardrobe lets you flip through sets on your character
quickly. A small popup shows which sets moved forward whenever you learn a new look.

**Grades.** Every set piece you obtain (from a drop, quest, crafting or a vendor) gets a grade from 0 to 100 with a
name from Battered to Pristine, and about one in a hundred is a Masterwork. A later copy can only improve it, and
vendor buys are capped lower. Everything you had already collected got a one-time free roll at install. Rare and
boss drops also get a luck verdict, and item tooltips show the grade and luck.

**The Collector's Card.** The window opens on your card: a rank and title from your collection, your alts, your best
finished sets with their grades and editions, your daily streak, today's Commission and your season standing. You can
paste a plain-text summary into chat.

**Here and the Roster.** The Here page follows your zone and lists the unfinished sets you can work on there, where
each missing piece comes from, and which alts to bring. The Roster lists your alts.

**The community.** Codex users on the same realm find each other automatically. You can:
- view another user's card by right-clicking them or with `/codex card`;
- see realm records (the best grade per set, with holder and date), which newcomers receive in a sync;
- chase the same Daily Commission and two-hour hot zone as everyone else;
- post a one-hour hunt notice on the noticeboard;
- compete in monthly seasons whose winners, Masterwork finds and record holders go into the Hall of Fame.

**Settings.** A gear in the window's title bar opens the Settings page, where you can change the smallest named-set
size, switch the community off, hide your card and hide the minimap button. Each change takes effect at once, and the
same settings can still be changed from chat.

For how it's built, see [architecture.md](architecture.md).
<!-- SUMMARY:current-state:END -->

---

## What's in Progress

<!-- SUMMARY:in-progress:START -->
### Retail support (in design)

The Codex is being extended to Retail WoW in two releases: first the solo features (sets, Album, grades, Card and the
other pages), then the community. In both games, Blizzard's own transmog sets join the sets built from Global Alt
Helper's item scan (ADR-021).

PRD-001 (Collector's Codex) and PRD-002 (Settings page) were completed on
2026-12-24; what they built is described above. Two in-game checks are still open:

- The two-player paths: a second Codex user receiving cards, records, notices, standings and finds, and being told a
  card is hidden after it's hidden from the Settings page.
- A `/reload` look over every page after the shared-helper refactor.
<!-- SUMMARY:in-progress:END -->

---

## Further Reading

- [Architecture](architecture.md) — Technical reference: architecture, subsystems, feature inventory, and ADR index.
- [ADRs](adr/) — Architectural decision records: the why behind key technical choices.
- [PRDs](prd/) — Product requirement documents: the history of what was planned and why.
