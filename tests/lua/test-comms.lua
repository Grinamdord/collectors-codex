-- Tests for Comms.lua: message encoding, the send queue's rate, when sending is blocked, the whisper handshake, the
-- channel join with fallbacks, and turning community off.
-- Usage: node tests/lua/run.js test-comms.lua addon/CollectorsCodex/Comms.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-ins for the game. Timers wait in a list until the test runs them; sends are recorded.
local handler
function CreateFrame()
	return { RegisterEvent = function() end, SetScript = function(_, _, fn) handler = fn end }
end
local timers, tickers = {}, {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end,
	NewTicker = function(_, fn) tickers[#tickers + 1] = fn end }
local function RunTimers() local t = timers; timers = {}; for _, fn in ipairs(t) do fn() end end
local sent, prefixes = {}, {}
local lockdown, combat, instance = false, false, false
local roster = {}  -- WHAT: The channel's rows: { name, guid }.
C_ChatInfo = {
	SendAddonMessage = function(prefix, text, dist, target)
		sent[#sent + 1] = { prefix = prefix, text = text, dist = dist, target = target }; return 0 end,
	RegisterAddonMessagePrefix = function(p) prefixes[#prefixes + 1] = p end,
	InChatMessagingLockdown = function() return lockdown end,
	GetChannelRosterInfo = function(_, k) local r = roster[k]; if r then return r[1], false, false, r[2] end end,
}
function InCombatLockdown() return combat end
function IsInInstance() return instance end
function GetUnitName() return "Me Myself" end
local joinable = { CollectorsCodex = true, CollectorsCodex2 = true, CollectorsCodex3 = true }
local joined, left = {}, {}
function JoinTemporaryChannel(name) joined[#joined + 1] = name end
function GetChannelName(name)
	for i, n in ipairs(joined) do if n == name and joinable[name] then return 4 + i, name end end
	return 0
end
function LeaveChannelByName(name) left[#left + 1] = name end
function GetNumDisplayChannels() return 2 end
local selected, selects = nil, 0
function GetChannelDisplayInfo(i)
	if i == 1 then return "Global Channels", true end
	return "5. " .. (joined[#joined] or "?"), false, false, 5, #roster
end
function SetSelectedDisplayChannel(i) selected = i; selects = selects + 1 end
function GetSelectedDisplayChannel() return selected end
function GetPlayerInfoByGUID(guid) if guid == "Player-1" then return nil, nil, nil, nil, nil, "Ann Other" end end
local secret = {}
function issecretvalue(v) return secret[v] == true end
local printed = {}
local db = {}
local updates = 0
local ns = Test.Namespace { VERSION = "0.1.0", InitDB = function() return db end, Print = function(s) printed[#printed + 1] = s end,
	UpdateOnline = function() updates = updates + 1 end }
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local C = ns.Comms

-- WHAT: Encoding: kind letter and fields; separators and "|" survive; too long is refused.
check("encode simple", C.Encode("H", "0.1.0") == "H:0.1.0", C.Encode("H", "0.1.0"))
local text = C.Encode("N", "a:b", "50%", "x|y", "")
local kind, f = C.Decode(text)
check("round trip keeps separators, %, | and empty fields", kind == "N" and f[1] == "a:b" and f[2] == "50%"
	and f[3] == "x|y" and f[4] == "" and #f == 4, text)
check("no raw | or extra : in the text", not text:find("|", 1, true) and select(2, text:gsub(":", "")) == 4)
check("too long is nil", C.Encode("X", string.rep("a", 300)) == nil)
check("decode of nothing is nil", C.Decode(nil) == nil and C.Decode("") == nil)
local k2, f2 = C.Decode("A")
check("kind alone has no fields", k2 == "A" and #f2 == 0)

-- WHAT: The queue: a burst goes out no faster than one per GAP; never over the server's ~10 in 10 s.
local q = C.NewQueue(1.5, 50)
for i = 1, 30 do C.Push(q, "P" .. i, "H:1", "WHISPER") end
check("duplicates refused", C.Push(q, "P1", "H:1", "WHISPER") == false and #q.items == 30)
local times = {}
for t = 0, 60, 0.1 do
	local e = C.Pop(q, t)
	if e then times[#times + 1] = t end
end
local worst = 0
for i = 1, #times do
	local n = 0
	for j = i, #times do if times[j] < times[i] + 10 then n = n + 1 end end
	if n > worst then worst = n end
end
check("all 30 sent within a minute", #times == 30, #times)
check("at most 7 in any 10 seconds", worst <= 7, worst)
local q3 = C.NewQueue(1.5, 5)
C.Push(q3, "a", "1"); C.Push(q3, "b", "2")
check("first in, first out", C.Pop(q3, 0).target == "a" and C.Pop(q3, 1) == nil and C.Pop(q3, 2).target == "b")
local q2 = C.NewQueue(1.5, 2)
check("full queue refuses more", C.Push(q2, "a", "x") and C.Push(q2, "b", "x") and not C.Push(q2, "c", "x"))

-- WHAT: The words for the count.
check("count words", C.OnlineText(true, 0) == "No other Codex users online" and C.OnlineText(true, 1) == "1 Codex user online"
	and C.OnlineText(true, 3) == "3 Codex users online" and C.OnlineText(false, 3) == "Community off")
check("on by default", C.IsOn() and db.community.on == true)

-- WHAT: Sending is blocked in combat, in an instance, in chat lockdown, and when off.
check("can send in the open world", C.CanSend())
combat = true; check("not in combat", not C.CanSend()); combat = false
instance = true; check("not in an instance", not C.CanSend()); instance = false
lockdown = true; check("not in chat lockdown", not C.CanSend()); lockdown = false

-- WHAT: Login registers the prefix and joins after a wait; the join is checked after another.
handler(nil, "PLAYER_LOGIN")
check("prefix registered", prefixes[1] == "CCodex")
joinable.CollectorsCodex = false
RunTimers()  -- login wait -> Start -> TryJoin(1)
check("joins the first name", joined[1] == "CollectorsCodex" and not C.joined)
RunTimers()  -- join check fails -> TryJoin(2)
check("falls back to the second name", joined[2] == "CollectorsCodex2")
roster = { { "Me Myself" }, { "Bob Builder", "Player-2" }, { "Ann", "Player-1" } }
RunTimers()  -- join check works -> channel hello + roster read
check("joined the second", C.joined and C.channel == "CollectorsCodex2")
check("channel selected once", selects == 1 and selected == 2)
C.Refresh()
check("not selected again when already selected", selects == 1)
check("short roster name completed from the GUID", C.members["ann other"] == "Ann Other")
-- WHAT: Queue now: the channel hello, then a whisper hello to each member except me.
local out = {}
for t = 100, 120, 2 do C.Tick(t) end
for _, s in ipairs(sent) do out[#out + 1] = s.dist .. ">" .. tostring(s.target) .. ">" .. s.text end
check("channel hello goes to the channel number", out[1] == "CHANNEL>6>H:0.1.0", out[1])
local whispered = {}
for _, s in ipairs(sent) do if s.dist == "WHISPER" then whispered[s.target] = s.text end end
check("each other member greeted once", whispered["Bob Builder"] == "H:0.1.0" and whispered["Ann Other"] == "H:0.1.0"
	and whispered["Me Myself"] == nil and #sent == 3, #sent)
check("prefix used", sent[1].prefix == "CCodex")
C.Refresh(); for t = 200, 220, 2 do C.Tick(t) end
check("roster re-read doesn't greet again", #sent == 3)
check("nobody confirmed yet", C.Count() == 0 and C.StatusText() == "No other Codex users online")

-- WHAT: Answers confirm users; a hello gets one answer; other prefixes, my echo and secret values are ignored.
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Bob Builder")
check("an answer confirms", C.Count() == 1 and C.users["bob builder"].version == "0.1.0")
C.OnMessage("Other", "A:0.1.0", "WHISPER", "Ann Other")
C.OnMessage("CCodex", "H:0.1.0", "CHANNEL", "Me Myself")
secret["Ann Other"] = true
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Ann Other")
secret["Ann Other"] = nil
check("other prefix, own echo and secret sender ignored", C.Count() == 1)
C.OnMessage("CCodex", "H:0.2.0", "WHISPER", "Cat Newcomer")
C.OnMessage("CCodex", "H:0.2.0", "WHISPER", "Cat Newcomer")
for t = 300, 320, 2 do C.Tick(t) end
local answers = 0
for _, s in ipairs(sent) do if s.text == "A:0.1.0" and s.target == "Cat Newcomer" then answers = answers + 1 end end
check("a hello is answered once and counts", answers == 1 and C.Count() == 2)
check("the window was told", updates > 0)

-- WHAT: Nothing is sent while blocked; it waits and goes out afterwards.
C.Push(C.queue, "Bob Builder", "X:1", "WHISPER")
local before = #sent
combat = true; for t = 400, 420, 2 do C.Tick(t) end
check("held in combat", #sent == before and #C.queue.items == 1)
combat = false; C.Tick(430)
check("sent after combat", #sent == before + 1)

-- WHAT: A member who leaves the channel stops counting and is greeted again on return.
roster = { { "Me Myself" }, { "Ann", "Player-1" } }
C.Refresh()
check("left the channel: no longer counted", C.users["bob builder"] == nil and C.greeted["bob builder"] == nil)
roster = { { "Me Myself" }, { "Ann", "Player-1" }, { "Bob Builder", "Player-2" } }
C.Refresh(); C.Tick(500)
check("greeted again on return", sent[#sent].target == "Bob Builder" and sent[#sent].text == "H:0.1.0")

-- WHAT: Turning off leaves the channel, empties the queue, forgets users and sends nothing more.
C.Push(C.queue, "Ann Other", "X:2", "WHISPER")
C.SetOn(false)
check("off: left the channel", left[1] == "CollectorsCodex2" and not C.joined and C.channel == nil)
check("off: queue empty, users gone", #C.queue.items == 0 and C.Count() == 0 and C.StatusText() == "Community off")
check("off: saved", db.community.on == false)
before = #sent
C.Push(C.queue, "Ann Other", "X:3", "WHISPER"); C.Tick(900)
C.OnMessage("CCodex", "H:0.1.0", "WHISPER", "Dan Late")
C.OnRoster({ ["eve"] = "Eve" })
check("off: nothing sent, nothing counted", #sent == before and C.Count() == 0 and C.greeted.eve == nil)
-- WHAT: Back on: joins again from the first name.
local joins = #joined
C.Clear(C.queue)
C.SetOn(true)
check("on again: joins", #joined == joins + 1 and joined[#joined] == "CollectorsCodex" and db.community.on == true)

-- WHAT: The community switch is a registered setting (PRD-002 #36), and changing it there does what SetOn does.
-- WHY:  The Settings page changes it only through ns.ChangeSetting; off must still leave and send nothing, quietly.
local cs = ns.Setting("community.on")
check("community is a registered setting", cs and cs.group == "Community" and cs.kind == "toggle"
	and cs.label == "Community" and cs.order == 1 and cs.get == C.IsOn and cs.set == C.SetOn and type(cs.help) == "string")
C.joined, C.channel = true, "CollectorsCodex"
C.Push(C.queue, "Ann Other", "X:4", "WHISPER")
local leaves, said, counted = #left, #printed, updates
check("setting it off leaves and empties the queue", ns.ChangeSetting("community.on", false) == false
	and #left == leaves + 1 and left[#left] == "CollectorsCodex" and C.channel == nil and #C.queue.items == 0
	and db.community.on == false and cs.get() == false)
check("setting it off updates the count and prints nothing", updates > counted and #printed == said)
joins = #joined
check("setting it on rejoins", ns.ChangeSetting("community.on", true) == true and #joined == joins + 1
	and joined[#joined] == "CollectorsCodex" and db.community.on == true and cs.get() == true)

-- WHAT: Roster events wait and read once. WHY: The game fires several per change.
C.joined = true
local t0 = #timers
handler(nil, "CHANNEL_ROSTER_UPDATE"); handler(nil, "CHANNEL_COUNT_UPDATE"); handler(nil, "CHANNEL_ROSTER_UPDATE")
check("a burst of roster events schedules one read", #timers == t0 + 1)

-- WHAT: Test mode prints traffic. WHY: The two-player check reads it.
printed = {}
C.ToggleTest()
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Bob Builder")
local saw = false
for _, s in ipairs(printed) do if s:find("received A:0.1.0 from Bob Builder", 1, true) then saw = true end end
check("commtest prints received messages", saw)

-- WHAT: Long messages (issue #11): split under 255 bytes each, joined back in any order, handled once.
C.test = false
C.SetOn(true)
local long = C.Pack("C", string.rep("n", 200), "x:y", string.rep("m", 300))
local parts = C.Split(long, 7)
local okLen = true
for _, t in ipairs(parts) do if #t > 255 then okLen = false end end
check("long text split into parts within 255 bytes", #parts == 3 and okLen and parts[1]:sub(1, 9) == "~:7:1:3:C", #parts)
check("short text is one unchanged part", #C.Split("H:1", 1) == 1 and C.Split("H:1", 1)[1] == "H:1")
check("too many parts refused", C.Split(string.rep("a", 255 * 25), 1) == nil)
local got = {}
C.Handle("C", function(name, fields, key) got[#got + 1] = { name = name, fields = fields, key = key } end)
C.OnMessage("CCodex", parts[2], "WHISPER", "Bob Builder")
C.OnMessage("CCodex", parts[1], "WHISPER", "Bob Builder")
check("not handled before every part", #got == 0)
C.OnMessage("CCodex", parts[1], "WHISPER", "Bob Builder")
C.OnMessage("CCodex", parts[3], "WHISPER", "Bob Builder")
check("joined out of order and handled once", #got == 1 and got[1].fields[1] == string.rep("n", 200)
	and got[1].fields[2] == "x:y" and got[1].fields[3] == string.rep("m", 300) and got[1].key == "bob builder")
C.OnMessage("CCodex", "C:short", "CHANNEL", "Bob Builder")
check("handlers ignore channel messages", #got == 1)
C.OnMessage("CCodex", "C:short", "WHISPER", "Bob Builder")
check("a short message reaches its handler", #got == 2 and got[2].fields[1] == "short")
-- WHAT: A part from another sender or a stale part doesn't mix in.
C.OnMessage("CCodex", parts[1], "WHISPER", "Ann Other")
C.OnMessage("CCodex", parts[2], "WHISPER", "Ann Other")
C.OnMessage("CCodex", parts[3], "WHISPER", "Bob Builder")
check("parts are kept per sender", #got == 2)
local clock = 0
GetTime = function() return clock end
C.parts = {}
C.OnMessage("CCodex", parts[1], "WHISPER", "Ann Other")
clock = 100
C.OnMessage("CCodex", parts[2], "WHISPER", "Ann Other")
C.OnMessage("CCodex", parts[3], "WHISPER", "Ann Other")
check("a part older than 60 s is dropped", #got == 2)
GetTime = nil

-- WHAT: Send queues every part of a long message, or none.
C.Clear(C.queue)
check("send queues all parts", C.Send("Bob Builder", "C", string.rep("z", 400)) and #C.queue.items == 2
	and C.queue.items[1].dist == "WHISPER" and C.queue.items[1].target == "Bob Builder")
for i = 1, 47 do C.Push(C.queue, "x" .. i, "X") end
check("send refuses when all parts don't fit", C.Send("Bob Builder", "C", string.rep("q", 400)) == false and #C.queue.items == 49)
C.Clear(C.queue)
C.SetOn(false)
check("send refuses when off", C.Send("Bob Builder", "C", "x") == false and #C.queue.items == 0)
C.SetOn(true)

-- WHAT: UserFor: full name, or a first name only one confirmed user has.
C.users = { ["bob builder"] = { name = "Bob Builder" }, ["ann other"] = { name = "Ann Other" }, ["ann smith"] = { name = "Ann Smith" } }
check("user by full name, any case", C.UserFor("BOB BUILDER").name == "Bob Builder")
check("user by a unique first name", C.UserFor("Bob").name == "Bob Builder")
check("a shared first name finds nobody", C.UserFor("Ann") == nil)
check("a stranger finds nobody", C.UserFor("Zed") == nil and C.UserFor(nil) == nil and C.UserFor("Bo") == nil)

-- WHAT: SendAll (#23): one message to every confirmed user but this player; counts how many it reached.
C.Clear(C.queue)
C.users = { ["bob builder"] = { name = "Bob Builder" }, ["ann other"] = { name = "Ann Other" }, ["me myself"] = { name = "Me Myself" } }
local reached, total = C.SendAll("X", { "a", "b" })
local to = {}
for _, it in ipairs(C.queue.items) do to[it.target] = true end
check("send all: everyone but me", reached == 2 and total == 2 and to["Bob Builder"] and to["Ann Other"] and not to["Me Myself"])
C.SetOn(false)
reached, total = C.SendAll("X", { "a" })
check("send all: nothing when off", reached == 0 and total == 0)
C.SetOn(true)
C.Clear(C.queue)

Test.Done()
