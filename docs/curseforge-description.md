# Collector's Codex

**Turn transmog collecting into a game: graded set pieces, an album of set cards, a Collector's Card to show off, and a realm-wide community of collectors. For WoW: Forever and Retail.**

> **Needs AllTheThings and Global Alt Helper.** CurseForge installs both with this addon. Before your first sets appear, open Global Alt Helper once and type `/gah scanitems` (or press **Scan items** in its window): the Codex builds its sets from that scan.

> **On Retail, update Global Alt Helper to 0.5.4 or newer before you scan.** A full Retail scan with an older version makes Global Alt Helper's saved file too big for the game to load, and its saved data is lost.

> **Beta.** Retail support is new, and its community is newer still. The features between players (viewing cards, realm records, the noticeboard, seasons) have been tested in automated tests, but not yet with many players on a live realm in either game. Please report anything odd on GitHub.

> Unofficial companion addon. It isn't made by or affiliated with the AllTheThings team. It only reads AllTheThings' and Global Alt Helper's data and never changes it.

## What you get

### Sets and the Album

- **Your appearances grouped into sets**: the game's own item sets, plus groups of at least three alike-named pieces (the size is a setting).
- **On Retail, the sets from the Collections window's Sets tab too**, with each variant (Normal, Heroic, Mythic and so on) as its own set. A set that both sources have is listed once.
- **An Album of set cards** with progress, grade and edition for every set, grouped by level, with filters for armour type, level and progress (and expansion on Retail), a search box and sorting.
- **A page for each set**, with your character wearing it, and a **Wardrobe** for flipping through sets on your character one click at a time.
- **A popup** whenever a newly learned look moves a set forward.
- Counting follows AllTheThings: in its Unique mode, items that share a look count once.

### Grades

- **Every set piece you obtain gets a grade** from 0 to 100, from Battered through Worn, Sturdy, Fine and Superb to Pristine, whether it came from a drop, a quest, crafting or a vendor. About one in a hundred is a **Masterwork**.
- A later copy of the same piece can only improve its grade. Vendor buys are capped lower.
- **A one-time free roll** grades everything you had already collected when you install the Codex.
- Finished sets earn an **edition** from their average grade: Bronze, Silver, Gold or Masterwork.
- **Luck verdicts** for rare and boss drops (lucky, about as expected, or unlucky), and item tooltips show the grade and luck.

### The Collector's Card

The window opens on your card: a rank and title earned from your collection, your alts, and your best finished sets with their grades and editions. It also shows your daily streak, today's Commission and your season standing. You can paste a short summary of it into chat.

### Here and the Roster

- **Here** follows your zone and lists the unfinished sets you can work on there, where each missing piece comes from, and which of your alts can wear it. World drops follow the zone's levels on WoW: Forever and your character's level on Retail.
- **The Roster** lists your characters with level, class and armour type.

### The community

Codex users on the same realm find each other automatically. On Retail, a group of connected realms counts as one realm, and each realm has its own records, seasons, notices and streak. You can:

- **view another collector's card** by right-clicking them or with `/codex card` and their name;
- see **realm records**: the best grade for every set, with its holder and date. Newcomers receive them automatically;
- chase the same **Daily Commission** and **two-hour hot zone** as everyone else on the realm, and keep a daily streak. On Retail the zones come from every expansion, from Classic to Midnight;
- post a one-hour **hunt notice** on the noticeboard to find farming company;
- compete in **monthly seasons**, whose winners, Masterwork finds and record holders go into the **Hall of Fame**.

The community can be switched off, and your card can be hidden.

### Settings

A gear in the window's title bar opens the Settings page: the smallest named-set size, the minimap button, the community switch and hiding your card. Each change takes effect at once.

## In game

- **Minimap button** or the AddOns menu: open the Codex.
- `/codex`: open or close the window.
- `/codex setsize N`: the fewest pieces a named set needs (2 to 10; default 3).
- `/codex minimap`: hide or show the minimap button.
- `/codex today`: today's Commission, the hot zone and your streak.
- `/codex card First Last` (WoW: Forever) or `/codex card Name-Realm` (Retail): view another Codex user's card.
- `/codex post <text>` and `/codex unpost`: put up or take down a hunt notice for your zone.
- `/codex records`: how many realm records you hold and know of.
- `/codex community`: turn the community features on or off.
- `/codex hidecard`: hide or show your card to other players.

**After installing or updating, restart the game fully.** A `/reload` doesn't load new addon files.

## How it works

- Grades are worked out from fixed inputs (your account's random ID, the item, its source and the time), so anyone can recompute one. The combat log is never used: pieces are noticed from the game's own loot lines, quest rewards and vendor purchases.
- Players are found through a public chat channel's member list, and everything else is sent by addon whisper, at most one message every 1.5 seconds, never in combat or in instances. Turning the community off sends nothing at all.
- The Daily Commission and hot zone are worked out from the realm's date (and, on Retail, the realm itself), so every player on a realm sees the same picks without any messages. Zones are matched by their English names, so a Commission can only be completed on an English game client.
- Everything is saved in the addon's own saved data. Nothing leaves the game.

## Supported versions

- **WoW: Forever**: everything.
- **Retail**: everything, with the community kept separately for each realm or connected-realm group.

Other versions of the game aren't supported.

## Credits

- [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things), which says which appearances you've collected.
- [Global Alt Helper](https://www.curseforge.com/wow/addons/global-alt-helper), whose item scan and Sets page grouping the named sets are built from.

Author: Grinamdord · Source and issues: [github.com/Grinamdord/collectors-codex](https://github.com/Grinamdord/collectors-codex)
