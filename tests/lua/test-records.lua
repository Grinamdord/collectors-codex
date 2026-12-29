-- Tests for Records.lua: the free-roll exclusion, own record grades, the merge rules, the record text, message packing,
-- updates sent to users, received records and the beaten line, and the sync request and answer.
-- Usage: node tests/lua/run.js test-records.lua addon/CollectorsCodex/Records.lua
-- WHAT: Loads the real Comms.lua too. WHY: Records go through the real message format and queue.
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-ins for the game.
function CreateFrame() return setmetatable({}, { __index = function() return function() end end }) end
C_Timer = { After = function() end, NewTicker = function() end }
local clock = 0
function GetTime() return clock end
Test.StubChat("Me Myself")

local db = {}
local printed, redraws = {}, 0
local pieces = {}
local cat = { mode = "looks", sets = {} }
local ns = Test.Namespace {
	VERSION = "0.1.0",
	InitDB = function() return db end,
	Print = function(s) printed[#printed + 1] = s end,
	RefreshOpenPage = function() redraws = redraws + 1 end,
	Grades = { DB = function() return { account = "mine", pieces = pieces } end,
		Band = function(g) return g >= 80 and "Superb" or "Fine" end },
	SetCatalogue = { IsCollected = function(p) return p.k == 1 end },
	Album = { Data = function() return cat end },
}
assert(loadfile(ADDON_DIR .. "Comms.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local R, C = ns.Records, ns.Comms
check("handlers registered", C.handlers.R == R.OnRecords and C.handlers.W == R.OnSyncRequest and #C.userHooks == 1)

-- ---------------------------------------------------------------------------------------------
-- The free-roll exclusion
-- ---------------------------------------------------------------------------------------------

check("real grade saved since #12", R.RealOf({ g = 90, src = "free", real = { g = 50, at = 3 } }).g == 50)
check("free roll alone has no real grade", R.RealOf({ g = 90, src = "free", first = 1, best = 1 }) == nil)
local older = R.RealOf({ g = 70, src = "drop", first = 5, best = 9 })
check("an older real record counts, dated when rolled", older and older.g == 70 and older.at == 9)
check("nothing saved, nothing real", R.RealOf(nil) == nil)

local function P(id, k) return { id = id, k = k or 1, ap = id } end
local set = { key = "set:1", name = "Alpha", pieces = { P(1), P(2), P(3), { id = 4 } } }
local recs = { [1] = { g = 80, src = "drop", best = 100 }, [2] = { g = 70, src = "craft", best = 300 },
	[3] = { g = 99, src = "free", real = { g = 61, at = 200 } } }
local own = R.Own(set, recs, "looks")
check("own record: average of real grades, latest date", own and own.g == 70 and own.at == 300, own and own.g)
recs[3] = { g = 99, src = "free" }
check("a free-roll-only piece means no record", R.Own(set, recs, "looks") == nil)
recs[3] = { g = 60, src = "quest", best = 50 }
check("an unfinished set has no record", R.Own({ key = "x", pieces = { P(1), P(2, 0) } }, recs, "looks") == nil)
check("a collected piece with no grade means no record", R.Own({ key = "x", pieces = { P(1), P(9) } }, recs, "looks") == nil)
check("a set with no look pieces has no record", R.Own({ key = "x", pieces = { { id = 4 } } }, recs, "looks") == nil)

-- ---------------------------------------------------------------------------------------------
-- Merge rules
-- ---------------------------------------------------------------------------------------------

local sets = {}
local a = { key = "k", name = "Alpha", g = 70, holder = "Ann", acct = "a", at = 500 }
check("first record taken", R.Merge(sets, a) and sets.k == a)
local won, old = R.Merge(sets, { key = "k", g = 75, holder = "Bob", acct = "b", at = 900 })
check("higher grade wins, returns the old one", won and old == a and sets.k.holder == "Bob")
check("lower grade loses", not R.Merge(sets, { key = "k", g = 74, holder = "Cy", acct = "c", at = 1 }) and sets.k.holder == "Bob")
check("same grade, earlier date wins", R.Merge(sets, { key = "k", g = 75, holder = "Cy", acct = "c", at = 800 }) and sets.k.holder == "Cy")
check("same grade, later date loses", not R.Merge(sets, { key = "k", g = 75, holder = "Di", acct = "d", at = 801 }))
check("the same record again changes nothing", not R.Merge(sets, { key = "k", g = 75, holder = "Cy", acct = "c", at = 800 }))
-- WHAT: The order records arrive in doesn't matter. WHY: Every client must end with the same record.
local one, two = {}, {}
local list = { { key = "q", g = 60, at = 5, acct = "x" }, { key = "q", g = 80, at = 9, acct = "y" }, { key = "q", g = 80, at = 7, acct = "z" } }
for _, r in ipairs(list) do R.Merge(one, r) end
for i = #list, 1, -1 do R.Merge(two, list[i]) end
check("merge order doesn't change the winner", one.q.acct == "z" and two.q.acct == "z")

-- ---------------------------------------------------------------------------------------------
-- Text
-- ---------------------------------------------------------------------------------------------

local rec = { key = "k", name = "Alpha", g = 85, holder = "Ann Other", acct = "a", at = 1700000000 }
check("record text", R.Text(rec, "mine") == "Realm record: 85 Superb by Ann Other, " .. os.date("%Y-%m-%d", 1700000000))
check("own record text", R.Text(rec, "a"):sub(1, 33) == "You hold the realm record: 85 Sup")
check("no record, no text", R.Text(nil, "a") == nil and R.Short(nil, "a") == nil)
check("short texts", R.Short(rec, "mine") == "record 85 by Ann Other" and R.Short(rec, "a") == "your record 85")
local held = R.Held({ x = { name = "Beta", acct = "m" }, y = { name = "Alpha", acct = "m" }, z = { name = "Gamma", acct = "o" } }, "m")
check("records held, by name", #held == 2 and held[1].name == "Alpha" and held[2].name == "Beta")
check("held line", R.HeldText(held) == "Realm records held: 2 \194\183 Alpha, Beta")
check("held line, none", R.HeldText({}) == "Realm records held: none yet")
local many = {}
for i = 1, 30 do many[i] = { name = "Some Long Set Name " .. i } end
-- WHAT: 30 records on the Card's line (#51). WHY: The line must stay one line long, end "+N more", and still count 30.
local long = R.HeldText(many)
local shownNames = select(2, long:gsub("Some Long Set Name", ""))
local more = tonumber(long:match(", %+(%d+) more$"))
check("held line cut to fit", #long <= R.HELD_LEN, long)
check("held line ends +N more", more ~= nil, long)
check("held line keeps the full count", long:find("held: 30 ", 1, true) ~= nil and shownNames + (more or 0) == 30, long)
check("held line shows at least one name", shownNames >= 1, long)
-- WHAT: Every length from 20 to 130 with three names. WHY: The "+N more" tail must always fit, whatever the cut
--       point; only a line holding just the first name (always shown) may run over.
local three = { { name = "Alpha Set" }, { name = "Beta Set" }, { name = "Gamma Set" } }
local fits = true
for n = 20, 130 do
	local t = R.HeldText(three, n)
	local m = tonumber(t:match("%+(%d+) more$")) or 0
	local names = select(2, t:gsub("%a+ Set", ""))
	if (#t > n and names > 1) or names + m ~= 3 then fits = false end
end
check("held line fits at every length", fits)
check("held line, all fit", R.HeldText(three) == "Realm records held: 3 \194\183 Alpha Set, Beta Set, Gamma Set")

-- ---------------------------------------------------------------------------------------------
-- Packing and unpacking
-- ---------------------------------------------------------------------------------------------

local out = {}
for i = 1, 25 do
	out[i] = { key = "stem:some set name " .. i .. ":4:20", name = "Some Set Name " .. i, g = 50 + i, holder = "Ann Other",
		acct = "abcdef123456", at = 1700000000 + i }
end
local packed = R.Pack(out)
local fits, back = true, {}
for _, fields in ipairs(packed) do
	local text = C.Encode("R", table.unpack(fields))
	if not text then fits = false else
		local kind, f = C.Decode(text)
		for _, r in ipairs(R.Unpack(f)) do back[#back + 1] = r end
	end
end
check("packed into several messages that each fit", #packed > 1 and fits, #packed)
check("every record comes back", #back == 25 and back[25].g == 75 and back[1].key == out[1].key and back[3].at == 1700000003)
local bad = R.Unpack({ "", "n", 50, "h", "a", 1, "k", "n", 150, "h", "a", 1, "k", "n", "x", "h", "a", 1,
	"k", "n|code", 40, "h|x", "a", 7 })
check("bad records skipped, text made safe", #bad == 1 and bad[1].name == "n/code" and bad[1].holder == "h/x")

-- ---------------------------------------------------------------------------------------------
-- Updates, received records, the beaten line
-- ---------------------------------------------------------------------------------------------

pieces[1] = { g = 80, src = "drop", best = 100 }
pieces[2] = { g = 90, src = "drop", best = 200 }
pieces[3] = { g = 40, src = "free" }
cat.sets = {
	{ key = "set:1", name = "Alpha", pieces = { P(1), P(2) } },
	{ key = "set:2", name = "Beta", pieces = { P(1), P(3) } },
}
C.users = { ["bob builder"] = { name = "Bob Builder" } }
-- WHAT: Records won are passed to the season (#15). WHY: A record taken this month earns season points.
local seasonGot
ns.Season = { OnRecordsWon = function(list) seasonGot = list end }
local changed = R.Update()
check("update: records won passed to the season", seasonGot == changed and #seasonGot == 1)
ns.Season = nil
check("update: own record from real grades only", #changed == 1 and R.For("set:1").g == 85 and R.For("set:1").acct == "mine"
	and R.For("set:1").holder == "Me Myself" and R.For("set:2") == nil)
check("update: a first record is quiet", #printed == 0)
check("update: sent to confirmed users", #C.queue.items == 1 and C.queue.items[1].target == "Bob Builder"
	and C.queue.items[1].text:sub(1, 8) == "R:set%3A")
check("update: page redrawn", redraws == 1)
C.Clear(C.queue)
check("update again: nothing new, nothing sent", #R.Update() == 0 and #C.queue.items == 0)
-- WHAT: A season error prints a line instead of breaking the records (#15).
ns.Season = { OnRecordsWon = function() error("boom") end }
pieces[3] = { g = 70, src = "drop", best = 400 }
printed = {}
check("update: a season error doesn't stop records", pcall(R.Update) and printed[#printed]:find("season error", 1, true) ~= nil)
ns.Season = nil
pieces[3] = { g = 40, src = "free" }
R.DB().sets["set:2"] = nil
C.Clear(C.queue)
printed = {}
check("lines for pages", R.Line("set:1"):find("You hold", 1, true) and R.ShortLine("set:1") == "your record 85"
	and R.Line("set:9") == nil)
check("mine", #R.Mine() == 1 and R.Mine()[1].name == "Alpha")

-- WHAT: Someone beats it: a quiet line; a record between two others: none.
local beat = R.Pack({ { key = "set:1", name = "Alpha", g = 90, holder = "Ann Other", acct = "ann", at = 50 } })[1]
R.OnRecords("Ann Other", beat)
check("beaten: record replaced", R.For("set:1").holder == "Ann Other")
check("beaten: quiet line", printed[1] == "Ann Other took the realm record for Alpha: 90 Superb (yours was 85).", printed[1])
R.OnRecords("Bob Builder", R.Pack({ { key = "set:1", name = "Alpha", g = 95, holder = "Bob", acct = "bob", at = 60 } })[1])
check("someone else's record beaten: no line", #printed == 1 and R.For("set:1").g == 95)
R.OnRecords("Bob Builder", R.Pack({ { key = "set:1", name = "Alpha", g = 10, holder = "Zed", acct = "z", at = 1 } })[1])
check("a worse record is ignored", R.For("set:1").g == 95)
-- WHAT: Taking back a record from another player says so.
pieces[1] = { g = 100, src = "drop", best = 400 }
pieces[2] = { g = 100, src = "drop", best = 400 }
R.Update()
check("taking a record says so", R.For("set:1").acct == "mine" and printed[2]:find("you took the realm record for Alpha", 1, true), printed[2])

-- ---------------------------------------------------------------------------------------------
-- Sync
-- ---------------------------------------------------------------------------------------------

R._ResetSession()
C.Clear(C.queue)
R.OnRecords("Ann Other", R.Pack({ { key = "set:7", name = "Gamma", g = 66, holder = "Ann Other", acct = "ann", at = 70 } })[1])
R.OnSyncRequest("Cat Newcomer", {}, "cat newcomer")
local sent = {}
for _, e in ipairs(C.queue.items) do
	local _, f = C.Decode(e.text)
	for _, r in ipairs(R.Unpack(f)) do sent[r.key] = r end
end
check("sync answer: every realm record known, not just own", sent["set:1"] and sent["set:7"] and sent["set:7"].holder == "Ann Other"
	and C.queue.items[1].target == "Cat Newcomer")
local n = #C.queue.items
R.OnSyncRequest("Cat Newcomer", {}, "cat newcomer")
check("sync answer at most once a minute per asker", #C.queue.items == n)
clock = 61
C.Clear(C.queue)
R.OnSyncRequest("Cat Newcomer", {}, "cat newcomer")
check("answered again after a minute", #C.queue.items == n)
C.Clear(C.queue)

-- WHAT: Sync hooks (#14): told of each answered request, not of a refused repeat; a failing hook prints a line.
local hooked = {}
R.OnSync(function(sender) hooked[#hooked + 1] = sender end)
R.OnSync(function() error("boom") end)
clock = 200
printed = {}
R.OnSyncRequest("Dee Fourth", {}, "dee fourth")
check("sync hook told of the asker", #hooked == 1 and hooked[1] == "Dee Fourth")
check("a failing sync hook prints a line", printed[#printed] and printed[#printed]:find("sync hook error", 1, true))
R.OnSyncRequest("Dee Fourth", {}, "dee fourth")
check("a refused repeat doesn't call the hooks", #hooked == 1)
R.syncHooks = {}
C.Clear(C.queue)

-- WHAT: Newly confirmed users: the first two are asked, through Comms' handshake hook.
C.users = {}
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Ann Other")
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Bob Builder")
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Cy Third")
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Ann Other")
local asks = {}
for _, e in ipairs(C.queue.items) do if e.text == "W" then asks[#asks + 1] = e.target end end
check("sync asked of the first two users only", #asks == 2 and asks[1] == "Ann Other" and asks[2] == "Bob Builder")
-- WHAT: A received sync reaches the records. WHY: The newcomer's side.
R.OnRecords("Ann Other", R.Pack({ { key = "set:8", name = "Delta", g = 77, holder = "Ann Other", acct = "ann", at = 80 } })[1])
check("records from a sync are kept", R.For("set:8") and R.For("set:8").g == 77 and db.records.sets["set:8"])
-- WHAT: A hook error doesn't break the handshake.
C.OnUser(function() error("boom") end)
check("a failing hook doesn't stop the handshake", pcall(C.OnMessage, "CCodex", "A:0.1.0", "WHISPER", "Dee Fourth")
	and C.users["dee fourth"] ~= nil)

-- WHAT: The /codex records report.
local report = R.Report()
check("report counts held and known records", report:find("^you hold 1 of 3 realm records known: Alpha%.$"), report)

-- WHAT: A scan set a transmog set replaced: its record moves to the new key (#42).
do
	local tm = { key = "tmog:5", name = "Game Name", pieces = {} }
	local sets = { ["set:77"] = { key = "set:77", name = "Old", g = 80, holder = "H", acct = "mine", at = 5 } }
	check("a replaced set's record moves to the transmog set", R.MoveReplaced(sets, { ["set:77"] = tm }) == true
		and sets["set:77"] == nil and sets["tmog:5"].g == 80 and sets["tmog:5"].name == "Game Name" and sets["tmog:5"].at == 5)
	check("nothing left to move", R.MoveReplaced(sets, { ["set:77"] = tm }) == false and R.MoveReplaced(sets, nil) == false)
	sets["set:77"] = { key = "set:77", name = "Old", g = 70, holder = "O", acct = "other", at = 1 }
	R.MoveReplaced(sets, { ["set:77"] = tm })
	check("the better record is kept when both exist", sets["tmog:5"].g == 80 and sets["set:77"] == nil)
	R.DB().sets["set:77"] = { key = "set:77", name = "Old", g = 80, holder = "H", acct = "mine", at = 5 }
	cat.replaced = { ["set:77"] = tm }
	R.Update()
	check("an update moves them", R.DB().sets["set:77"] == nil and R.DB().sets["tmog:5"].g == 80)
	cat.replaced = nil
end

-- WHAT: An update during a set build (#45) runs again when the sets are ready.
do
	local data, kept = ns.Album.Data, nil
	ns.Album.Data = function() return nil, "Building sets" end
	ns.Album.WhenReady = function(_, fn) kept = fn; return true end
	check("an update during a build changes nothing and waits", #R.Update() == 0 and kept == R.Update)
	ns.Album.Data = data
end

Test.Done()
