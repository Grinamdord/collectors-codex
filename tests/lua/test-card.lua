-- Tests for Card.lua: the collection score, rank, best sets, header and chat line.
-- Usage: node tests/lua/run.js test-card.lua addon/CollectorsCodex/Card.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: Window.lua's page registration, recorded. WHY: Card.lua registers itself when it loads.
local registered
local ns = { RegisterPage = function(p) registered = p end }
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local C = ns.Card

check("page registered as the card", registered and registered.id == "card" and registered.title == "Card"
	and not registered.noTab and type(registered.Build) == "function" and type(registered.Refresh) == "function")

-- WHAT: A set with `n` pieces (item numbers base+1..base+n, all with a look). WHY: Summarize reads pieces for the
--       Masterwork tie-break only; the grade comes from the fake gradeOf below.
local function Set(name, base, n)
	local s = { name = name, key = name, pieces = {} }
	for i = 1, n do s.pieces[i] = { id = base + i, ap = 1 } end
	return s
end

-- WHAT: A fake set-grade function from a table of name -> summary. WHY: Keeps the card's tests apart from the
--       grade engine's, which has its own tests.
local function GradeOf(byName) return function(s) return byName[s.name] end end

-- ---------------------------------------------------------------------------------------------
-- Score (the owner's formula)
-- ---------------------------------------------------------------------------------------------

check("score: nothing yet", C.Score({ finished = 0, editions = {}, pieces = 0 }) == 0)
-- WHAT: The owner's collection when the formula was picked: 16 finished (9 Silver, 7 Bronze), 246 graded pieces.
check("score: the owner's example is 451", C.Score({ finished = 16, editions = { Silver = 9, Bronze = 7 }, pieces = 246 }) == 451)
check("score: each edition's bonus", C.Score({ finished = 4, editions = { Bronze = 1, Silver = 1, Gold = 1, Masterwork = 1 }, pieces = 0 })
	== 40 + 0 + 5 + 15 + 30)
check("score: pieces alone count", C.Score({ finished = 0, editions = {}, pieces = 12 }) == 12)

-- ---------------------------------------------------------------------------------------------
-- Rank
-- ---------------------------------------------------------------------------------------------

local r = C.Rank(0)
check("rank 1 at zero", r.rank == 1 and r.title == "Rummager" and r.nextTitle == "Gatherer" and r.toNext == 25)
r = C.Rank(451)
check("451 is rank 5 Curator", r.rank == 5 and r.title == "Curator" and r.nextTitle == "Archivist" and r.toNext == 249)
r = C.Rank(400)
check("a threshold reaches its rank", r.rank == 5 and r.toNext == 300)
r = C.Rank(399)
check("one short stays below", r.rank == 4 and r.title == "Collector" and r.toNext == 1)
r = C.Rank(99999)
check("top rank has no next", r.rank == 12 and r.title == "Living Legend" and r.nextTitle == nil and r.toNext == nil)
check("twelve titles, ascending", #C.TABLE.ranks == 12 and (function()
	for i = 2, #C.TABLE.ranks do if C.TABLE.ranks[i][1] <= C.TABLE.ranks[i - 1][1] then return false end end
	return true
end)())

-- ---------------------------------------------------------------------------------------------
-- Summarize and best sets
-- ---------------------------------------------------------------------------------------------

local sets = {
	Set("Alpha", 100, 4), Set("Beta", 200, 4), Set("Gamma", 300, 4), Set("Delta", 400, 4),
	Set("Eps", 500, 4), Set("Zeta", 600, 4), Set("Eta", 700, 4), Set("Unfinished", 800, 4), Set("Ungraded", 900, 4),
}
local grades = {
	Alpha = { finished = true, grade = 72, edition = "Silver" },
	Beta = { finished = true, grade = 90, edition = "Gold" },
	Gamma = { finished = true, grade = 72, edition = "Silver" },
	Delta = { finished = true, grade = 40, edition = "Bronze" },
	Eps = { finished = true, grade = 96, edition = "Masterwork" },
	Zeta = { finished = true, grade = 55, edition = "Silver" },
	Eta = { finished = true, grade = 30, edition = "Bronze" },
	Unfinished = { finished = false, grade = 99 },
	Ungraded = { finished = true },
}
-- WHAT: Saved grades: Gamma has one Masterwork piece (beats Alpha at the same grade); 5 records in all.
local records = { [101] = { g = 70 }, [102] = { g = 74 }, [301] = { g = 72, mw = true }, [302] = { g = 72 }, [9999] = { g = 50 } }

local sum = C.Summarize(sets, GradeOf(grades), records)
check("finished counts every finished set, graded or not", sum.finished == 8, sum.finished)
check("unfinished sets aren't finished", sum.finished == 8)
check("editions counted", sum.editions.Silver == 3 and sum.editions.Bronze == 2 and sum.editions.Gold == 1
	and sum.editions.Masterwork == 1)
check("graded pieces count every saved grade", sum.pieces == 5, sum.pieces)
check("a finished set with no grade isn't in the graded list", #sum.graded == 7, #sum.graded)

local best = C.Best(sum.graded)
local names = {}
for i, e in ipairs(best) do names[i] = e.set.name end
check("best: six, highest grade first, Masterwork pieces break a tie", table.concat(names, ",") == "Eps,Beta,Gamma,Alpha,Zeta,Delta",
	table.concat(names, ","))
check("best: an unfinished set never appears, however high", not table.concat(names, ","):find("Unfinished"))
check("best: Masterwork pieces counted", best[3].mw == 1 and best[4].mw == 0)
check("best: the input list is left as it was", sum.graded[1].set.name == "Alpha")
check("best: fewer sets than six", #C.Best({ sum.graded[1] }) == 1 and #C.Best({}) == 0)
-- WHAT: Same grade and Masterwork count: by name. WHY: The choice must be the same every time the page opens.
local tie = C.Best({ { set = { name = "B" }, grade = 50, mw = 0 }, { set = { name = "A" }, grade = 50, mw = 0 } })
check("best: full ties go by name", tie[1].set.name == "A")

-- ---------------------------------------------------------------------------------------------
-- Model, header and chat line
-- ---------------------------------------------------------------------------------------------

local m = C.Model(sets, GradeOf(grades), records)
-- WHAT: 8 finished x 10 + editions (3 Silver x 5 + 1 Gold x 15 + 1 Masterwork x 30) + 5 pieces.
check("model score", m.score == 80 + 15 + 15 + 30 + 5, m.score)
check("model rank", m.rank.rank == 3 and m.rank.title == "Hoarder", m.rank.title)
local h = C.Header(m)
check("header title", h.title == "Rank 3 \194\183 Hoarder", h.title)
check("header score line", h.score == "145 points \194\183 105 to Collector", h.score)
check("header stats, best edition first", h.stats == "8 sets finished: 1 Masterwork, 1 Gold, 3 Silver, 2 Bronze \194\183 5 pieces graded", h.stats)
local empty = C.Model({}, GradeOf({}), {})
local he = C.Header(empty)
check("header for a new collector", he.title == "Rank 1 \194\183 Rummager" and he.stats == "0 sets finished \194\183 0 pieces graded", he.stats)
check("header at the top rank", C.Header({ score = 7000, rank = C.Rank(7000), summary = { finished = 1, editions = {}, pieces = 1 } }).score
	== "7000 points \194\183 top rank")

local line = C.ChatLine(m.rank, m.score, m.summary, m.best)
local prefix = "[Collector's Codex] Rank 3 Hoarder, 145 pts, 8 sets finished (1 Masterwork, 1 Gold, 3 Silver, 2 Bronze)."
check("chat line wording", line:sub(1, #prefix) == prefix, line)
check("chat line lists best sets", line:find(" Best: Eps Masterwork 96, Beta Gold 90", 1, true))
check("chat line has no code characters", not line:find("|", 1, true))
check("chat line without finished sets", C.ChatLine(empty.rank, empty.score, empty.summary, empty.best)
	== "[Collector's Codex] Rank 1 Rummager, 0 pts, 0 sets finished.")
check("chat line: one set reads singular", C.ChatLine(C.Rank(10), 10, { finished = 1, editions = {} }, {}):find("1 set finished.", 1, true))

-- WHAT: Long set names: the line stops before 255 characters, at a whole set. WHY: Chat cuts longer lines.
local long = {}
for i = 1, 6 do long[i] = { set = { name = string.rep("N", 60) .. i }, edition = "Gold", grade = 80 } end
local ll = C.ChatLine(m.rank, m.score, m.summary, long)
check("chat line fits in 255 characters", #ll <= 255, #ll)
check("chat line cut at a whole set", ll:sub(-8) == " Gold 80" and ll:find("N1 Gold 80", 1, true) and not ll:find("N6", 1, true), ll)
-- WHAT: A "|" in a set name. WHY: It would start a chat code; it becomes "/".
local piped = C.ChatLine(m.rank, m.score, m.summary, { { set = { name = "A|B" }, edition = "Gold", grade = 80 } })
check("chat line: '|' in a name becomes '/'", piped:find("A/B Gold 80", 1, true) and not piped:find("|", 1, true))

-- ---------------------------------------------------------------------------------------------
-- Sharing with other players (issue #11)
-- ---------------------------------------------------------------------------------------------

check("updated: latest first or best date", C.Updated({ [1] = { first = 10, best = 50 }, [2] = { first = 70, best = 70 },
	[3] = { first = 5 } }, 1) == 70)
check("updated: install time when nothing is graded", C.Updated({}, 1234) == 1234 and C.Updated(nil, 9) == 9)

local fields = C.SummaryFields(m, 1700000000, 7)
local card = C.ParseSummary(fields)
check("summary round trip: numbers", card and card.updated == 1700000000 and card.score == m.score and card.rank == 3
	and card.title == "Hoarder" and card.finished == 8 and card.pieces == 5 and card.alts == 7)
check("summary round trip: editions", card.editions.Masterwork == 1 and card.editions.Gold == 1 and card.editions.Silver == 3
	and card.editions.Bronze == 2)
check("summary round trip: best sets in order", #card.best == 6 and card.best[1].name == "Eps" and card.best[1].key == "Eps"
	and card.best[1].edition == "Masterwork" and card.best[1].grade == 96 and card.best[3].mw == 1)
-- WHAT: Through the real message format: escaped, packed, then decoded as the receiver does.
local stubComms = {}
do
	local env = setmetatable({}, { __index = _G })
	local cns = { VERSION = "0.1.0", InitDB = function() return {} end, Print = function() end }
	CreateFrame = CreateFrame or function() return { RegisterEvent = function() end, SetScript = function() end } end
	local ok = pcall(function() assert(loadfile(ADDON_DIR .. "Comms.lua"))("CollectorsCodex", cns) end)
	stubComms = ok and cns.Comms or nil
end
if stubComms then
	m.best[2].set.name = "Odd: 50% | name"
	local text = stubComms.Pack("C", table.unpack(C.SummaryFields(m, 1, 0)))
	local kind, f2 = stubComms.Decode(text)
	local back = C.ParseSummary(f2)
	check("summary survives the message format; a received '|' shows as '/'", kind == "C" and back.best[2].name == "Odd: 50% / name"
		and #text < 400, #text)
	m.best[2].set.name = "Beta"
end
local odd = C.ParseSummary({ "1", 1, 1, 1, "|TInterface\\Icon:0|t King", 1, 0, 0, 0, 0, 1, 1, 1,
	"k", string.rep("x", 100) .. "|r", "Gold", 80, 0 })
check("received text: no code characters, cut at 64", odd and not odd.title:find("|", 1, true)
	and #odd.best[1].name == 64 and not odd.best[1].name:find("|", 1, true), odd and odd.title)
check("a wrong format is refused", C.ParseSummary({ "9", 1, 2 }) == nil and C.ParseSummary(nil) == nil)
check("missing numbers are refused", C.ParseSummary({ "1", "x", 1, 1, "T", 1, 0, 0, 0, 0, 0, 0, 0 }) == nil)
local few = C.ParseSummary({ "1", 5, 10, 1, "Rummager", 0, 0, 0, 0, 0, 3, 1, 0 })
check("a card with no best sets", few and #few.best == 0 and few.pieces == 3 and few.updated == 5)

-- WHAT: Set details: only pieces with a look; grade, Masterwork and owned per piece.
local s1 = { key = "set:1", name = "Alpha", pieces = { { id = 11, ap = 1 }, { id = 12, ap = 1 }, { id = 13 }, { id = 14, ap = 2 } } }
local sf = C.SetFields(s1, { [11] = { g = 82, mw = true }, [14] = { g = 40 } }, function(p) return p.id ~= 12 end)
local set = C.ParseSet(sf)
check("set round trip", set and set.key == "set:1" and set.name == "Alpha" and #set.pieces == 3)
check("set pieces: grade, Masterwork, owned", set.pieces[1].id == 11 and set.pieces[1].g == 82 and set.pieces[1].mw
	and set.pieces[1].owned and set.pieces[2].g == nil and not set.pieces[2].owned and set.pieces[3].g == 40
	and not set.pieces[3].mw)
check("a piece without a look isn't sent", set.pieces[3].id == 14)
check("an empty set answer is refused", C.ParseSet({ "" }) == nil and C.ParseSet(nil) == nil)

-- WHAT: Realm records held add to the score and are kept on the model (#12).
check("score: each record held adds 20", C.Score({ finished = 0, editions = {}, pieces = 0, records = 3 }) == 60)
local mr = C.Model(sets, GradeOf(grades), records, { { name = "A" }, { name = "B" } })
check("model counts records held", mr.summary.records == 2 and mr.score == m.score + 40 and #mr.held == 2)
check("model without records", C.Model(sets, GradeOf(grades), records).summary.records == 0
	and #C.Model(sets, GradeOf(grades), records).held == 0)

-- WHAT: The streak and today's line (#13), with a stand-in calendar, on a built page whose widgets are fakes that
--       keep their text and scripts; the lines redraw every TODAY_TICK seconds while the page shows.
local function Fake()
	local o = { scripts = {} }
	return setmetatable(o, { __index = function(_, k)
		if k == "SetText" then return function(self, t) self.text = t end end
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		return function() return Fake() end
	end })
end
local oldCreate = CreateFrame
CreateFrame = function() return Fake() end
local page = Fake()
registered.Build(page)
CreateFrame = oldCreate
local calls = 0
ns.Calendar = {
	Today = function() calls = calls + 1; return { day = 9 } end,
	DB = function() return { count = 4 } end,
	StreakText = function(st, day) return "Daily streak: " .. st.count .. " days (day " .. day .. ")" end,
	CardLine = function() return "Today: Duskwood (Commission, not done)" end,
}
C.FillToday(page)
check("card shows the streak", page.streak.text == "Daily streak: 4 days (day 9)", page.streak.text)
ns.Season = { CardLine = function() return "Season: 3rd of 7, 142 points" end }
C.FillToday(page)
check("card shows the season after the streak (#15)", page.streak.text == "Daily streak: 4 days (day 9) \194\183 Season: 3rd of 7, 142 points",
	page.streak.text)
ns.Season = nil
C.FillToday(page)
check("card shows today's goals", page.today.text == "Today: Duskwood (Commission, not done)")
calls = 0
page.scripts.OnUpdate(page, C.TODAY_TICK - 1)
check("the lines wait for the tick", calls == 0)
page.scripts.OnUpdate(page, 1)
check("the lines redraw on the tick", calls == 1)
ns.Calendar = nil
C.FillToday(page)
check("without Calendar.lua the lines are empty", page.streak.text == "" and page.today.text == "")

print(passes .. " passed, " .. fails .. " failed")
