-- Tests for Calendar.lua: the day count, the picks for fixed dates (the same on every client), the hot zone windows
-- and time left, the streak rules, the page and report texts, and completing the Commission.
-- Usage: node tests/lua/run.js test-calendar.lua addon/CollectorsCodex/Calendar.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: Stand-ins for the game: a fixed realm clock, the saved data, chat and the page redraw.
local now = { year = 2026, month = 12, monthDay = 22, hour = 13, minute = 5 }
C_DateAndTime = { GetCurrentCalendarTime = function() return now end }
local db, printed, redraws = {}, {}, 0
local ns = {
	InitDB = function() return db end,
	Print = function(s) printed[#printed + 1] = s end,
	RefreshOpenPage = function() redraws = redraws + 1 end,
}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local K = ns.Calendar
local function T(y, m, d, hour, min) return { y = y, m = m, d = d, hour = hour or 0, min = min or 0 } end

-- ---------------------------------------------------------------------------------------------
-- Day count
-- ---------------------------------------------------------------------------------------------

check("day 0 is 1970-01-01", K.DayNumber(1970, 1, 1) == 0)
check("2026-12-22", K.DayNumber(2026, 12, 22) == 20809, K.DayNumber(2026, 12, 22))
check("year end runs on", K.DayNumber(2027, 1, 1) == K.DayNumber(2026, 12, 31) + 1)
check("leap day runs on", K.DayNumber(2024, 2, 29) == K.DayNumber(2024, 2, 28) + 1
	and K.DayNumber(2024, 3, 1) == K.DayNumber(2024, 2, 29) + 1)
check("no leap day in 2026", K.DayNumber(2026, 3, 1) == K.DayNumber(2026, 2, 28) + 1)
check("month end runs on", K.DayNumber(2026, 5, 1) == K.DayNumber(2026, 4, 30) + 1)

-- ---------------------------------------------------------------------------------------------
-- Picks for fixed dates
-- ---------------------------------------------------------------------------------------------

check("33 zones, no starting zone", #K.ZONES == 33)
for _, z in ipairs(K.ZONES) do
	check("not a starting zone: " .. z, z ~= "Elwynn Forest" and z ~= "Durotar" and z ~= "Teldrassil"
		and z ~= "Dun Morogh" and z ~= "Mulgore" and z ~= "Tirisfal Glades")
end
-- WHAT: Picks worked out separately, in JavaScript doubles like the game's numbers. WHY: Pins the hash, so a change
--       that would give players on different versions different picks fails here first.
local a = K.At(T(2026, 12, 22, 0, 0))
check("2026-12-22 Commission", a.commission == "Duskwood", a.commission)
check("2026-12-22 00:00 hot zone", a.hot == "Silithus" and a.slot == 0 and a.left == 120, a.hot)
local b = K.At(T(2026, 12, 22, 13, 5))
check("same day, same Commission", b.commission == "Duskwood")
check("13:05 hot zone and time left", b.hot == "Badlands" and b.slot == 6 and b.left == 55, b.hot .. " " .. b.left)
local c = K.At(T(2027, 1, 1))
check("2027-01-01 picks", c.commission == "Silverpine Forest" and c.hot == "Desolace", c.commission .. "/" .. c.hot)
local d = K.At(T(2024, 2, 29, 23, 59))
check("2024-02-29 23:59 picks", d.commission == "Darkshore" and d.hot == "Searing Gorge" and d.slot == 11 and d.left == 1)
check("the same moment twice gives the same picks", K.At(T(2026, 12, 22, 13, 5)).hot == b.hot)
check("hash is the same for the same text", K.Hash("C:2026-12-22") == K.Hash("C:2026-12-22"))

-- WHAT: A year of days and windows. WHY: The hot zone never equals the Commission, and the picks spread out.
local seen, clash = {}, 0
for day = 0, 364 do
	local y, m, dd = 2026, 1, 1 + day
	local lens = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
	while dd > lens[m] do dd = dd - lens[m]; m = m + 1 end
	for hour = 0, 22, 2 do
		local p = K.At(T(y, m, dd, hour))
		if p.hot == p.commission then clash = clash + 1 end
		if hour == 0 then seen[p.commission] = true end
	end
end
local distinct = 0
for _ in pairs(seen) do distinct = distinct + 1 end
check("hot zone never the Commission", clash == 0, clash)
check("a year's Commissions use most zones", distinct >= 25, distinct)

-- ---------------------------------------------------------------------------------------------
-- Windows and time left
-- ---------------------------------------------------------------------------------------------

check("01:59 is the first window, 1 minute left", K.At(T(2026, 12, 22, 1, 59)).slot == 0 and K.At(T(2026, 12, 22, 1, 59)).left == 1)
check("02:00 starts the next window", K.At(T(2026, 12, 22, 2, 0)).slot == 1 and K.At(T(2026, 12, 22, 2, 0)).left == 120)
check("a window keeps its hot zone", K.At(T(2026, 12, 22, 2, 0)).hot == K.At(T(2026, 12, 22, 3, 59)).hot)
check("1h 12m left", K.LeftText(72) == "1h 12m left")
check("2h left", K.LeftText(120) == "2h left")
check("45m left", K.LeftText(45) == "45m left")
check("zone names ignore case and ends", K.SameZone(" duskwood", "Duskwood") and not K.SameZone("Duskwood", "Westfall")
	and not K.SameZone(nil, "Duskwood"))

-- ---------------------------------------------------------------------------------------------
-- Streak rules
-- ---------------------------------------------------------------------------------------------

local st = { count = 0, best = 0 }
check("first Commission starts at 1", K.Complete(st, 100) and st.count == 1 and st.best == 1)
check("same day twice counts once", not K.Complete(st, 100) and st.count == 1)
check("next day extends", K.Complete(st, 101) and st.count == 2 and st.best == 2)
check("shown today", K.Current(st, 101) == 2)
check("still shown the next day, before it's done", K.Current(st, 102) == 2)
check("a missed day shows none", K.Current(st, 103) == 0)
check("a missed day starts again at 1", K.Complete(st, 103) and st.count == 1 and st.best == 2)
check("done today", K.Done(st, 103) and not K.Done(st, 104))
check("streak text with best", K.StreakText(st, 103) == "Daily streak: 1 day (best 2)", K.StreakText(st, 103))
check("streak text none yet", K.StreakText({ count = 0, best = 0 }, 5) == "Daily streak: none yet")
check("streak text plural, no best", K.StreakText({ count = 4, best = 4, last = 9 }, 9) == "Daily streak: 4 days")

-- ---------------------------------------------------------------------------------------------
-- Texts
-- ---------------------------------------------------------------------------------------------

local open = { count = 0, best = 0 }
check("card line", K.CardLine(b, open) == "Today: Duskwood (Commission, not done) \194\183 hot zone Badlands, 55m left",
	K.CardLine(b, open))
local doneSt = { count = 1, best = 1, last = b.day }
check("card line done", K.CardLine(b, doneSt):find("(Commission, done)", 1, true) ~= nil)
check("here: elsewhere", K.HereLine(b, open, "Westfall") == "Hot zone: Badlands, 55m left \194\183 Commission: Duskwood",
	K.HereLine(b, open, "Westfall"))
local inHot = K.HereLine(b, open, "Badlands")
check("here: in the hot zone, marked", inHot:find("You're in the hot zone|r, 55m left", 1, true) == 1 + #"|cffffd100", inHot)
local inCom = K.HereLine(b, open, "Duskwood")
check("here: in the Commission zone", inCom:find("Today's Commission is here|r: get a set piece here", 1, true) ~= nil, inCom)
check("here: Commission zone, done", K.HereLine(b, doneSt, "Duskwood"):find("is here|r (done)", 1, true) ~= nil)
check("here: Commission done elsewhere", K.HereLine(b, doneSt, "Westfall"):find("Commission: Duskwood (done)", 1, true) ~= nil)
check("report", K.ReportText(b, open) == "today's Commission: Duskwood (Commission, not done) \194\183 hot zone: Badlands, "
	.. "55m left \194\183 daily streak: none yet.", K.ReportText(b, open))

-- ---------------------------------------------------------------------------------------------
-- The game side
-- ---------------------------------------------------------------------------------------------

local n = K.Now()
check("realm clock read", n.y == 2026 and n.m == 12 and n.d == 22 and n.hour == 13 and n.min == 5)
C_DateAndTime = nil
local f = K.Now()
check("falls back to the computer clock", type(f.y) == "number" and type(f.hour) == "number")
C_DateAndTime = { GetCurrentCalendarTime = function() return now end }
check("today uses the realm clock", K.Today().commission == "Duskwood" and K.Today().hot == "Badlands")

check("a piece elsewhere doesn't count", not K.OnPiece("Westfall", "drop") and #printed == 0)
check("a free roll doesn't count", not K.OnPiece("Duskwood", "free") and #printed == 0)
check("no zone doesn't count", not K.OnPiece(nil, "drop"))
check("a piece in the Commission zone completes it", K.OnPiece("Duskwood", "drop") and db.streak.count == 1)
check("one line printed", printed[1] == "Daily Commission done: Duskwood. Daily streak: 1 day.", printed[1])
check("the open page redrawn", redraws == 1)
check("a second piece the same day is quiet", not K.OnPiece("Duskwood", "quest") and #printed == 1)
now = { year = 2026, month = 12, monthDay = 23, hour = 0, minute = 30 }
local tomorrow = K.Today().commission
check("next day's Commission extends the streak", K.OnPiece(tomorrow, "vendor") and db.streak.count == 2, db.streak.count)
now = { year = 2026, month = 12, monthDay = 25, hour = 9, minute = 0 }
check("the streak shows none after a missed day", K.Current(K.DB(), K.Today().day) == 0)
check("then starts again at 1", K.OnPiece(K.Today().commission, "craft") and db.streak.count == 1 and db.streak.best == 2)
check("report reads the saved streak", K.Report():find("daily streak: 1 day (best 2).", 1, true) ~= nil, K.Report())

print(passes .. " passed, " .. fails .. " failed")
