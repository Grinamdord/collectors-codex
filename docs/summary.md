# Collector's Codex — Project Summary

## Vision

Collecting appearances on WoW: Forever is a long and mostly solitary grind. AllTheThings tells you what's missing and Global Alt Helper tells you which alt holds what, but neither makes collecting fun to look at or gives you a reason to talk to the people farming the same zone.

Collector's Codex adds the missing game layer for transmog collectors who already use those two addons. Every set piece you obtain gets a grade from Battered to Pristine, with a rare Masterwork roll. Sets fill an album with Bronze to Masterwork editions, and your whole account shows on one Collector's Card. Grades are worked out from fixed inputs, so anyone can recompute them.

The Codex is also social without a guild or a server. Codex users on the same realm find each other and share cards, realm records, hunt notices and monthly season standings. Everyone gets the same Daily Commission and hot zone, so there's always something to chase together.

It started big on purpose: the first version has all of it, to be cut back once it's been played with.

---

## Current State

<!-- SUMMARY:current-state:START -->
The Codex runs on both WoW: Forever and Retail (version 0.5.1), with the same pages in each, apart
from the card game, which is for Forever only. It has been tested in
game by one person; the parts that need a second Codex user have so far been tested only with simulated players. A few Retail
details are also still to be seen in game, listed under What's in Progress.

**Sets and the album.** Sets come from two places. The Codex groups your items the same way Global Alt Helper's Sets page
does: the game's own item sets plus groups of at least three alike-named pieces (the size is a setting). It also adds
Blizzard's transmog sets where the game has them, which today means Retail. When one of Blizzard's sets has
all the looks of a scanned set, only Blizzard's is shown.

The Album shows one card per set with its progress, grade and edition, with filters for armour type, level and
progress, a search, and sorting. Levels run to the game's maximum, and on Retail you can also filter by expansion.
Clicking a set opens its own page, with your character wearing it. The Wardrobe lets you flip through sets on your
character quickly. A small popup shows which sets moved forward whenever you learn a new look.

**Grades.** Every set piece you obtain (from a drop, quest, crafting or a vendor) gets a grade from 0 to 100 with a
name from Battered to Pristine, and about one in a hundred is a Masterwork. A later copy can only improve it, and
vendor buys are capped lower. Everything you had already collected gets a one-time free roll, once Global
Alt Helper has finished its first item scan. Rare and boss drops also get a luck verdict, and item tooltips show the
grade and luck.

**The Collector's Card.** The window opens on your card: a rank and title from your collection, your alts, your best
finished sets with their grades and editions, your daily streak, today's Commission and your season standing. You can
paste a plain-text summary into chat.

**Here and the Roster.** The Here page follows your zone and lists the unfinished sets you can work on there, where
each missing piece comes from, and which alts to bring. On Retail, where zones scale, its world drops follow your
character's level. The Roster lists your alts.

**The community.** Codex users on the same realm find each other automatically. On Retail that includes connected
realms, names show their realm, and each realm group keeps its own records, seasons and streak. You can:
- view another user's card by right-clicking them or with `/codex card`;
- see realm records (the best grade per set, with holder and date), which newcomers receive in a sync;
- chase the same Daily Commission and two-hour hot zone as everyone else on your realm (Retail has its own list of
  92 zones from all expansions);
- post a one-hour hunt notice on the noticeboard;
- compete in monthly seasons whose winners, Masterwork finds and record holders go into the Hall of Fame.

**The card game (Forever only).** Every finished set of five or more items gives a card with a painted person, shown in a window of
its own the moment you finish the set. On the Cards
tab you play Card Grid with them, on a 3 by 3 board, against NPCs you find in the world. A set's level, armour type and
edition decide how strong its card is and how it plays.

To find opponents, target an NPC and ask. Some play, some give a hint about who does, and the famous ones want you to win
against somebody else first. Once found, an opponent can be played again from anywhere. Beating one wins their own character
card with a special ability, and some enemies drop theirs the first time you defeat them. There are 52 character cards, for
levels 1 to 60. A practice match can be played anywhere without a target; it gives no card and isn't counted. The paintings are made with AI.

**Settings.** A gear in the window's title bar opens the Settings page, where you can change the smallest named-set
size, switch the community off, hide your card, hide the minimap button and, on Forever, turn off the card messages. Each change takes effect at once, and the
same settings can still be changed from chat.

For how it's built, see [architecture.md](architecture.md).
<!-- SUMMARY:current-state:END -->

---

## What's in Progress

<!-- SUMMARY:in-progress:START -->
Nothing is being built right now.

Some in-game checks are still open:

- The two-player paths, on Forever and Retail: a second Codex user receiving cards, records, notices, standings and
  finds, and being told a card is hidden after it's hidden from the Settings page.
- On Retail: a newly obtained piece being graded with its popup, the Here page in an old zone and after a level-up, and
  how long the set list takes to build.
- On Forever: the card game's opponents for levels 51 to 60, including where High Overlord Saurfang stands, and the first
  defeat of several enemies who drop a card.
- On Forever: a `/reload` look over every page after the shared-helper refactor.
<!-- SUMMARY:in-progress:END -->

---

## Further Reading

- [Architecture](architecture.md) — Technical reference: architecture, subsystems, feature inventory, and ADR index.
- [ADRs](adr/) — Architectural decision records: the why behind key technical choices.
- [PRDs](prd/) — Product requirement documents: the history of what was planned and why.
