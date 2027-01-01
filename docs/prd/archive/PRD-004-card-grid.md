# PRD-004: Card Grid, a card game with the people who wear your sets

**Status:** Complete
**Completed:** 2026-12-31
**Docs Updated:** 2026-12-31
**Date:** 2026-12-30
**Author:** Synthesized from design session with the project owner

---

## Problem Statement

Finishing a set is the end of it. The set gets an edition and a place on the Collector's Card, and then there is nothing
to do with it. The owner enjoys collecting and working a list to 100%, and doesn't want yet more things to collect.
What's missing is something to do with the sets already finished.

Item sets also aren't exciting to look at as cards: a set is a list of clothes. And the grade, the thing the Codex has
players chasing, has no use beyond its own number.

## Solution

A card game inside the Codex, on a new **Cards** tab.

- **Every finished set of five or more items gives one card: a person who wears that set.** Smaller sets
  give none. The card shows a painting of that person, with a role ("The Pig Herder") and one short line. Finishing a set is the only way to get a set card, so the game adds
  nothing new to collect.
- **The cards play Card Grid**, the best rated of four prototypes (4/5). Two players take turns placing five cards
  each on a 3 by 3 board. A card has a number on each side and flips a neighbour whose touching side is lower.
- **Grades matter.** A better edition raises numbers on the card and never makes it cost more, so regrading a set you
  have makes its card stronger.
- **You play against NPCs.** Some of the world's NPCs play cards and some don't. You target one and ask; one who doesn't
  play may hint at who does. Once found, an opponent can be replayed from the Cards tab anywhere.
- **Beating an NPC gives you that NPC's own character card**, with a special ability. It isn't a set card, and a hand
  can hold only one.

## User Stories

### Cards

1. As a collector, I want every set of five or more items that I finish to give me a card, so that finished sets are useful.
2. As a collector, I want set cards to come only from sets I have finished, so that my cards show what I really collected.
3. As a collector, I want the sets I had already finished to give me cards the first time I open the tab, so that I
   don't start from nothing.
4. As a collector, I want each card to show a person wearing the set, so that the card is worth looking at.
5. As a collector, I want each person to have a role and a short line, so that they feel like a character.
6. As a collector, I want people of different races, so that my cards don't all look like my own character.
7. As a collector, I want the same set to always show the same person, so that I get to know my cards.
8. As a collector, I want a set without a written person to still get a fitting role, so that no finished set of
   five or more items is without a card.
9. As a collector, I want each person painted in a scene of their own, as on a trading card, so that every card is
   unique. Low-level people look plain, with no magic; pictures get grander with the set's level.
10. As a collector, I want the border to show the set's edition, so that a Masterwork card stands out.
11. As a player, I want to point at a card on the board and see the whole card, with its printed numbers, its numbers
    now and why they differ, so that I always know what a card does.
12. As a collector, I want to click a card to open its set's page, so that I can see the pieces and grades behind it.
13. As a collector, I want to filter my cards by armour type and sort them by cost, edition or name, so that I can find
    one quickly.
14. As a collector, I want to see which sets are closest to giving me a card, so that I know what to finish next.
15. As a player, I want a message when finishing a set gives me a new card, so that I notice it.

### Grades

16. As a collector, I want a Silver, Gold or Masterwork set to have higher numbers than a Bronze one, so that chasing
    grades pays off in the game.
17. As a collector, I want the raised numbers marked on the card, so that I can see what the edition gave me.
18. As a collector, I want a better edition to never raise the card's cost, so that a better grade is always good.
19. As a collector, I want a card's numbers to change by themselves when its set's edition changes, so that I don't
    have to do anything.

### Playing

20. As a player, I want to choose five cards within a point budget, so that high-level cards don't win by themselves.
21. As a player, I want the game to suggest a hand, so that I can start quickly.
22. As a player, I want my last hand remembered, so that I can play again at once.
23. As a player, I want to see the zone's rule and marked tiles before I choose, so that I can plan my hand.
24. As a player, I want low-level cards to be good enough in some games, so that my early sets stay useful.
25. As a player, I want each armour type to play differently, so that the mix of my hand matters.
26. As a player, I want to place a card by clicking it and then a tile, so that playing is simple.
27. As a player, I want to see what a card would flip before I place it, so that I can learn the rules by playing.
28. As a player, I want tile and neighbour effects shown in the numbers on the board, so that I don't have to add them up.
29. As a player, I want a short log of what happened, so that I can follow the opponent's turn.
30. As a player, I want a 5-5 result settled by sudden death, so that most games have a winner.
31. As a player, I want a short rules page, so that I can look something up.
32. As a player, I want to give up a game, so that I'm never stuck in one.
33. As a player, I want the game to close by itself when combat starts and still be there afterwards, so that a mob
    doesn't cost me the match.
34. As a player, I want the opponent to think without freezing my game, so that I can play cards anywhere.

### NPCs

35. As a player, I want to target an NPC and ask if they play cards, so that I find opponents by exploring.
36. As a player, I want an NPC who plays to answer in character and offer a game, so that it feels part of the world.
37. As a player, I want some NPCs who don't play to hint at who does, so that I have a trail to follow.
38. As a player, I want any other NPC to give a short "no", so that asking always gets an answer.
39. As a player, I want found opponents listed on the Cards tab, so that I can replay them anywhere.
40. As a player, I want opponents I haven't found to stay hidden, so that finding them is a surprise.
41. As a player, I want hints I have been given kept on the Cards tab, so that I don't have to remember them.
42. As a player, I want opponents for both factions, so that my side always has someone to play.
43. As a player, I want the first opponents beatable with level 1-10 sets, so that a new player can win.
44. As a player, I want later opponents to be harder, so that finishing more sets is worth it.
45. As a player, I want each opponent to have a playing style, so that they don't all feel the same.
46. As a player, I want to win an opponent's own character card the first time I beat them, so that winning means
    something.
46a. As a player, I want an enemy like Hogger to drop his card the first time I defeat him, so that fighting wins
    cards too.
47. As a player, I want a character card to have a special ability, so that it plays differently from a set card.
48. As a player, I want only one character card per hand, so that my sets stay the heart of the game.
49. As a player, I want my wins and losses against each opponent kept, so that I can see who I still have to beat.
50. As a player with alts, I want cards, found opponents and wins shared by my whole account, so that it doesn't matter
    who I'm playing.

### New players and other players

51. As a player with fewer than five cards, I want to be told how many more I need and which are closest, so
    that I know how to start.
52. As a Codex user who doesn't want the game, I want to ignore the Cards tab without messages from it, so that it
    doesn't get in my way. A setting turns its messages off.
53. As a Retail player, I want the Codex to keep working as before, so that a Forever-only feature doesn't break it.

### Owner and maintainer

54. As the owner, I want to add a person or an NPC by adding one entry to a list, so that writing more is easy.
55. As the owner, I want the tests to fail on an entry with a missing or bad field, so that a mistake doesn't reach
    players.
56. As the owner, I want the rules tested without the game, so that I can change a number and trust the rest.
57. As the owner, I want to measure how often each opponent is beaten, so that I can keep the difficulty fair.
58. As the owner, I want every new game API checked against the 12.x restrictions, so that nothing touches a secret value.

## Implementation Decisions

### Where it lives

- Inside Collector's Codex, not as an addon of its own. The set list, grades and window are already there.
- The game has its own files and its own table in the saved data. No other module depends on it, so it could still be
  split out later.
- **Forever only at first.** On Retail the Cards tab isn't shown. The NPCs, zones and people are written for Forever,
  and Retail has thousands of sets.

### Terms

| Term | Meaning |
|---|---|
| Set card | The card for a finished set of five or more items. It shows a person wearing the set. |
| Person | The race, role, line and scene shown on a set card. |
| Character card | An NPC's own card, won by beating them. Not a set card. |
| Opponent | An NPC who plays Card Grid. |
| Cost | The points a card takes from a hand's budget. |

These go into the glossary when the first issue that uses them is done.

### People (new module)

- Input: a set. Output: its person (race, role, line, scene).
- Written people are kept in one list by set key, each with a painting. The first version has the owner's 25 finished
  sets of five or more items; they're written and painted.
- Any other set gets a shared person and painting for its armour type and level group, picked by a fixed hash of its set
  key; about 30 are needed. The same set gives the same person on every client. The card keeps the set's own name.
- **A fair mix** of races, and of men and women.
- People have roles, never personal names, because the repository is public and character names mustn't appear in it.

### Pictures

- Every person and opponent has a painting, not a game model (owner, 2026-12-30: "generate something unique"). They're
  made with an image model in one style, and the addon's page says so.
- Addons can't download anything, so paintings are stored in the addon as JPEG, about 70 KB each at 512 by 512. The game
  loads one only when a card shows it. That JPEG works in Forever is checked by the first issue.
- Only the painting is a stored picture for each card. The game draws the frame, numbers and text over it, because
  numbers change and names differ. The frame's colour shows the edition, the body's colour the armour type.
- On the board a card is a square crop with its four numbers. Gold numbers are raised by the board now, red ones lowered.
- How grand a picture looks follows the set's level (1-10 plain and no magic, up to 51-60 as grand as it gets), never its
  edition.
- Painting costs about 5 cents a picture. The owner's budget is 5 dollars a month, as needed.
- An NPC's character card shows a painting of that NPC, in the same style as the set cards but with its own frame. How
  grand it looks follows the opponent's level.

### Card rules (new module, no game calls)

- Works on plain tables, as in the prototype: a match state in, a move, and a new state plus what flipped.
- **Cost:** 1 point per 10 levels of the set, rounded up (1 to 6). A hand is five cards within a budget of 15.
- **Numbers:** the four sides come from cost, armour type and a fixed hash of the set key. The edition is then added on
  top. Changed from the prototype in #54:

  ```
  total  = 15, 16, 18, 19, 21, 23 for cost 1 to 6
  shape  = cloth  { 2, 1, 1, 1 }      leather { 3, 5, 3, 5 }
           mail   { 1, 1, 1, 1 }      plate   { 1, 1, 2, 1 }     (hash may turn it one step)
  sides  = the total shared out by the shape, always adding up to exactly the total
  then up to two points moved from one side to another, picked by the hash (each side stays 1 to 10)
  then +1 on the strongest sides:  Bronze 0 sides, Silver 1, Gold 2, Masterwork all 4   (not capped at 10)
  ```

- **Why the total is fixed** (owner, 2026-12-30): the prototype rounded each side by itself, which made cost 2 no better
  than cost 1 and let two cards of one cost differ by several points.
- **Why the edition is separate** (owner, 2026-12-30): in the first version the edition was mixed into the total before
  rounding, so a better grade often changed no number at all.
- **Item quality isn't used.** Epics are mostly high level, and level already counts.
- **Armour types:**
  - Cloth: cards it flips then try to flip their own neighbours.
  - Leather: also wins against equal numbers when placed.
  - Mail: +1 to every side next to another of your cards.
  - Plate: shrugs off the first flip.
- **Board:** a zone with one rule and three marked tiles. A card gets +1 to every side on a tile of its own armour type
  and -1 on another marked tile. Character cards aren't affected. The armour rules and marked tiles were built with the
  first match (#57, owner, 2026-12-30), because every card already prints its armour rule.
- **End:** most cards wins, counting the one left in hand. At 5-5 there is sudden death: a new board, each side playing
  the cards it holds. After two of those, the cheaper hand wins.
- All flips in one step compare numbers from before any of them, so the order never matters.

### Opponent (new module, no game calls)

- Picks a legal hand for an NPC and chooses moves. An easy opponent looks at its own move only; a hard one also looks
  at replies, and to the end when few tiles are left.
- An opponent's hand can use people from any set, whether or not the player has it. That never gives the player a card.
- Each opponent has a budget, a preferred armour type and its own character card in the hand.
- The search spreads its work over several frames, by time spent, as the set build does (ADR-024).

### NPC list and finder (new module)

- One list of NPCs. Each entry has an NPC number, zone, faction and lines, and either a playing style with a character
  card, or a hint.
- The player targets an NPC and asks, with a button or menu line and a chat command. The NPC is recognised by its
  number, never by its name, so it works in every language.
- The NPC number comes from the target's ID. That can be a secret value in some places on 12.x, so the finder checks for
  that and says it can't tell who this is.
- An NPC that isn't in the list gets a short "no".
- Asking doesn't work in combat. Enemies aren't asked; they drop their card.
- **How many opponents** (owner, 2026-12-30): one for every ten sets of five or more items in a level group, rounded to an
  even number, 52 in all. Each group has famous faces for both factions; the rest are lesser-known NPCs. Each faction can
  meet 32: its own 20 and the 12 neutral ones.

  | Levels | Sets | Opponents | Famous, Alliance | Famous, Horde | Lesser: Alliance, Horde, neutral |
  |---|---|---|---|---|---|
  | 1-10 | 86 | 8 | Topper McNabb | Gamon | 3, 3, 0 |
  | 11-20 | 49 | 4 | Mathias Shaw | Mankrik | 1, 1, 0 |
  | 21-30 | 59 | 6 | Magni Bronzebeard | Cairne Bloodhoof | 1, 1, 2 |
  | 31-40 | 59 | 6 | Jaina Proudmoore | Rexxar | 1, 1, 2 |
  | 41-50 | 88 | 8 | Falstad Wildhammer | Vol'jin | 2, 2, 2 |
  | 51-60 | 197 | 20 | Bolvar Fordragon, Tyrande Whisperwind | Thrall, Sylvanas Windrunner | 5, 5, 6 |

- Famous names are proposals, from memory. Each NPC must be found in Forever, and asked by targeting, before it is painted.
- **Challenges and drops** (owner, 2026-12-30): about a third, 16 of the 52, are enemies who drop their card; the other 36
  are asked and beaten at cards. Each level group has at least two drops, and both factions have some near home.
  - Hogger is a drop, not a challenge. Topper McNabb takes the Alliance's famous place for levels 1-10 (proposal).
  - Proposed: Hogger and Zalazane (1-10), Edwin VanCleef and Taragaman the Hungerer (11-20), Stitches and Archmage Arugal
    (21-30). Drops take lesser-known places in the table, so its shares change once the names are chosen.
  - The card always comes with the first defeat, never by chance, and only once. A drop can't be replayed at cards.
  - It isn't an item in the loot window: the Codex notices the defeat and shows the card in its own window.
  - Few are in dungeons and none in raids in the first version.
  - Hints may lead to an enemy as well as to a player of cards.
  - The defeat is noticed by the game's message about a kill or by looting the body, whichever comes first (ADR-037).
- A famous opponent plays only after the player has beaten a lesser-known one from the same level group.
- The prototype has eight opponents and seven NPCs with hints. Their places are written from memory and must be
  checked in game.

### Cards pages

- **Cards tab:** the player's cards, opponents found and hints given.
- **Hand page:** the opponent, the zone's rule and tiles, the player's cards and the points left.
- **Match page:** the board, both hands, the log and the result.
- Only the Cards tab is in the tab row; the others are tabless pages, like the set page (ADR-005).
- With fewer than five cards, the tab shows how many are missing and the sets closest to finished.
- The pages hold no rules; they show a state and pass moves on.

### Saved data

- One new account-wide table for the game: opponents found, hints given, wins and losses per opponent, character cards
  won, the last hand, and a match in progress.
- Set cards are never saved. They're worked out from the finished sets each time, so the "only finished sets" rule can't
  be broken by old data.

### 12.x restrictions

- No combat log. Targets' IDs are checked for secret values before use. Nothing the game does is automated: the
  addon only reads the target and draws its own windows.

## Issues

| Status | # | Issue | Description | Blocked by |
|--------|---|-------|-------------|------------|
| ✅ | 001 | [#0053](https://github.com/Grinamdord/collectors-codex/issues/53) | Cards tab shows my finished sets as painted cards | — |
| ✅ | 002 | [#0054](https://github.com/Grinamdord/collectors-codex/issues/54) | Card numbers from level, armour and edition, with sorting and filters | [#53](https://github.com/Grinamdord/collectors-codex/issues/53) |
| ✅ | 003 | [#0055](https://github.com/Grinamdord/collectors-codex/issues/55) | Shared people and paintings for all other sets | [#53](https://github.com/Grinamdord/collectors-codex/issues/53) |
| ✅ | 004 | [#0056](https://github.com/Grinamdord/collectors-codex/issues/56) | New card message, closest sets, and a setting to silence it | [#53](https://github.com/Grinamdord/collectors-codex/issues/53) |
| ✅ | 005 | [#0057](https://github.com/Grinamdord/collectors-codex/issues/57) | Play a whole match against one easy opponent | [#54](https://github.com/Grinamdord/collectors-codex/issues/54) |
| ✅ | 006 | [#0058](https://github.com/Grinamdord/collectors-codex/issues/58) | Zone rules, sudden death and a rules page (the armour rules and marked tiles came with #57) | [#57](https://github.com/Grinamdord/collectors-codex/issues/57) |
| ✅ | 007 | [#0059](https://github.com/Grinamdord/collectors-codex/issues/59) | Harder opponents that don't slow the game, and a win-rate check | [#58](https://github.com/Grinamdord/collectors-codex/issues/58) |
| ✅ | 008 | [#0060](https://github.com/Grinamdord/collectors-codex/issues/60) | Choose a hand within the budget | [#58](https://github.com/Grinamdord/collectors-codex/issues/58) |
| ✅ | 009 | [#0061](https://github.com/Grinamdord/collectors-codex/issues/61) | Matches survive combat and reloads, and wins are kept | [#57](https://github.com/Grinamdord/collectors-codex/issues/57) |
| ✅ | 010 | [#0062](https://github.com/Grinamdord/collectors-codex/issues/62) | Ask an NPC to play, get hints, and replay the ones you found | [#59](https://github.com/Grinamdord/collectors-codex/issues/59), [#61](https://github.com/Grinamdord/collectors-codex/issues/61) |
| ✅ | 011 | [#0063](https://github.com/Grinamdord/collectors-codex/issues/63) | Win an opponent's character card | [#60](https://github.com/Grinamdord/collectors-codex/issues/60), [#62](https://github.com/Grinamdord/collectors-codex/issues/62) |
| ✅ | 012 | [#0064](https://github.com/Grinamdord/collectors-codex/issues/64) | Enemies drop their card, starting with Hogger | [#63](https://github.com/Grinamdord/collectors-codex/issues/63) |
| ✅ | 013 | [#0065](https://github.com/Grinamdord/collectors-codex/issues/65) | The eight opponents for levels 1-10 | [#64](https://github.com/Grinamdord/collectors-codex/issues/64) |
| ✅ | 014 | [#0066](https://github.com/Grinamdord/collectors-codex/issues/66) | First release of the card game | [#55](https://github.com/Grinamdord/collectors-codex/issues/55), [#56](https://github.com/Grinamdord/collectors-codex/issues/56), [#65](https://github.com/Grinamdord/collectors-codex/issues/65) |
| ✅ | 015 | [#0067](https://github.com/Grinamdord/collectors-codex/issues/67) | Opponents for levels 11-30 | [#66](https://github.com/Grinamdord/collectors-codex/issues/66) |
| ✅ | 016 | [#0068](https://github.com/Grinamdord/collectors-codex/issues/68) | Opponents for levels 31-50 | [#66](https://github.com/Grinamdord/collectors-codex/issues/66) |
| ✅ | 017 | [#0069](https://github.com/Grinamdord/collectors-codex/issues/69) | Opponents for levels 51-60 | [#66](https://github.com/Grinamdord/collectors-codex/issues/66) |
| ✅ | 018 | [#0070](https://github.com/Grinamdord/collectors-codex/issues/70) | [P2] The win-rate measurement lets the player start every match — win-rates.lua | — |
| ✅ | 019 | [#0071](https://github.com/Grinamdord/collectors-codex/issues/71) | [P2] Whole-match and hard-opponent tests use only 6 of the 19 zones — test-cardmatch.lua | — |
| ✅ | 020 | [#0072](https://github.com/Grinamdord/collectors-codex/issues/72) | [P2] The test run does everything one after another — run-all.js | — |
| ✅ | 021 | [#0073](https://github.com/Grinamdord/collectors-codex/issues/73) | [P2] The low/high cost zone rule is written twice — CardMatch.lua | — |

---

## Related Open Issues

None. `docs/issues/` has no open issue files, and GitHub has no open issues.

## Issue Consolidation Notes

- None to merge.
- `incident-009` (open) records why winning must not give set cards. This PRD follows it: a win gives a character card.

## Testing Decisions

- **What a good test is:** it calls a module's public functions with plain tables and a faked game, and checks what
  comes back, never the internal state. This is how the existing suite works.
- **All five parts get tests** (owner's choice):
  - **People:** the same set always gives the same person; every finished set of five or more items gets one, and one
    of four items gets none; every written entry is
    complete; every painting named exists.
  - **Card rules:** flips, chains, equal numbers, plate's guard, marked tiles, zone rules, sudden death and the budget;
    each edition raises exactly 0, 1, 2 or 4 sides and never the cost; one check per character ability.
  - **Opponent:** always a legal hand within budget and a legal move; a hard opponent takes a win that is there; the
    spread-out search gives the same move as an unbroken one.
  - **NPC list and finder:** players, hinting NPCs and everyone else get the right answer; a secret or missing ID is
    handled; every hint leads to an NPC who plays; each faction has opponents.
  - **Cards pages:** stand-in frames, as for the set page and Wardrobe: the right cards are listed, only one character
    card fits in a hand, and a match can be played to its end.
- **Prior art:** `tests/lua/test-setpage.lua` and `test-wardrobe.lua` (stand-in models), `test-grades.lua` (fixed
  hashes), `test-setbuild.lua` (work spread over frames), and the prototype's own rule checks and simulators.
- **Difficulty:** a simulator, run by hand and not in the test suite, reports how often each opponent is beaten.
- **In game, not in tests:** how the cards look, and the NPCs' places and numbers.

## Out of Scope

- **A longer story for each person.** Wanted later, "not at first". It would open from the card.
- Playing against other Codex users. The rules and state are kept small enough to send later, but nothing is sent now.
- Retail.
- Card packs, trading, buying, or any way to get a set card other than finishing the set.
- Written people for all 538 sets. The rest share people.
- The other three prototypes (Three Fronts, Mana Duel, Auto-battle).
- Chapters and a "what's next" list, discussed on 2026-12-29. They would be a PRD of their own.
- A painting of its own for every one of the 538 sets. More can be added in later updates.

## Further Notes

- **Prototypes:** `prototypes/card-games/` (rules, opponents, simulators) and `prototypes/card-gallery/` (the in-game
  preview, `/cardpreview`). Neither ships.
- **Difficulty so far.** From the simulator with the owner's 27 finished sets (25 now that sets under five items give no card), before and after the edition change. Each
  figure comes from 29 to 263 games, so they're rough:

  | Opponent | Budget | Wins before | Wins after |
  |---|---|---|---|
  | William Pestle | 5 | 100% | 100% |
  | Hogger | 6 | 26% | 38% |
  | Gryan Stoutmantle | 8 | 43% | 65% |
  | Mankrik | 9 | 28% | 47% |
  | Gazlowe | 8 | 13% | 17% |
  | Umi Rumplesnicker | 12 | 19% | 41% |
  | Hemet Nesingwary | 11 | 29% | 37% |
  | Ragged John | 14 | 18% | 16% |

  The prototype makes up its grades, so real grades will move these. Gazlowe is too hard for his place in the order, and
  there is a big step between Pestle and Hogger.
- **Edition strength.** With the same five sets on both sides, against Bronze: Silver wins about 57% (was 59%), Gold 77%
  (was 68%) and Masterwork 91% (was 83%). A Masterwork hand of level 1-10 sets beats a 15-point Bronze hand 69% of the
  time (was 47%). That's strong, but such a hand needs five Masterwork sets. To be checked again with real grades.
  With #54's fixed totals: Silver 53%, Gold 74%, Masterwork 91%. Cost 2 hands beat cost 1 hands 59% of the time (29% with
  the prototype's formula). The opponents' table above still uses the prototype's formula; #57 on should measure it again.
- **Other card game addons exist** (WarDeck, ForeverCards, ForeverTCG and others) and seem to have few users. This one
  differs in that the cards are the player's own finished sets, worn by people.
- **Provisional choices** (made in design, not asked):
  - Forever only at first;
  - at least five cards are needed to play;
  - sets that share all their looks each still give a card, with a different person;
  - giving up counts as a loss;
  - the tab is called "Cards" and the game "Card Grid".
- **ADR candidates:** set cards are worked out and never saved; the edition is a bonus on top of the numbers; people
  are paintings stored with the addon; NPCs are recognised by number.
- **Order of work:** cards and
  people first, then rules and opponent, then a match against one NPC, then asking around and character cards.

---

## ADR References

* ADR-029: Set cards are worked out from finished sets of five or more items, and never saved (`docs/adr/ADR-029-set-cards-are-worked-out-and-never-saved.md`)
* ADR-030: A card is stored pictures in layers, with the text drawn by the game (`docs/adr/ADR-030-cards-are-layers-of-stored-pictures-with-game-text.md`)
* ADR-031: A card's four numbers add up to a fixed total for its cost (`docs/adr/ADR-031-a-cards-numbers-add-up-to-a-fixed-total-for-its-cost.md`)
* ADR-032: The match rules are one module without game calls (`docs/adr/ADR-032-the-match-rules-are-one-module-without-game-calls.md`)
* ADR-033: A saved match is its start and its moves (`docs/adr/ADR-033-a-saved-match-is-its-start-and-its-moves.md`)
* ADR-034: A hard opponent searches replies over frames, and stops when the match is closed (`docs/adr/ADR-034-a-hard-opponent-searches-replies-and-stops-when-the-match-is-closed.md`)
* ADR-035: The card game's NPCs are one list, known by number and asked by targeting (`docs/adr/ADR-035-npcs-are-one-list-known-by-number-and-asked-by-targeting.md`)
* ADR-036: A character card has a key but no set, and only whose card was won is saved (`docs/adr/ADR-036-a-character-card-has-a-key-but-no-set-and-only-its-owner-is-saved.md`)
* ADR-037: A defeat is noticed by the kill message, or by looting the body (`docs/adr/ADR-037-a-defeat-is-noticed-by-the-kill-message-or-by-looting-the-body.md`)
* ADR-038: A famous opponent waits for a win in the group, and cities borrow a board (`docs/adr/ADR-038-a-famous-opponent-waits-for-a-win-in-the-group-and-cities-borrow-a-board.md`)
* ADR-039: Most sets share a painted person, chosen by a hash of the set (`docs/adr/ADR-039-most-sets-share-a-painted-person-chosen-by-a-hash-of-the-set.md`)
