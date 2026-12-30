-- Tests for the community between whole clients (PRD-003 #50): two Retail players on different realms of one connected
-- group find each other, swap cards and share picks, records, season standings and hunts; a third logs in later.
-- Usage: node tests/lua/run.js test-twoplayers.lua addon/CollectorsCodex/Comms.lua
-- WHAT: Each player is a full copy of the Codex (every file the .toc loads) with its own globals and saved data. Only the
--       game is a stand-in: one server with a clock, a channel, whispers, loot lines and each account's looks.
-- WHY:  Stands in for the check with a second real player. It can't show that Blizzard's servers deliver the channel list
--       and whispers this way; it does show that what one Codex sends, another understands.
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: The .toc's files in its order, without Core.lua (the harness loads it). WHY: A new file must join in by itself.
local FILES = {}
for file in TOC_FILES:gmatch("[^\n]+") do if file ~= "Core.lua" then FILES[#FILES + 1] = file end end
check("the .toc's files are known", #FILES > 20, #FILES)

-- ---------------------------------------------------------------------------------------------
-- The server
-- ---------------------------------------------------------------------------------------------

local START = os.time({ year = 2026, month = 12, day = 20, hour = 12 }) -- WHAT: Noon. WHY: Hours before any change of day.
local STEP = 0.25 -- WHAT: Seconds per step of the clock. WHY: Finer than the Codex's own half-second tick.
local clock, players, mail, lost, tooFast, tooLong = 0, {}, {}, {}, 0, 0

-- WHAT: The connected group as each realm's client lists it. WHY: The order differs, and the key must not.
local GROUP = { Zuljin = { "Zuljin", "AeriePeak", "Area52" }, AeriePeak = { "Area52", "Zuljin", "AeriePeak" },
	Area52 = { "AeriePeak", "Area52", "Zuljin" } }

-- WHAT: Hands a game event to every frame of one player that registered for it.
local function Fire(p, event, ...)
	for _, f in ipairs(p.frames) do
		if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
	end
end

-- WHAT: Takes one addon message, noting any the real server would refuse, and posts it to its receivers.
-- WHY:  A whisper only reaches an exact "Name-Realm" that is online; anything else is lost, as in the game.
local function Post(from, prefix, text, dist, target)
	if #text > 255 then tooLong = tooLong + 1 end
	if from.lastSend and clock - from.lastSend < 1.5 then tooFast = tooFast + 1 end
	from.lastSend = clock
	local found = false
	for _, p in ipairs(players) do
		if p.online and p.prefix == prefix and ((dist == "WHISPER" and p.full == target) or (dist == "CHANNEL" and p.inChannel)) then
			mail[#mail + 1] = { to = p, args = { prefix, text, dist, from.full } }
			found = true
		end
	end
	if not found then lost[#lost + 1] = tostring(target) .. ": " .. text end
	return 0
end

-- WHAT: The players in the channel, in login order.
local function Members()
	local list = {}
	for _, p in ipairs(players) do if p.online and p.inChannel then list[#list + 1] = p end end
	return list
end

-- WHAT: Moves the clock on by `seconds`: delivers waiting mail, then runs each online player's timers that are due.
local function Run(seconds)
	local stop = clock + seconds
	while clock < stop do
		clock = clock + STEP
		local now = mail
		mail = {}
		for _, m in ipairs(now) do if m.to.online then Fire(m.to, "CHAT_MSG_ADDON", table.unpack(m.args)) end end
		for _, p in ipairs(players) do
			local due, keep = {}, {}
			for _, t in ipairs(p.timers) do
				if t.at > clock then keep[#keep + 1] = t else
					due[#due + 1] = t
					if t.every then t.at = clock + t.every; keep[#keep + 1] = t end
				end
			end
			p.timers = keep
			-- WHAT: Timers booked by these land in the new list. WHY: They're due next step at the earliest.
			if p.online then for _, t in ipairs(due) do t.fn() end end
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- A player's client
-- ---------------------------------------------------------------------------------------------

-- WHAT: One small leather set, no piece owned in the scan except those in `owned`.
-- WHY:  Both accounts know the same items, as real scans do; what each owns differs.
local FIRST, COUNT = 100, 4
local function ScanItems(owned)
	local items = Test.Archer({}, FIRST, 1)
	for id, it in pairs(items) do it.k = owned[id] and 2 or 0 end
	return items
end

-- WHAT: The game calls the Codex uses, as player `p` sees them, put into its globals `g`.
local function Game(g, p)
	function g.CreateFrame()
		local f = Test.Fake()
		f.events = {}
		f.RegisterEvent = function(self, e) self.events[e] = true end
		f.UnregisterEvent = function(self, e) self.events[e] = nil end
		p.frames[#p.frames + 1] = f
		return f
	end
	g.UIParent = Test.Fake()
	g.C_Timer = {
		After = function(s, fn) p.timers[#p.timers + 1] = { at = clock + s, fn = fn } end,
		NewTicker = function(s, fn) p.timers[#p.timers + 1] = { at = clock + s, fn = fn, every = s } end,
	}
	function g.GetTime() return clock end
	function g.GetServerTime() return START + math.floor(clock) end
	g.time = g.GetServerTime
	g.C_DateAndTime = { GetCurrentCalendarTime = function()
		local d = os.date("*t", g.GetServerTime())
		return { year = d.year, month = d.month, monthDay = d.day, hour = d.hour, minute = d.min }
	end }
	function g.GetBuildInfo() return "12.1.7", "71586", "Dec 1 2026", 120107 end
	function g.GetMaxLevelForPlayerExpansion() return 90 end
	function g.GetNormalizedRealmName() return p.realm end
	g.C_AutoComplete = { GetAutoCompleteRealms = function() return GROUP[p.realm] end }
	function g.GetRealZoneText() return p.zone end
	-- WHAT: Retail gives the own name without a realm. WHY: The Codex must add it itself (#48).
	function g.GetUnitName() return p.name end
	function g.JoinTemporaryChannel() p.inChannel = true end
	function g.LeaveChannelByName() p.inChannel = false end
	function g.GetChannelName() return p.inChannel and 5 or 0 end
	function g.GetNumDisplayChannels() return 1 end
	function g.GetChannelDisplayInfo() return "5. CollectorsCodex", false, false, 5, #Members() end
	function g.SetSelectedDisplayChannel() end
	g.C_ChatInfo = {
		RegisterAddonMessagePrefix = function(prefix) p.prefix = prefix end,
		SendAddonMessage = function(...) return Post(p, ...) end,
		-- WHAT: The channel list gives bare names and a GUID. WHY: The hard case: only the GUID tells the realm.
		GetChannelRosterInfo = function(_, k) local m = Members()[k]; return m.name, false, false, m.full end,
	}
	function g.GetPlayerInfoByGUID(guid)
		local name, realm = guid:match("^(.-)%-(.*)$")
		return "Mage", "MAGE", "Orc", "Orc", 2, name, realm ~= p.realm and realm or ""
	end
	-- WHAT: Which looks the account has; an item's source number is its item number here.
	g.C_TransmogCollection = {
		GetItemInfo = function(id) return id, id end,
		PlayerHasTransmogItemModifiedAppearance = function(source) return p.looks[source] == true end,
	}
	g.LOOT_ITEM_SELF = "You receive loot: %s."
	g.GlobalAltHelper = { itemDB = { scannedAt = START - 100, items = ScanItems(p.looks) }, characters = {} }
end

-- WHAT: A new account's client: its own globals over the shared Lua ones, every Codex file loaded, not yet logged in.
-- WHY:  `account` is fixed, not random, so each run of the test rolls the same grades.
local function NewPlayer(name, realm, account, looks)
	local p = { name = name, realm = realm, full = name .. "-" .. realm, account = account, looks = looks or {},
		frames = {}, timers = {}, printed = {}, zone = "Durotar" }
	local g = setmetatable({}, { __index = _G })
	g._G = g
	g.loadfile = function(path) return loadfile(path, "t", g) end
	Game(g, p)
	-- WHAT: The harness loaded into this client's globals. WHY: Its Namespace loads Core.lua there, not into the test's.
	local harness = g.loadfile(TEST_DIR .. "harness.lua")()
	p.ns = harness.Namespace { Print = function(s) p.printed[#p.printed + 1] = s end }
	for _, file in ipairs(FILES) do assert(g.loadfile(ADDON_DIR .. file))("CollectorsCodex", p.ns) end
	-- WHAT: No window: pages aren't drawn. WHY: Drawing has its own tests; the card viewer works without it.
	p.ns.OpenPage, p.ns.RefreshOpenPage, p.ns.CurrentPage = function() end, function() end, function() end
	p.ns.Grades.DB().account = account
	p.g = g
	players[#players + 1] = p
	return p
end

local function LogIn(p) p.online = true; Fire(p, "PLAYER_LOGIN") end
local function LogOut(p) p.online, p.inChannel = false, false end

-- WHAT: Player `p` loots item `id`: the look is learned and the game prints its loot line.
local function Loot(p, id)
	p.looks[id] = true
	Fire(p, "CHAT_MSG_LOOT", "You receive loot: |cff1eff00|Hitem:" .. id .. "::::|h[Piece " .. id .. "]|h|r.")
end
local function LootAll(p) for id = FIRST, FIRST + COUNT - 1 do Loot(p, id) end end

-- WHAT: True when one of the player's chat lines holds `text`.
local function Said(p, text)
	for _, s in ipairs(p.printed) do if s:find(text, 1, true) then return true end end
	return false
end

-- WHAT: The season table as one line, best first: "Bob-AeriePeak 12, Ann-Zuljin 3". WHY: Compared between clients.
local function Table(p)
	local out = {}
	for i, e in ipairs(p.ns.Season.Ranked(p.ns.Season.DB().standings.entries)) do out[i] = e.name .. " " .. e.points end
	return table.concat(out, ", ")
end

-- ---------------------------------------------------------------------------------------------
-- Finding each other
-- ---------------------------------------------------------------------------------------------

-- WHAT: Ann already owns two pieces when she installs the Codex; Bob owns none.
local ann = NewPlayer("Ann", "Zuljin", "aaaaaaaaaaaa", { [FIRST] = true, [FIRST + 3] = true })
local bob = NewPlayer("Bob", "AeriePeak", "bbbbbbbbbbbb")
LogIn(ann)
LogIn(bob)
Run(60)
local function Knows(p, other)
	local u = p.ns.Comms.users[other.full:lower()]
	return u ~= nil and u.name == other.full and u.version == other.ns.VERSION
end
check("each finds the other, by full name and version", Knows(ann, bob) and Knows(bob, ann))
check("neither counts itself", ann.ns.Comms.Count() == 1 and bob.ns.Comms.Count() == 1, ann.ns.Comms.Count())
check("both keep their data under one realm key", ann.ns.Game.RealmKey() == "AeriePeak"
	and bob.ns.Game.RealmKey() == "AeriePeak")

local a, b = ann.ns.Calendar.Today(), bob.ns.Calendar.Today()
check("both have the same Commission and hot zone", a.commission == b.commission and a.hot == b.hot,
	a.commission .. "/" .. b.commission)

-- WHAT: Bob's only set key. WHY: The records are asked for by it.
local sets = bob.ns.Album.Data().sets
check("the scan gives the one set", #sets == 1 and #sets[1].pieces == COUNT, #sets)
local KEY = sets[1].key
local function Record(p) return p.ns.Records.For(KEY) end
check("no record from the free roll", ann.ns.Grades.Of(FIRST) ~= nil and Record(ann) == nil and Record(bob) == nil)

-- ---------------------------------------------------------------------------------------------
-- Records, seasons and the Commission
-- ---------------------------------------------------------------------------------------------

bob.zone = b.commission
LootAll(bob)
Run(60)
check("Bob's finished set is a record on both sides", Record(bob) and Record(ann) and Record(ann).holder == "Bob-AeriePeak"
	and Record(ann).g == Record(bob).g, Record(ann) and Record(ann).holder)
check("Bob's Commission is done, Ann's isn't", bob.ns.Calendar.DB().count == 1 and ann.ns.Calendar.DB().count == 0
	and Said(bob, "Daily Commission done: " .. b.commission))
check("both show Bob's season points", Table(ann) == Table(bob) and Table(ann):find("^Bob%-AeriePeak %d+$"), Table(ann))

Loot(ann, FIRST + 1)
Run(60)
check("Ann's points reach Bob too", Table(ann) == Table(bob) and Table(bob):find("Ann-Zuljin", 1, true)
	and #ann.ns.Season.Ranked(ann.ns.Season.DB().standings.entries) == 2, Table(ann) .. " | " .. Table(bob))
check("an unfinished set takes no record", Record(ann).holder == "Bob-AeriePeak")

-- WHAT: Ann loots the whole set until her grades beat Bob's. WHY: Each copy rolls again and the best is kept.
local tries = 0
while Record(ann).holder ~= "Ann-Zuljin" and tries < 60 do
	tries = tries + 1
	LootAll(ann)
	Run(15)
end
Run(60)
check("Ann takes the record on both sides", Record(ann).holder == "Ann-Zuljin" and Record(bob).holder == "Ann-Zuljin"
	and Record(bob).g == Record(ann).g, tries)
check("Bob is told once his record is beaten", Said(bob, "Ann-Zuljin took the realm record"))
check("the season tables still agree", Table(ann) == Table(bob), Table(ann) .. " | " .. Table(bob))

-- ---------------------------------------------------------------------------------------------
-- Cards
-- ---------------------------------------------------------------------------------------------

-- WHAT: `p` opens `other`'s card and then its first best set, as a click does; returns the viewer's state.
local function ViewCard(p, other)
	p.ns.CardView.Open(other.full)
	Run(30)
	local st = p.ns.CardView.state
	if st.card then p.ns.CardView.OpenSet(KEY); Run(30) end
	return st
end
for _, pair in ipairs({ { ann, bob }, { bob, ann } }) do
	local st, own = ViewCard(pair[1], pair[2]), pair[2].ns.Card.Current()
	local label = pair[1].name .. " sees " .. pair[2].name .. "'s "
	check(label .. "live card", st.status == "card" and not st.saved and st.name == pair[2].full, st.status)
	check(label .. "own score and finished set", st.card and st.card.score == own.score and st.card.finished == 1,
		st.card and st.card.score)
	local same = st.set and #st.set.pieces == COUNT
	for _, piece in ipairs(same and st.set.pieces or {}) do
		same = same and piece.g ~= nil
	end
	check(label .. "set with every piece graded", st.setStatus == "shown" and same, st.setStatus)
end
bob.ns.CardView.SetHidden(true)
Run(30)
ann.ns.CardView.Open(bob.full)
Run(30)
check("a hidden card is refused", ann.ns.CardView.state.status == "hidden", ann.ns.CardView.state.status)
bob.ns.CardView.SetHidden(false)

-- ---------------------------------------------------------------------------------------------
-- Hunts
-- ---------------------------------------------------------------------------------------------

local function Hunt(p, poster) return p.ns.Community.DB().notices[poster.full:lower()] end
bob.ns.Community.Post("farming: boots | 100%", "Deepholm")
Run(30)
local posted = Hunt(ann, bob)
check("Ann sees Bob's hunt, with his full name and zone", posted and posted.poster == "Bob-AeriePeak"
	and posted.zone == "Deepholm" and posted.text == Hunt(bob, bob).text, posted and posted.text)
bob.ns.Community.Unpost()
Run(30)
check("it goes when Bob takes it down", Hunt(ann, bob) == nil)
ann.ns.Community.Post("need a tank", "Uldum")
Run(30)

-- ---------------------------------------------------------------------------------------------
-- A newcomer, and someone leaving
-- ---------------------------------------------------------------------------------------------

local cy = NewPlayer("Cy", "Area52", "cccccccccccc")
LogIn(cy)
Run(120)
check("the newcomer and the others find each other", cy.ns.Comms.Count() == 2 and Knows(ann, cy) and Knows(bob, cy))
check("the newcomer gets the record", Record(cy) and Record(cy).holder == "Ann-Zuljin" and Record(cy).g == Record(ann).g)
check("the newcomer gets the season table", Table(cy) == Table(ann), Table(cy))
check("the newcomer gets the hunt still up", Hunt(cy, ann) and Hunt(cy, ann).text == "need a tank")

LogOut(bob)
Run(60)
check("a player who leaves is no longer counted", ann.ns.Comms.Count() == 1 and cy.ns.Comms.Count() == 1)

-- ---------------------------------------------------------------------------------------------
-- What the server saw
-- ---------------------------------------------------------------------------------------------

check("every message had a receiver", #lost == 0, lost[1])
check("no message was too long", tooLong == 0, tooLong)
check("no one sent faster than one message per 1.5 seconds", tooFast == 0, tooFast)
for _, p in ipairs(players) do
	check(p.name .. " saw no error", not Said(p, "error") and not Said(p, "failed"), table.concat(p.printed, " / "):sub(1, 300))
end

Test.Done()
