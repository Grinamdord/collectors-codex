# Issue #10: PRD-001: Find other Codex users

**Status:** closed
**Type:** AFK
**PRD:** [PRD-001](docs/prd/PRD-001-collectors-codex.md)
**PRD Issue #:** 010
**GitHub:** https://github.com/Grinamdord/collectors-codex/issues/10

## Acceptance Criteria

- [ ] The addon joins the channel and finds other Codex users on the same realm and faction.
- [x] Messages go out through one queue that never exceeds the rate limit.
- [x] Nothing is sent in combat, in instances, or during chat lockdown; secret values are ignored.
- [x] The Codex shows how many users are online.
- [x] Turning community off leaves the channel and stops all sending.
- [ ] Unit tests cover the queue rate and the message encoding (done: test-comms); two-player in-game check.

## Parallelization

None — every criterion touches an overlapping file, depends on another criterion's output, or there is only one. Work this issue sequentially.

## Working Log
<!-- address-issue appends timestamped entries here -->

### 2026-12-22 — Session start
Files explored: Core.lua (saved data, /codex), Window.lua (no footer space: pages fill to 10 px from the bottom), Minimap.lua (button tooltip), PRD-001 community transport and #2's channel/whisper API notes (JoinTemporaryChannel, GetChannelDisplayInfo + SetSelectedDisplayChannel + C_ChatInfo.GetChannelRosterInfo, SendAddonMessage WHISPER with two-part names, InChatMessagingLockdown, issecretvalue), tests/lua harness.
Decisions made (owner, 2026-12-22): channel 'CollectorsCodex' (fallbacks CollectorsCodex2, CollectorsCodex3), prefix 'CCodex'; a user counts once a whisper hello/answer confirms their Codex (anyone can /join a channel); the count shows at the left of the window's title bar (owner OK'd the title bar instead of a footer) and in the minimap tooltip; '/codex community' turns it on/off (on by default, per account); '/codex commtest' prints traffic for the two-player check.
Built: new Comms.lua (after Tracker in the .toc): Encode/Decode (kind letter + ':' fields, %-escaped ':', '%', '|', newline; nil over 255 bytes), one queue (Push drops duplicates, caps at 50; Pop at most 1 per 1.5 s), CanSend (on, not InCombatLockdown, not IsInInstance, not InChatMessagingLockdown), OnlineText/StatusText, handshake (OnRoster greets each new member once by whisper 'H:<version>'; OnMessage answers a hello once with 'A:<version>'; a hello or answer confirms the sender; leaving the channel drops them and resets their greeting; secret values, other prefixes and the own echo ignored), channel join 8 s after login with fallbacks after 5 s each, one channel hello to test custom-channel addon messages, roster reads (select the channel only if not already selected; short names completed from the GUID; skipped while the Chat Channels window is open; roster events batched into one read after 2 s; poll every 30 s), Stop/SetOn (leave, empty queue, forget users), ToggleTest. Core: db.community.on (default true), /codex community, /codex commtest. Window: title-bar online count (ns.UpdateOnline). Minimap tooltip: the count. Tests: test-comms 44 (rate: 30 queued -> at most 7 in any 10 s), core +6, window +2, minimap +1.
Self-review (manual): wrapped the delayed login join in pcall; otherwise no findings. 37 of 37 passed with --real; HEAD still 980c60f.
Blockers: none (two-player in-game check pending).

### 2026-12-22 — HITL verification
The owner checked solo in game (steps 1-5): the channel join and the channel hello, 'No other Codex users online' in the title bar and the minimap tooltip, /codex community off (left the channel, 'Community off') and on (rejoined), and that off survives /reload. The combat, instance and lockdown blocks and secret values are covered by test-comms. The two-player check (finding another user, whisper delivery, roster name form, custom-channel addon messages) wasn't done; the owner chose to close without it.
