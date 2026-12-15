# Issue #2: PRD-001: Check which WoW features work on Forever

**Status:** closed
**Type:** HITL
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 002
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/2

## Acceptance Criteria

- [x] How an obtained item can be told apart as loot, quest reward, crafted, or vendor buy (events available, and what they report).
- [x] Whether a "View card" entry can be added to the right-click menu on a player (chat name, target, party frame).
- [x] Whether the dressing room (try-on) works for set pieces on Forever.
- [x] Whether the addon can join a public channel, read its member list, and send addon whispers to those members.
- [x] Findings written into the PRD (Further Notes), with what to use or avoid for each.

## Parallelization

- **Batch 1** (own worktree/sub-agent; do these in order if more than one is listed): obtain-source events
- **Batch 2** (own worktree/sub-agent; do these in order if more than one is listed): right-click menu entry
- **Batch 3** (own worktree/sub-agent; do these in order if more than one is listed): dressing room try-on
- **Batch 4** (own worktree/sub-agent; do these in order if more than one is listed): public channel and addon whispers

The final criterion (writing the findings) follows all four.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-14 — Session start
Files explored: Codex Core.lua (/codex subcommands), .toc, SetPage.lua (DressUpModel), decisions.md (#20: try-on confirmed in game on Forever). Installed Forever addons, read for evidence only (no code copied): Olympus PlayerMenu.lua (Menu.ModifyMenu("MENU_UNIT_"..which) for SELF, PLAYER, PARTY, RAID_PLAYER, RAID, FRIEND = chat names, COMMUNITIES_WOW_MEMBER, CHAT_ROSTER, RECENT_ALLY; secret values error out), TheFishingLog Comm.lua/Records.lua (JoinTemporaryChannel; GetChannelDisplayInfo + C_ChatInfo.GetChannelRosterInfo for members; "Forever rejects addon sends over custom channels"; QUEST_LOOT_RECEIVED + CHAT_MSG_LOOT), social_diary (CHAT_MSG_LOOT parsed with the client's own LOOT_ITEM_* strings; GetLootSourceInfo). C_ChatInfo.SendAddonMessage used by 11 Forever addons; ENCOUNTER_LOOT_RECEIVED and UnitPopup_ShowMenu used by none.
Decisions made: (owner) try-on counted as answered by #20's in-game check, no re-test; addon whispers checked by whispering own character, plus the Fishing Log/Olympus evidence, with the two-player test moved to #10; probe lives in a new Probe.lua, removed when the issue closes.
Built: Probe.lua (throwaway; /codex probe [on|off|channel|whisper|report|clear]); logs to CollectorsCodexDB.probe.log (cap 400, counts per kind, secret values as "<secret>"). Records loot/quest/merchant/craft/transmog/blocked-action/addon/channel events while on (unknown events logged); classifies CHAT_MSG_LOOT with the client's LOOT_ITEM_* strings (loot/pushed/created); LOOT_READY slots with GetLootSourceInfo GUID kind; BuyMerchantItem hook; Menu.ModifyMenu line on 8 MENU_UNIT_* menus (shown only while on); channel test (JoinTemporaryChannel, GetChannelDisplayInfo, SetSelectedDisplayChannel, GetChannelRosterInfo count only, CHANNEL send, leave); self-whisper test with round trip. Core.lua routes "/codex probe"; .toc loads Probe.lua last. CORTEX delegation skipped (project not under ALLOWED_BASE_DIRS). Tests: test-probe 58, test-core 22; 25 of 25 with --real.
Self-review (manual; code-review skill not model-invocable): fixed ChatLocked logging "error" for an unlocked chat; added a secret-prefix guard on CHAT_MSG_ADDON (would have flooded the log). Security review: not applicable (no credentials; roster names are counted, never saved). Could not drive it in game myself.
Blockers: none. Waiting on the owner's in-game run (full client restart needed: Probe.lua is a new file).
In-game run 1 (two earlier sessions logged nothing: the probe hadn't been switched on, not a bug):
- CRAFT_SHOW/CRAFT_CLOSE unknown on Forever; ENCOUNTER_LOOT_RECEIVED known.
- Quest reward: QUEST_LOOT_RECEIVED(questID, link, count) at the same GetTime as the CHAT_MSG_LOOT "pushed" line (3 of 3); QUEST_TURNED_IN just before or after.
- Vendor buy: BuyMerchantItem hook (index, link, qty) 0.2-0.8 s before the "pushed" line, merchant open (5 of 5, incl. two quick repeat buys).
- NPC-handed items (quest-start items) are "pushed" with neither signal. The CHAT_MSG_LOOT GUID is always the player's own.
- Menu: the target frame's menu is MENU_UNIT_PLAYER (not TARGET); context gives name and unit "target", server nil.
- Not yet covered: mob loot (LOOT_READY), crafting (no TRADE_SKILL_SHOW seen, only CLOSE), chat-name/self menus, whisper test, channel test.
In-game run 2:
- Mob loot: LOOT_READY fires twice per corpse (before and after LOOT_OPENED); GetLootSourceInfo gives the Creature NPC id (3 different mobs); works with autoloot on and off; "You receive loot" = loot. A slot with a nil link is money.
- Crafting: TRADE_SKILL_SHOW fires when the window opens; each craft = UNIT_SPELLCAST_SUCCEEDED then "You create" (created) 0-140 ms later (33 of 33). TRADE_SKILL_CLOSE also fires at logout/reload with no window open, so it can't be trusted on its own.
- Menu: chat name = MENU_UNIT_FRIEND, context gives name only (server nil, unit nil); clicked fine. SELF not seen.
- Whisper and channel tests still not run.
In-game run 3:
- Channel: JoinTemporaryChannel joined; display index found; SetSelectedDisplayChannel not blocked; GetChannelRosterInfo read 1 of 1 member. Addon send over CHANNEL returned Success and CHAT_MSG_ADDON arrived via CHANNEL, contradicting The Fishing Log's "Forever rejects addon sends over custom channels" (only self-delivery seen; needs a second player). CHANNEL_COUNT_UPDATE / CHANNEL_ROSTER_UPDATE exist.
- Whisper: send Success, but the game said "No player named '<one part of the name>'": UnitName("player") returns only one part of Forever's two-part "First Last" names, so the whisper target and the self checks were wrong. Incident-005 filed (wrong-assumption).
- Fix folded in (same file, found by verification): Probe.NameCandidates (UnitName, UnitFullName, GetUnitName, own loot line name, own addon sender) and Probe.IsMe; whisper test pings each candidate ("pingN") and logs which reached; "/codex probe whisper <name>" for a typed name. Tests: test-probe 65; 25 of 25 with --real.
In-game run 4: self-whisper reached via UnitFullName and GetUnitName("player", true) (full "First Last", 263 ms); UnitName's one-part name got "No player named". Senders arrive as "First Last"; self checks now true.
Wrap-up: findings written into PRD-001 Further Notes ("12.x API checks on Forever"), plus a note on the Community transport line that #10 re-tests channel addon messages with two players. No character names written. Probe removed as agreed (Probe.lua, test-probe.lua, .toc line, /codex probe route, test-core cases, run-all mapping); addon and tests are back to HEAD's content; 23 of 23 with --real. Not covered in game, left to later issues per the PRD notes: party/raid/channel-roster menus (Olympus evidence), boss loot (ENCOUNTER_LOOT_RECEIVED), two-player delivery (#10). The owner's saved file still holds a `probe` table (local only, harmless).
