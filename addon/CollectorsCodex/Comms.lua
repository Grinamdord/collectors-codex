-- Collector's Codex: the community transport. Finds other Codex users and sends them messages, slowly.
-- WHAT: Joins a public channel only to see who else is in it, then greets each member once by addon whisper; a member
--       counts as a Codex user once their Codex answers. Every message goes through one slow queue.
-- WHY:  PRD-001's community transport (issue #10), an idea from The Fishing Log (no code copied): a realm-wide
--       community without a guild. Anyone can /join a public channel, so the whisper answer is what proves a Codex.
local _, ns = ...
local Comms = {}
ns.Comms = Comms

-- WHAT: The hidden addon-message prefix and the channel names tried in order. WHY: Chosen by the owner (2026-12-22);
--       the server sometimes refuses a channel name (The Fishing Log's finding), so two fallbacks follow.
Comms.PREFIX = "CCodex"
Comms.CHANNELS = { "CollectorsCodex", "CollectorsCodex2", "CollectorsCodex3" }
-- WHAT: Seconds between two sends. WHY: 1 per 1.5 s is about 6 in 10 s, well under the server's ~10 in 10 s.
Comms.GAP = 1.5
-- WHAT: The most messages kept waiting. WHY: A crowded channel must not grow the queue without end.
Comms.MAX_QUEUE = 50
-- WHAT: The longest message the game sends. WHY: SendAddonMessage refuses anything over 255 bytes.
Comms.MAX_LEN = 255
local JOIN_WAIT = 5     -- WHAT: Seconds to wait for a join before trying the next name.
local LOGIN_WAIT = 8    -- WHAT: Seconds after login before joining. WHY: The game joins its own channels first.
local TICK = 0.5        -- WHAT: How often the queue is checked. WHY: Fine enough for the 1.5 s gap.
local POLL = 30         -- WHAT: Seconds between roster reads. WHY: Catches joins/leaves if a roster event is missed.

-- ---------------------------------------------------------------- encoding

-- WHAT: Percent-escapes the characters the format uses. WHY: ":" separates fields, "%" starts an escape, and "|" is
--       the game's text-code character; a field may hold any text (a set name, a player's note) later.
local function Escape(s)
	return (tostring(s):gsub("[%%:|\n]", function(c) return string.format("%%%02X", c:byte()) end))
end

-- WHAT: Undoes Escape. WHY: The receiver gets back the exact field text.
local function Unescape(s)
	return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

-- WHAT: A message of any length: a kind letter, then its fields, joined by ":" ("H:0.1.0").
-- WHY:  Short and readable in /codex commtest; the kind letter says how to read the fields. Comms.Send splits what
--       this gives when it is longer than one message.
function Comms.Pack(kind, ...)
	local parts = { Escape(kind) }
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		parts[#parts + 1] = Escape(v == nil and "" or v)
	end
	return table.concat(parts, ":")
end

-- WHAT: Comms.Pack's text when it fits in one message, nil otherwise.
function Comms.Encode(kind, ...)
	local text = Comms.Pack(kind, ...)
	if #text > Comms.MAX_LEN then return nil end
	return text
end

-- WHAT: The most parts one long message may have. WHY: Keeps a card (2-3 parts) easy and stops runaway sizes.
Comms.MAX_PARTS = 20

-- WHAT: A long text cut into parts "~:<seq>:<i>:<n>:<piece>", each within MAX_LEN; a short text stays one part.
--       Nil when it would need more than MAX_PARTS. WHY: The game sends 255 bytes at most; a card with its best sets
--       is longer. Pieces are cut from the escaped text, which never holds a raw "|" or newline.
function Comms.Split(text, seq)
	if #text <= Comms.MAX_LEN then return { text } end
	local head = "~:" .. seq .. ":%d:%d:"
	local size = Comms.MAX_LEN - #string.format(head, 99, 99)
	local n = math.ceil(#text / size)
	if n > Comms.MAX_PARTS then return nil end
	local out = {}
	for i = 1, n do out[i] = string.format(head, i, n) .. text:sub((i - 1) * size + 1, i * size) end
	return out
end

-- WHAT: The kind and the list of fields of a message, or nil for something that isn't text.
function Comms.Decode(text)
	if type(text) ~= "string" or text == "" then return nil end
	local fields = {}
	-- WHAT: Split on ":", keeping empty fields. WHY: "H::x" has an empty second field, not two fields.
	for part in (text .. ":"):gmatch("([^:]*):") do fields[#fields + 1] = Unescape(part) end
	local kind = table.remove(fields, 1)
	return kind, fields
end

-- ---------------------------------------------------------------- the queue

-- WHAT: A new outgoing queue. WHY: One queue for everything the Codex sends, so the rate limit holds in total.
function Comms.NewQueue(gap, max)
	return { items = {}, gap = gap or Comms.GAP, max = max or Comms.MAX_QUEUE, last = nil }
end

-- WHAT: Adds a message; false when the same one is already waiting or the queue is full.
-- WHY:  A repeated roster event must not send the same hello twice; a full queue drops the newest, not the oldest.
function Comms.Push(q, target, text, dist)
	if not text then return false end
	for _, e in ipairs(q.items) do
		if e.target == target and e.text == text and e.dist == dist then return false end
	end
	if #q.items >= q.max then return false end
	q.items[#q.items + 1] = { target = target, text = text, dist = dist or "WHISPER" }
	return true
end

-- WHAT: Takes the next message if the gap since the last one has passed; nil otherwise.
-- WHY:  The only way out of the queue, so no burst can beat the rate (first in, first out).
function Comms.Pop(q, now)
	if #q.items == 0 then return nil end
	if q.last and now - q.last < q.gap then return nil end
	q.last = now
	return table.remove(q.items, 1)
end

-- WHAT: Empties the queue. WHY: Turning community off must stop everything still waiting.
function Comms.Clear(q) q.items = {} end

-- ---------------------------------------------------------------- state

Comms.queue = Comms.NewQueue()
Comms.users = {}     -- WHAT: Confirmed Codex users: key -> { name, version }.
Comms.members = nil  -- WHAT: The channel's members: key -> name; nil until the roster has been read.
Comms.greeted = {}   -- WHAT: Members sent a hello this session. WHY: One hello each, not one per roster event.
Comms.replied = {}   -- WHAT: Members sent an answer this session. WHY: Two Codexes greeting each other stop there.
Comms.channel = nil  -- WHAT: The channel name being joined or joined.
Comms.joined = false
Comms.test = false   -- WHAT: /codex commtest: print every message. WHY: The two-player check (until /reload).
Comms.handlers = {}  -- WHAT: Message kind -> function(senderName, fields, key). WHY: Other files add their messages.
Comms.parts = {}     -- WHAT: Long messages being put back together: "key:seq" -> { n, got, t, list }.
local seq = 0        -- WHAT: The number of this client's last long message. WHY: Tells parts of two apart.
local PART_AGE = 60  -- WHAT: Seconds an unfinished long message is kept. WHY: A lost part mustn't be kept forever.

-- WHAT: The community settings in the saved data. WHY: On by default; the setting lasts across sessions.
local function Settings()
	local db = ns.InitDB()
	db.community = db.community or {}
	if db.community.on == nil then db.community.on = true end
	return db.community
end

-- WHAT: Whether community features are on: the player hasn't turned them off. WHY: PRD-001 story 51; both games (#48).
function Comms.IsOn() return Settings().on ~= false end

-- WHAT: unpack is a global in Lua 5.1 and table.unpack in 5.3. WHY: The game runs 5.1; the tests run in fengari.
local unpack = unpack or table.unpack

-- WHAT: A name in the form used as a key. WHY: Forever's two-part names may differ in case between the roster and
--       a whisper's sender; the key matches them, while the name itself is kept for whispering.
local function Key(name) return name and name:lower() or nil end

-- WHAT: True for a value the game marks secret. WHY: PRD-001: secret values are ignored, never read or compared.
local function Secret(v) return issecretvalue and issecretvalue(v) and true or false end

-- WHAT: Prints a line in test mode only.
local function Debug(text) if Comms.test then ns.Print("commtest: " .. text) end end

-- WHAT: A player's full name: on Retail always "Name-Realm", with `realm`, else the player's own realm, added to a bare
--       name; on Forever the name as it is. Nil for no name, a secret value, or a realm that isn't known.
-- WHY:  PRD-003 #48: Retail gives the same player as "Ann" in one place and "Ann-Zuljin" in another (a bare name means
--       the player's own realm). One form everywhere tells same-named players of a connected group apart, and makes
--       the player's own messages and a whisper's sender match. A secret realm gives nil instead of the own realm,
--       which could name the wrong player. Spaces and hyphens go from the realm, as in the game's short form.
function Comms.Qualify(name, realm)
	if Secret(name) or type(name) ~= "string" or name == "" then return nil end
	if not ns.Game.IsRetail() then return name end
	-- WHAT: Splits at the first hyphen. WHY: Character names have none; some realm names do ("Azjol-Nerub").
	local first, given = name:match("^([^%-]+)%-?(.*)$")
	if not first then return nil end
	if given ~= "" then realm = given end
	if Secret(realm) then return nil end
	if type(realm) ~= "string" or realm == "" then realm = ns.Game.Realm() end
	if not realm then return nil end
	return ns.Trim(first) .. "-" .. (realm:gsub("[%s%-]", ""))
end

-- WHAT: The player's own full name ("First Last"; on Retail "Name-Realm"). WHY: #2 found UnitName gives only the
--       first part on Forever; Retail leaves the realm off the player's own name, so Qualify adds it (#48).
function Comms.Self()
	return Comms.Qualify((GetUnitName and GetUnitName("player", true)) or (UnitName and UnitName("player")) or nil)
end

-- WHAT: Tells the window and anything else showing the count. WHY: The title bar updates as users come and go.
local function Changed() if ns.UpdateOnline then ns.UpdateOnline() end end

-- WHAT: How many confirmed Codex users are online.
function Comms.Count() return ns.Count(Comms.users) end

-- WHAT: The words for the count ("3 Codex users online"), or "Community off".
function Comms.OnlineText(on, n)
	if not on then return "Community off" end
	if n == 0 then return "No other Codex users online" end
	return n == 1 and "1 Codex user online" or (n .. " Codex users online")
end

-- WHAT: The count's words now. WHY: One call for the title bar and the minimap tooltip.
function Comms.StatusText() return Comms.OnlineText(Comms.IsOn(), Comms.Count()) end

-- WHAT: Whether sending is allowed now: community on, not in combat, not in an instance, not in chat lockdown.
-- WHY:  PRD story 49: the Codex stays quiet in combat and instances; the game blocks addon chat during lockdown.
function Comms.CanSend()
	if not Comms.IsOn() then return false end
	if ns.InCombat() then return false end
	if IsInInstance and IsInInstance() then return false end
	if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return false end
	return true
end

-- ---------------------------------------------------------------- handshake

Comms.userHooks = {} -- WHAT: Functions told of each newly confirmed user. WHY: Records asks new users for a sync (#12).

-- WHAT: Registers a function(key, name) called when a user is first confirmed.
-- WHY:  Lets other files react to a new user without Comms knowing about them.
function Comms.OnUser(fn) Comms.userHooks[#Comms.userHooks + 1] = fn end

-- WHAT: Records a confirmed Codex user. WHY: Counted from now until they leave the channel.
local function AddUser(key, name, version)
	local had = Comms.users[key]
	Comms.users[key] = { name = name, version = version }
	if not had then
		Changed()
		-- WHAT: Each hook in pcall. WHY: A bug in one feature mustn't stop the handshake.
		for _, fn in ipairs(Comms.userHooks) do
			local ok, err = pcall(fn, key, name)
			if not ok then Debug("user hook error: " .. tostring(err)) end
		end
	end
end

-- WHAT: Takes a fresh member list (key -> name): greets new members, drops users who left.
-- WHY:  A member who leaves (logs off) is no longer online; one who comes back is greeted again.
function Comms.OnRoster(names)
	if not Comms.IsOn() then return end
	local me = Key(Comms.Self())
	Comms.members = names
	for key, name in pairs(names) do
		if key ~= me and not Comms.greeted[key] then
			Comms.greeted[key] = true
			Comms.Push(Comms.queue, name, Comms.Encode("H", ns.VERSION), "WHISPER")
		end
	end
	local changed = false
	for key in pairs(Comms.users) do
		if not names[key] then Comms.users[key] = nil; changed = true end
	end
	for key in pairs(Comms.greeted) do
		if not names[key] then Comms.greeted[key] = nil; Comms.replied[key] = nil end
	end
	if changed then Changed() end
end

-- WHAT: The clock for long-message parts. WHY: GetTime in the game; tests may not have it.
local function Now() return GetTime and GetTime() or 0 end

-- WHAT: Adds one part of a long message; returns the whole text once every part has come, else nil.
-- WHY:  Parts arrive in order through one sender's queue, but are kept by number so order doesn't matter.
local function Join(key, raw)
	local s, i, n, piece = raw:match("^~:(%d+):(%d+):(%d+):(.*)$")
	i, n = tonumber(i), tonumber(n)
	if not s or not i or not n or i < 1 or i > n or n > Comms.MAX_PARTS then return nil end
	local now = Now()
	-- WHAT: Drop parts that are too old. WHY: A message that lost a part will never finish.
	for id, p in pairs(Comms.parts) do if now - p.t > PART_AGE then Comms.parts[id] = nil end end
	local id = key .. ":" .. s
	local p = Comms.parts[id]
	if not p or p.n ~= n then p = { n = n, got = 0, list = {} }; Comms.parts[id] = p end
	p.t = now
	if not p.list[i] then p.list[i] = piece; p.got = p.got + 1 end
	if p.got < n then return nil end
	Comms.parts[id] = nil
	return table.concat(p.list)
end

-- WHAT: Acts on one whole message: the handshake's hello and answer, then any other kind's handler.
-- WHY:  Handlers only take whispers. A channel message can come from anyone in the channel, Codex or not.
local function Dispatch(key, sender, text, dist)
	if text:sub(1, 2) == "~:" then
		local whole = Join(key, text)
		if whole then Dispatch(key, sender, whole, dist) end
		return
	end
	local kind, fields = Comms.Decode(text)
	if kind == "H" then
		AddUser(key, sender, fields[1])
		-- WHAT: They greeted us, so our own hello isn't needed. WHY: One answer is enough to confirm both ways.
		Comms.greeted[key] = true
		if not Comms.replied[key] then
			Comms.replied[key] = true
			Comms.Push(Comms.queue, sender, Comms.Encode("A", ns.VERSION), "WHISPER")
		end
	elseif kind == "A" then
		AddUser(key, sender, fields[1])
	elseif kind and dist == "WHISPER" and Comms.handlers[kind] then
		Comms.handlers[kind](sender, fields, key)
	end
end

-- WHAT: Registers the function for one message kind. WHY: The card viewer (#11) and later community issues.
function Comms.Handle(kind, fn) Comms.handlers[kind] = fn end

-- WHAT: Queues one message to a player, split into parts when long; false when it can't be queued.
-- WHY:  Every community message goes through the one queue, so the rate limit holds for all of them.
function Comms.Send(target, kind, ...)
	if not Comms.IsOn() or type(target) ~= "string" then return false end
	seq = seq % 999 + 1
	local list = Comms.Split(Comms.Pack(kind, ...), seq)
	if not list then return false end
	-- WHAT: Only queue a long message when all its parts fit. WHY: Half a message is worse than none.
	if #Comms.queue.items + #list > Comms.queue.max then return false end
	for _, text in ipairs(list) do Comms.Push(Comms.queue, target, text, "WHISPER") end
	return true
end

-- WHAT: Sends one message to every confirmed Codex user but this player. Returns how many it reached and how many
--       users there are (0, 0 with the community off).
-- WHY:  Notices, standings and finds are for everyone online (#23); a full queue stops early, so the count says how
--       far it got.
function Comms.SendAll(kind, fields)
	if not Comms.IsOn() then return 0, 0 end
	local me = Key(Comms.Self())
	local sent, total = 0, 0
	for key, u in pairs(Comms.users) do
		if key ~= me then
			total = total + 1
			if Comms.Send(u.name, kind, unpack(fields)) then sent = sent + 1 end
		end
	end
	return sent, total
end

-- WHAT: The confirmed user a name means: the full name, or a first name only one user has. Nil otherwise.
-- WHY:  A right-click menu may give only the first part of a two-part Forever name. On Retail a bare name means the own
--       realm first, then the one user with that name in the group; a name with a realm only ever means that player.
function Comms.UserFor(name)
	local full = Comms.Qualify(name)
	if not full then return nil end
	if Comms.users[Key(full)] then return Comms.users[Key(full)] end
	local retail = ns.Game.IsRetail()
	if retail and name:find("-", 1, true) then return nil end
	-- WHAT: The start of a longer name: "ann " on Forever, "ann-" on Retail.
	local start = Key(name) .. (retail and "-" or " ")
	local found
	for k, u in pairs(Comms.users) do
		if k:sub(1, #start) == start then
			if found then return nil end
			found = u
		end
	end
	return found
end

-- WHAT: Handles one received addon message (the CHAT_MSG_ADDON arguments).
-- WHY:  A hello gets one answer; a hello or an answer confirms the sender's Codex.
function Comms.OnMessage(prefix, text, dist, sender)
	if Secret(prefix) or Secret(text) or Secret(sender) or Secret(dist) then return end
	if prefix ~= Comms.PREFIX or not Comms.IsOn() then return end
	-- WHAT: The sender's full name from here on. WHY: Handlers, keys and answers all use one form (#48).
	sender = Comms.Qualify(sender)
	if not sender then return end
	local key = Key(sender)
	if key == Key(Comms.Self()) and dist ~= "WHISPER" then
		-- WHAT: The game echoes channel messages to their sender. WHY: Shown in test mode, then ignored. A whisper to
		--       oneself is kept: "/codex card <own name>" then tests the whole ask-and-answer path on one character.
		Debug("own " .. tostring(dist) .. " message came back: " .. tostring(text))
		return
	end
	Debug("received " .. tostring(text) .. " from " .. sender .. " by " .. tostring(dist))
	if type(text) == "string" then Dispatch(key, sender, text, tostring(dist)) end
end

-- WHAT: Sends the next queued message if sending is allowed and the gap has passed.
-- WHY:  Called every TICK; a blocked moment (combat, an instance) only delays messages, the queue keeps them.
function Comms.Tick(now)
	if not Comms.CanSend() then return end
	local e = Comms.Pop(Comms.queue, now)
	if not e then return end
	local target = e.target
	-- WHAT: A channel message goes to the channel's number. WHY: SendAddonMessage takes the number, not the name.
	if e.dist == "CHANNEL" then
		target = GetChannelName and GetChannelName(e.target) or 0
		if not target or target == 0 then return end
	end
	local result = C_ChatInfo.SendAddonMessage(Comms.PREFIX, e.text, e.dist, target)
	Debug("sent " .. e.text .. " to " .. tostring(e.target) .. " by " .. e.dist .. " (" .. tostring(result) .. ")")
end

-- ---------------------------------------------------------------- the channel

-- WHAT: True when a channel-list name is this channel. WHY: The list may show "5. CollectorsCodex".
local function SameChannel(shown, name)
	if type(shown) ~= "string" or Secret(shown) then return false end
	shown = shown:lower():gsub("^%d+%.%s*", "")
	return shown == name:lower()
end

-- WHAT: A member's whisperable name. WHY: If the roster gives only a first name (#2 found UnitName does), the GUID's
--       player info may give the full two-part one; a name with a space is already whole. On Retail a bare name gets
--       the GUID's realm when the game knows it, else the own realm (#48).
function Comms.FullName(name, guid)
	if Secret(name) or type(name) ~= "string" or name == "" then return nil end
	if ns.Game.IsRetail() then
		local realm
		-- WHAT: The realm is the 7th result; empty for the own realm.
		if guid and not Secret(guid) and GetPlayerInfoByGUID then realm = select(7, GetPlayerInfoByGUID(guid)) end
		return Comms.Qualify(name, realm)
	end
	if name:find(" ", 1, true) or not guid or Secret(guid) or not GetPlayerInfoByGUID then return name end
	local _, _, _, _, _, full = GetPlayerInfoByGUID(guid)
	if type(full) == "string" and not Secret(full) and #full > #name then return full end
	return name
end

-- WHAT: Reads the channel's members (key -> name), or nil when it can't be read now.
-- WHY:  The game reads a roster through the chat-channel list: select the channel, then read its rows.
function Comms.ReadRoster()
	if not Comms.joined or not GetNumDisplayChannels then return nil end
	-- WHAT: Leave the player's open Chat Channels window alone. WHY: Selecting a channel would change what it shows.
	if ChannelFrame and ChannelFrame.IsShown and ChannelFrame:IsShown() then return nil end
	for i = 1, GetNumDisplayChannels() do
		local shown, header, _, _, count = GetChannelDisplayInfo(i)
		if not header and SameChannel(shown, Comms.channel) then
			-- WHAT: Select it only when it isn't already. WHY: Selecting can fire a roster event, which reads again.
			if not GetSelectedDisplayChannel or GetSelectedDisplayChannel() ~= i then SetSelectedDisplayChannel(i) end
			local names = {}
			for k = 1, tonumber(count) or 0 do
				local name, _, _, guid = C_ChatInfo.GetChannelRosterInfo(i, k)
				name = Comms.FullName(name, guid)
				if name then names[Key(name)] = name end
			end
			return names
		end
	end
	return nil
end

-- WHAT: Reads the roster and acts on it. WHY: Called on roster events and every POLL seconds.
function Comms.Refresh()
	local names = Comms.ReadRoster()
	if names then Comms.OnRoster(names) end
end

-- WHAT: Reads the roster once, ROSTER_WAIT seconds after the first of a burst of roster events.
-- WHY:  The game sends several events per change; one read is enough and keeps the selection calls rare.
local ROSTER_WAIT = 2
local refreshPending = false
function Comms.SoonRefresh()
	if refreshPending then return end
	refreshPending = true
	C_Timer.After(ROSTER_WAIT, function() refreshPending = false; pcall(Comms.Refresh) end)
end

-- WHAT: Stops the channel's chat lines showing in the chat windows. WHY: The channel is for the addon, not for talk.
--       Current clients have it as a method of the chat frame; the older global is tried first (#48).
local function HideFromChat(name)
	for i = 1, (NUM_CHAT_WINDOWS or 1) do
		local frame = _G["ChatFrame" .. i]
		local remove = ChatFrame_RemoveChannel or (frame and frame.RemoveChannel)
		if frame and remove then pcall(remove, frame, name) end
	end
end

-- WHAT: Joins the i-th channel name; after JOIN_WAIT seconds checks it worked, else tries the next name.
function Comms.TryJoin(i)
	if not Comms.IsOn() then return end
	local name = Comms.CHANNELS[i]
	if not name then Debug("no channel could be joined"); return end
	Comms.channel, Comms.joined = name, false
	JoinTemporaryChannel(name)
	C_Timer.After(JOIN_WAIT, function()
		-- WHAT: Turned off, or another attempt started, while waiting. WHY: A stale check must do nothing.
		if not Comms.IsOn() or Comms.channel ~= name then return end
		local id = GetChannelName(name)
		if id and id ~= 0 then
			Comms.joined = true
			HideFromChat(name)
			Debug("joined " .. name .. " (channel " .. tostring(id) .. ")")
			-- WHAT: One hello over the channel itself. WHY: Tests whether Forever delivers addon messages on a custom
			--       channel to other players (PRD further notes); whispers are the plan either way.
			Comms.Push(Comms.queue, name, Comms.Encode("H", ns.VERSION), "CHANNEL")
			Comms.Refresh()
		else
			Debug(name .. " couldn't be joined; trying the next name")
			Comms.TryJoin(i + 1)
		end
	end)
end

-- WHAT: Starts the community (joins the channel). WHY: Does nothing when already started.
function Comms.Start()
	if not Comms.IsOn() or Comms.channel then return end
	Comms.TryJoin(1)
end

-- WHAT: Stops everything: leaves the channel, empties the queue, forgets the users.
-- WHY:  PRD story 51: with community off the Codex sends nothing and isn't in the channel.
function Comms.Stop()
	if Comms.channel and LeaveChannelByName then LeaveChannelByName(Comms.channel) end
	Comms.channel, Comms.joined, Comms.members = nil, false, nil
	Comms.Clear(Comms.queue)
	Comms.users, Comms.greeted, Comms.replied, Comms.parts = {}, {}, {}, {}
	Changed()
end

-- WHAT: Turns community on or off, saves the choice and updates the online count; prints nothing.
-- WHY:  The one setter the Settings page and "/codex community" share (ADR-020): the chat line belongs to the slash
--       command, so a click on the page stays quiet.
function Comms.SetOn(on)
	Settings().on = on and true or false
	if on then Comms.Start() else Comms.Stop() end
	Changed()
end

-- WHAT: The community switch as a registered setting, shown under "Community" on the Settings page.
-- WHY:  Comms owns the value, so it registers it (PRD-002 #36). Guarded because a test namespace may lack the registry.
if ns.RegisterSetting then
	ns.RegisterSetting({
		key = "community.on", group = "Community", order = 1, kind = "toggle",
		label = "Community",
		help = "Join the Codex channel to find other Codex users. Off: the Codex sends nothing.",
		get = Comms.IsOn,
		set = Comms.SetOn,
	})
end

-- WHAT: Switches test mode. WHY: /codex commtest shows every message for the two-player check.
function Comms.ToggleTest()
	Comms.test = not Comms.test
	ns.Print("community test " .. (Comms.test and "on: every message is printed until /reload." or "off."))
	if Comms.test then
		ns.Print("commtest: " .. Comms.StatusText() .. "; channel " .. tostring(Comms.channel)
			.. (Comms.joined and " (joined)" or " (not joined)") .. "; " .. #Comms.queue.items .. " waiting.")
	end
end

-- ---------------------------------------------------------------- events

-- WHAT: The event frame: login starts things; roster events re-read the members; addon messages are handled.
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("CHANNEL_ROSTER_UPDATE")
events:RegisterEvent("CHANNEL_COUNT_UPDATE")
events:RegisterEvent("CHAT_MSG_ADDON")
events:SetScript("OnEvent", function(_, event, ...)
	-- WHAT: Every handler in pcall. WHY: A bug here prints a line instead of breaking chat or the window.
	local ok, err = pcall(function(...)
		if event == "CHAT_MSG_ADDON" then
			Comms.OnMessage(...)
		elseif event == "PLAYER_LOGIN" then
			-- WHAT: Register the prefix. WHY: The game only delivers addon messages for registered prefixes.
			if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(Comms.PREFIX) end
			-- WHAT: The join runs later, outside this handler's pcall, so it gets its own. WHY: A missing channel function
			--       on this client prints one line instead of a Lua error popup.
			C_Timer.After(LOGIN_WAIT, function() ns.Safe("community", Comms.Start) end)
			-- WHAT: The queue's clock, and a roster read every POLL seconds.
			local ticks = 0
			C_Timer.NewTicker(TICK, function()
				-- WHAT: In pcall like the events. WHY: An error would otherwise repeat every TICK.
				local okTick, errTick = pcall(Comms.Tick, GetTime())
				if not okTick then Debug("send error: " .. tostring(errTick)) end
				ticks = ticks + 1
				if ticks * TICK >= POLL then ticks = 0; pcall(Comms.Refresh) end
			end)
		elseif Comms.joined then
			Comms.SoonRefresh()
		end
	end, ...)
	if not ok then ns.Print("community error: " .. tostring(err)) end
end)
