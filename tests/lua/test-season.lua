-- Tests for Season.lua: months and their boundaries, points, places and ordinals, merging standings, the season's end
-- into the Hall of Fame, finds, records counting once, the P and F round trip through the real Comms, the sync answer,
-- and the Season and Hall of Fame views.
-- Usage: node tests/lua/run.js test-season.lua addon/CollectorsCodex/Season.lua
-- WHAT: Loads the real Comms.lua and Community.lua too. WHY: Messages go through the real format; views join its tab.
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: Stand-ins for the game: frames that keep text, scripts and shown state; a server clock; a realm clock.
local function Fake()
	local o = { scripts = {} }
	return setmetatable(o, { __index = function(_, k)
		if k == "SetText" then return function(self, t) self.text = t end end
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		if k == "SetShown" then return function(self, on) self.shown = on end end
		if k == "SetEnabled" then return function(self, on) self.enabled = on end end
		return function() return Fake() end
	end })
end
function CreateFrame() return Fake() end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end, NewTicker = function() end }
local function RunTimers() local t = timers; timers = {}; for _, fn in ipairs(t) do fn() end end
function GetTime() return 0 end
local server = os.time({ year = 2026, month = 12, day = 20, hour = 12 })
function GetServerTime() return server end
C_ChatInfo = { SendAddonMessage = function() return 0 end }
local me = "Me Myself"
function GetUnitName() return me end
function JoinTemporaryChannel() end
function GetChannelName() return 0 end
function LeaveChannelByName() end

local realm = { y = 2026, m = 12, d = 20, hour = 12, min = 0 }
local db = {}
local redraws, page, syncHooks = 0, nil, {}
local recSets = {}
local ns = {
	VERSION = "0.1.0",
	InitDB = function() return db end,
	Print = function() end,
	RefreshOpenPage = function() redraws = redraws + 1 end,
	RegisterPage = function(p) page = p end,
	Grades = { DB = function() return { account = "mine" } end },
	Calendar = { Now = function() return realm end },
	Records = { OnSync = function(fn) syncHooks[#syncHooks + 1] = fn end, DB = function() return { sets = recSets } end },
}
assert(loadfile(ADDON_DIR .. "Comms.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_DIR .. "Community.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local S, C, K = ns.Season, ns.Comms, ns.Community
check("handlers, user hook and sync hook registered", C.handlers.P == S.OnStanding and C.handlers.F == S.OnFind
	and syncHooks[#syncHooks] == S.OnSync)
check("views added to the Community tab", #K.views == 3 and K.views[2].id == "season" and K.views[3].id == "hall"
	and K.views[3].title == "Hall of Fame")

-- ---------------------------------------------------------------------------------------------
-- Months
-- ---------------------------------------------------------------------------------------------

check("month key", S.MonthKey({ y = 2026, m = 12, d = 31 }) == "2026-12" and S.MonthKey({ y = 2027, m = 1, d = 1 }) == "2027-01")
check("month name", S.MonthName("2026-12") == "December 2026" and S.MonthName("2027-01") == "January 2027")
check("days in month, leap Februaries", S.DaysIn(2024, 2) == 29 and S.DaysIn(2026, 2) == 28 and S.DaysIn(2000, 2) == 29
	and S.DaysIn(1900, 2) == 28 and S.DaysIn(2026, 4) == 30)
check("days left", S.LeftText({ y = 2026, m = 12, d = 20 }) == "11 days left" and S.LeftText({ y = 2026, m = 12, d = 30 }) == "1 day left"
	and S.LeftText({ y = 2026, m = 12, d = 31 }) == "last day" and S.LeftText({ y = 2024, m = 2, d = 28 }) == "1 day left")

-- ---------------------------------------------------------------------------------------------
-- Points, places, ordinals
-- ---------------------------------------------------------------------------------------------

check("piece points: grade / 10 rounded", S.PiecePoints(94) == 9 and S.PiecePoints(95) == 10 and S.PiecePoints(100) == 10)
check("piece points: at least 1", S.PiecePoints(0) == 1 and S.PiecePoints(4) == 1)
check("Masterwork adds 10", S.RollPoints({ g = 80, mw = true }) == 18 and S.RollPoints({ g = 80 }) == 8)
check("ordinals", S.Ordinal(1) == "1st" and S.Ordinal(2) == "2nd" and S.Ordinal(3) == "3rd" and S.Ordinal(4) == "4th"
	and S.Ordinal(11) == "11th" and S.Ordinal(12) == "12th" and S.Ordinal(13) == "13th" and S.Ordinal(21) == "21st"
	and S.Ordinal(102) == "102nd" and S.Ordinal(111) == "111th")
local entries = {
	a = { acct = "a", name = "Ann", points = 50, at = 10 }, b = { acct = "b", name = "Bob", points = 80, at = 30 },
	c = { acct = "c", name = "Cy", points = 50, at = 5 }, z = { acct = "z", name = "Zero", points = 0, at = 1 },
}
local ranked = S.Ranked(entries)
check("ranked: most points first, earlier date breaks ties, no zeros", #ranked == 3 and ranked[1].acct == "b"
	and ranked[2].acct == "c" and ranked[3].acct == "a")
check("place", select(1, S.Place(ranked, "a")) == 3 and select(2, S.Place(ranked, "a")) == 3 and S.Place(ranked, "nobody") == nil)
check("newer standing replaces older", S.MergeEntry(entries, { acct = "a", name = "Ann", points = 60, at = 11 }) and entries.a.points == 60)
check("older standing changes nothing", not S.MergeEntry(entries, { acct = "a", name = "Ann", points = 99, at = 9 }) and entries.a.points == 60)
check("card text", S.CardText(3, 7, 142) == "Season: 3rd of 7, 142 points" and S.CardText(nil, 0, 0) == "Season: no points yet")
local lines = S.StandingLines(ranked, "c", 2)
check("standing lines, own in gold, cut to max", #lines == 2 and lines[1] == "1. Bob \194\183 80 points"
	and lines[2] == "|cffffd1002. Cy \194\183 50 points|r", lines[2])
check("own text", S.OwnText({ points = 30, pieces = 12, mw = 1, records = { k = true } }) == "30 points: 12 pieces, 1 Masterwork, 1 record")

-- ---------------------------------------------------------------------------------------------
-- The Hall: archiving, finds, holders
-- ---------------------------------------------------------------------------------------------

local hall = { seasons = {}, finds = {} }
check("archive keeps the top 3", S.Archive(hall, "2026-11", S.Ranked({
	a = { acct = "a", name = "Ann", points = 5, at = 1 }, b = { acct = "b", name = "Bob", points = 9, at = 1 },
	c = { acct = "c", name = "Cy", points = 7, at = 1 }, d = { acct = "d", name = "Dee", points = 1, at = 1 } }))
	and #hall.seasons[1].top == 3 and hall.seasons[1].top[1].name == "Bob" and hall.seasons[1].top[3].name == "Ann")
check("a month is archived once", not S.Archive(hall, "2026-11", S.Ranked({ x = { acct = "x", name = "X", points = 99, at = 1 } })))
check("an empty season isn't archived", not S.Archive(hall, "2026-10", {}))
S.Archive(hall, "2026-12", S.Ranked({ x = { acct = "x", name = "X", points = 4, at = 1 } }))
check("newest season first", hall.seasons[1].month == "2026-12")
local wl = S.WinnerLines(hall.seasons)
check("winner lines", wl[1] == "December 2026" and wl[2] == "  1. X \194\183 4" and wl[3] == "November 2026"
	and wl[4] == "  1. Bob \194\183 9", wl[4])
check("find added", S.AddFind(hall.finds, { name = "Ann", acct = "a", id = 5, item = "Gloves", at = 100 }))
check("the same find twice is kept once", not S.AddFind(hall.finds, { name = "Ann", acct = "a", id = 5, item = "Gloves", at = 100 }))
S.AddFind(hall.finds, { name = "Bob", acct = "b", id = 6, item = "Boots", at = 300 })
S.AddFind(hall.finds, { name = "Cy", acct = "c", id = 7, item = "Belt", at = 200 })
check("finds newest first", hall.finds[1].item == "Boots" and hall.finds[2].item == "Belt" and hall.finds[3].item == "Gloves")
for i = 1, 60 do S.AddFind(hall.finds, { name = "N", acct = "n", id = 1000 + i, item = "I", at = 1000 + i }) end
check("finds capped at 50", #hall.finds == 50 and hall.finds[1].id == 1060)
check("find line", S.FindLine({ name = "Ann", item = "Gloves", at = server }) == "Ann: Gloves \194\183 Dec 20",
	S.FindLine({ name = "Ann", item = "Gloves", at = server }))
local hl = S.HolderLines({
	k1 = { acct = "a", holder = "Ann", name = "Delta" }, k2 = { acct = "a", holder = "Ann", name = "Alpha" },
	k3 = { acct = "a", holder = "Ann", name = "Gamma" }, k4 = { acct = "a", holder = "Ann", name = "Beta" },
	k5 = { acct = "b", holder = "Bob", name = "Omega" } })
check("record holders, most first, names cut at 3", hl[1] == "Ann: 4 (Alpha, Beta, Delta, ...)" and hl[2] == "Bob: 1 (Omega)", hl[1])

-- ---------------------------------------------------------------------------------------------
-- Received fields
-- ---------------------------------------------------------------------------------------------

local e = S.StandingFrom({ "acct1", "Ann|r", "2026-12", "42", "500" }, "2026-12")
check("standing from fields, text made safe", e and e.acct == "acct1" and e.name == "Ann/r" and e.points == 42 and e.at == 500)
check("a standing for another month is refused", S.StandingFrom({ "a", "Ann", "2026-11", 5, 1 }, "2026-12") == nil)
check("bad points are refused", S.StandingFrom({ "a", "Ann", "2026-12", -1, 1 }, "2026-12") == nil
	and S.StandingFrom({ "a", "Ann", "2026-12", 100001, 1 }, "2026-12") == nil
	and S.StandingFrom({ "a", "Ann", "2026-12", 2.5, 1 }, "2026-12") == nil
	and S.StandingFrom({ "", "Ann", "2026-12", 5, 1 }, "2026-12") == nil and S.StandingFrom(nil, "2026-12") == nil)
local f = S.FindFrom({ "Ann", "a", "123", "Gloves|cff", server - 60 }, server)
check("find from fields", f and f.id == 123 and f.item == "Gloves/cff" and f.at == server - 60)
check("an old or future find is refused", S.FindFrom({ "Ann", "a", 1, "x", server - 32 * 86400 }, server) == nil
	and S.FindFrom({ "Ann", "a", 1, "x", server + 600 }, server) == nil and S.FindFrom({ "Ann", "a", "x", "x", server }, server) == nil)
check("a find with no item name names its number", S.FindFrom({ "Ann", "a", 9, "", server }, server).item == "item 9")

-- ---------------------------------------------------------------------------------------------
-- The game side: rolls, records, season end
-- ---------------------------------------------------------------------------------------------

C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Ann Other")
C.Clear(C.queue)
local d = S.DB()
check("a fresh season", d.season.month == "2026-12" and d.season.points == 0 and d.standings.month == "2026-12")
S.OnRoll({ g = 90, src = "free" }, 1)
check("a free roll earns nothing", S.DB().season.points == 0)
S.OnRoll({ g = 94, src = "drop", at = 1 }, 2, "[Boots]")
S.OnRoll({ g = 42, src = "quest", at = 1 }, 3, "[Cap]")
d = S.DB()
check("real rolls earn grade points", d.season.points == 13 and d.season.pieces == 2 and d.standings.entries.mine.points == 13)
check("standing waits to be sent", #C.queue.items == 0 and #timers == 1)
RunTimers()
check("one standing message after the wait", #C.queue.items == 1 and C.queue.items[1].target == "Ann Other"
	and C.queue.items[1].text:find("^P:mine:Me Myself:2026%-12:13:") ~= nil, C.queue.items[1] and C.queue.items[1].text)
C.Clear(C.queue)
S.OnRoll({ g = 77, mw = true, src = "drop", at = 1 }, 44, "|cffa335ee|Hitem:44::|h[Gloves of Luck]|h|r")
d = S.DB()
check("a Masterwork adds 10 more and counts", d.season.points == 13 + 18 and d.season.mw == 1)
check("a Masterwork is a find in the Hall", d.hall.finds[1].item == "Gloves of Luck" and d.hall.finds[1].name == "Me Myself"
	and d.hall.finds[1].id == 44)
check("the find is sent at once", #C.queue.items == 1 and C.queue.items[1].text:find("^F:Me Myself:mine:44:Gloves of Luck:") ~= nil,
	C.queue.items[1] and C.queue.items[1].text)
RunTimers()
C.Clear(C.queue)
-- WHAT: Records: one taken this month counts once; one dated an earlier month doesn't.
S.OnRecordsWon({ { key = "set:1", at = server }, { key = "set:2", at = os.time({ year = 2026, month = 11, day = 3, hour = 12 }) } })
check("a record taken this month adds 20", S.DB().season.points == 51 and S.DB().season.records["set:1"])
S.OnRecordsWon({ { key = "set:1", at = server + 10 } })
check("the same set's record again doesn't", S.DB().season.points == 51)
RunTimers()
C.Clear(C.queue)
check("card line", S.CardLine() == "Season: 1st of 1, 51 points", S.CardLine())

-- WHAT: Standings from others: this month's, newest, never over this account's own.
S.OnStanding("Ann Other", { "ann", "Ann Other", "2026-12", "80", tostring(server) })
S.OnStanding("Ann Other", { "bob", "Bob Builder", "2026-12", "20", tostring(server) })
S.OnStanding("Ann Other", { "mine", "Me Myself", "2026-12", "999", tostring(server + 5) })
S.OnStanding("Ann Other", { "cy", "Cy Third", "2026-11", "500", tostring(server) })
check("standings merged: own kept, other months refused", S.CardLine() == "Season: 2nd of 3, 51 points", S.CardLine())
S.OnFind("Ann Other", { "Ann Other", "ann", "77", "Belt of Wonder", tostring(server - 5) })
check("a received find goes into the Hall", S.DB().hall.finds[2].item == "Belt of Wonder")

-- WHAT: The sync answer: standings (most points first) then finds, to the asker.
C.Clear(C.queue)
S.OnSync("Cat Newcomer")
local kinds = {}
for _, q in ipairs(C.queue.items) do kinds[#kinds + 1] = q.text:sub(1, 1) end
check("sync answer: 3 standings then 2 finds", table.concat(kinds) == "PPPFF" and C.queue.items[1].target == "Cat Newcomer"
	and C.queue.items[1].text:find("^P:ann:") ~= nil, table.concat(kinds))
-- WHAT: The round trip: the answer fed back into a fresh client's board.
local answer = {}
for _, q in ipairs(C.queue.items) do answer[#answer + 1] = q.text end
C.Clear(C.queue)
local saved = db
db = {}
for _, text in ipairs(answer) do C.OnMessage("CCodex", text, "WHISPER", "Ann Other") end
check("round trip: standings and finds arrive", #S.Ranked(S.DB().standings.entries) == 2 and #S.DB().hall.finds == 2,
	#S.Ranked(S.DB().standings.entries))
db = saved
-- WHAT: A newly confirmed user is told this account's standing.
S.OnNewUser("dee", "Dee Fourth")
check("new user told the standing", #C.queue.items == 1 and C.queue.items[1].target == "Dee Fourth"
	and C.queue.items[1].text:find("^P:mine:") ~= nil)
C.Clear(C.queue)

-- WHAT: The month ends: the top 3 go into the Hall, standings and own points start again.
realm = { y = 2027, m = 1, d = 1, hour = 0, min = 5 }
d = S.DB()
check("new month: last month's top 3 in the Hall", d.hall.seasons[1].month == "2026-12" and #d.hall.seasons[1].top == 3
	and d.hall.seasons[1].top[1].name == "Ann Other" and d.hall.seasons[1].top[2].name == "Me Myself"
	and d.hall.seasons[1].top[2].points == 51)
check("new month: standings and points start again", d.standings.month == "2027-01" and next(d.standings.entries) == nil
	and d.season.points == 0 and d.season.month == "2027-01" and next(d.season.records) == nil)
check("new month: finds are kept", #d.hall.finds == 2)
check("card line in a new month", S.CardLine() == "Season: no points yet")
S.OnStanding("Ann Other", { "ann", "Ann Other", "2026-12", "90", tostring(server + 60) })
check("last month's standing is refused now", next(S.DB().standings.entries) == nil)
realm = { y = 2026, m = 12, d = 31, hour = 23, min = 59 }
check("one minute before: still December", S.MonthKey(S.Now()) == "2026-12")
realm = { y = 2027, m = 1, d = 1, hour = 0, min = 5 }

-- ---------------------------------------------------------------------------------------------
-- The views
-- ---------------------------------------------------------------------------------------------

local frame = Fake()
page.Build(frame)
check("tab opens on the noticeboard", frame.view == "board" and K.views[1].button.enabled == false
	and K.views[2].frame.shown == false)
K.views[2].button.scripts.OnClick()
check("Season button shows the season view", frame.view == "season" and K.views[2].frame.shown == true
	and K.views[1].frame.shown == false and K.views[2].button.enabled == false)
check("season view: title and empty table", frame.sTitle.text == "January 2027 season \194\183 30 days left"
	and frame.sRows.text:find("^No points yet") ~= nil, frame.sTitle.text)
S.OnRoll({ g = 60, src = "drop", at = 1 }, 9, "[Hat]")
page.Refresh(frame)
check("season view: own points and place", frame.sOwn.text == "Your season: 6 points: 1 piece, 0 Masterwork, 0 records \194\183 1st of 1"
	and frame.sRows.text == "|cffffd1001. Me Myself \194\183 6 points|r", frame.sOwn.text)
K.views[3].button.scripts.OnClick()
recSets.k = { acct = "a", holder = "Ann", name = "Alpha" }
page.Refresh(frame)
check("hall view: winners, finds, holders", frame.hCols[1].text:find("^December 2026\n  1%. Ann Other") ~= nil
	and frame.hCols[2].text:find("Me Myself: Gloves of Luck", 1, true) ~= nil and frame.hCols[3].text == "Ann: 1 (Alpha)",
	frame.hCols[1].text)
recSets.k = nil
db.hall = { seasons = {}, finds = {} }
page.Refresh(frame)
check("hall view: empty lists say so", frame.hCols[1].text == "No season has ended yet." and frame.hCols[2].text == "No Masterwork found yet."
	and frame.hCols[3].text == "No realm records known yet.")
frame.hCols[1].text = "stale"
frame.scripts.OnUpdate(frame, 30)
check("the 30 s redraw fills the open view", frame.hCols[1].text == "No season has ended yet.")

-- WHAT: An item counts once per season: a repeat adds only what it improves on; every Masterwork is still a find.
check("gain: new item, worse repeat, better repeat", S.Gain({ g = 50 }, nil) == 5 and S.Gain({ g = 40 }, 5) == 0
	and S.Gain({ g = 80 }, 5) == 3 and S.Gain({ g = 80, mw = true }, 8) == 10)
local before = S.DB().season.points
S.OnRoll({ g = 30, src = "vendor", at = 1 }, 9, "[Hat]")
check("a worse copy of the same item earns nothing", S.DB().season.points == before and S.DB().season.pieces == 1)
S.OnRoll({ g = 90, src = "drop", at = 1 }, 9, "[Hat]")
check("a better copy adds the difference", S.DB().season.points == before + 3 and S.DB().season.pieces == 1, S.DB().season.points)
local finds = #S.DB().hall.finds
S.OnRoll({ g = 90, mw = true, src = "drop", at = 1 }, 9, "[Hat]")
check("a Masterwork repeat: +10 and still a find", S.DB().season.points == before + 13 and #S.DB().hall.finds == finds + 1
	and S.DB().season.mw == 1)
server = server + 60
S.OnRoll({ g = 90, mw = true, src = "drop", at = 2 }, 9, "[Hat]")
check("the same Masterwork again: no points, a new find", S.DB().season.points == before + 13 and #S.DB().hall.finds == finds + 2)
realm = { y = 2027, m = 2, d = 1, hour = 0, min = 0 }
S.OnRoll({ g = 30, src = "vendor", at = 1 }, 9, "[Hat]")
check("a new season counts the item again", S.DB().season.points == 3 and S.DB().season.pieces == 1)

print(passes .. " passed, " .. fails .. " failed")
