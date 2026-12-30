-- Tests for Grades.lua: the hash against published values, rolls (same inputs, same grade; spread; Masterwork rate;
-- vendor cap), bands and editions at their edges, the tunable table, keeping the better grade, set grades, and the
-- one-time free roll.
-- Usage: node tests/lua/run.js test-grades.lua addon/CollectorsCodex/Grades.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Saved data and the clock. WHY: The free roll reads the install time and stamps when it ran.
local db = { created = 1796608304 }
local now = 1800000000
function time() return now end
local ns = Test.Namespace { InitDB = function() return db end }
-- WHAT: The real catalogue, for the owned rule set grades use.
assert(loadfile(ADDON_DIR .. "SetCatalogue.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local G = ns.Grades

-- WHAT: The hash. Expected values: FNV-1a 32 published test vectors ("" and "a", "foobar"), MurmurHash3 fmix32(1), and
--       the rest from a JavaScript copy using Math.imul (any language must get the same numbers).
check("FNV-1a published values", G.Fnv1a("") == 2166136261 and G.Fnv1a("a") == 3826002220 and G.Fnv1a("foobar") == 3214735720)
check("fmix32 values", G.Fmix(0) == 0 and G.Fmix(1) == 1364076727 and G.Fmix(4294967295) == 2180083513)
check("hash = fmix32(FNV-1a)", G.Hash("") == 2872998923 and G.Hash("a") == 444641715 and G.Hash("foobar") == 202221276)
check("roll inputs text", G.Inputs("acc1", 2575, "free", 1796608304) == "acc1|2575|free|1796608304")
local r = G.Roll("acc1", 2575, "free", 1796608304)
check("a known roll (same as the JavaScript copy)", r.g == 49 and r.mw == false and r.src == "free" and r.at == 1796608304, r.g)

-- WHAT: Same inputs, same result; any input changed, a new roll.
local r2 = G.Roll("acc1", 2575, "free", 1796608304)
check("same inputs give the same grade and flag", r2.g == r.g and r2.mw == r.mw)
local differ = 0
for _, x in ipairs({ G.Roll("acc2", 2575, "free", 1796608304), G.Roll("acc1", 2576, "free", 1796608304),
	G.Roll("acc1", 2575, "drop", 1796608304), G.Roll("acc1", 2575, "free", 1796608305) }) do
	if x.g ~= r.g then differ = differ + 1 end
end
check("changing any input changes the grade (here all four do)", differ == 4, differ)

-- WHAT: 10,000 rolls: whole numbers 0-100, every band reached, average near 50, Masterwork near 1%, and neighbouring
--       item numbers not stepping by a fixed amount.
local sum, mw, bands, steps, okRange = 0, 0, {}, {}, true
local prev
for id = 1, 10000 do
	local x = G.Roll("acc1", id, "drop", 1796608304)
	if x.g < 0 or x.g > 100 or x.g ~= math.floor(x.g) then okRange = false end
	sum = sum + x.g
	if x.mw then mw = mw + 1 end
	bands[G.Band(x.g)] = true
	if prev then steps[(x.g - prev) % 101] = true end
	prev = x.g
end
local nSteps = 0
for _ in pairs(steps) do nSteps = nSteps + 1 end
check("grades are whole numbers 0-100", okRange)
check("every band is reached", bands.Battered and bands.Worn and bands.Sturdy and bands.Fine and bands.Superb and bands.Pristine)
check("average near 50", sum / 10000 > 47 and sum / 10000 < 53, sum / 10000)
check("Masterwork about 1 in 100", mw >= 60 and mw <= 140, mw)
check("neighbouring items' grades aren't a fixed step apart", nSteps > 90, nSteps)

-- WHAT: Vendor buys: scaled into 0-60, spread out, never Masterwork.
local vmax, vmin, vmw, vhigh = -1, 101, 0, 0
for id = 1, 3000 do
	local x = G.Roll("acc1", id, "vendor", 1796608304)
	vmax, vmin = math.max(vmax, x.g), math.min(vmin, x.g)
	if x.mw then vmw = vmw + 1 end
	if x.g >= 50 then vhigh = vhigh + 1 end
end
check("vendor grades stay within 0-60", vmax == 60 and vmin == 0, vmax)
check("vendor grades never Masterwork", vmw == 0)
check("vendor grades spread out (no pile at the cap)", vhigh > 300 and vhigh < 700, vhigh)

-- WHAT: Bands and editions at their edges.
local function bandsAre(list)
	for g, name in pairs(list) do if G.Band(g) ~= name then return false, g end end
	return true
end
check("band edges", bandsAre({ [0] = "Battered", [19] = "Battered", [20] = "Worn", [39] = "Worn", [40] = "Sturdy",
	[59] = "Sturdy", [60] = "Fine", [79] = "Fine", [80] = "Superb", [94] = "Superb", [95] = "Pristine", [100] = "Pristine" }))
check("edition edges", G.Edition(0) == "Bronze" and G.Edition(49) == "Bronze" and G.Edition(50) == "Silver"
	and G.Edition(74) == "Silver" and G.Edition(75) == "Gold" and G.Edition(94) == "Gold" and G.Edition(95) == "Masterwork"
	and G.Edition(100) == "Masterwork")

-- WHAT: The tunable table: changing it changes the results, nothing else needed.
G.TABLE.vendorCap = 40
local capped = 0
for id = 1, 500 do capped = math.max(capped, G.Roll("acc1", id, "vendor", 1).g) end
G.TABLE.vendorCap = 60
check("a new vendor cap applies", capped == 40, capped)
G.TABLE.editions[2] = { 60, "Silver" }
check("a new edition threshold applies", G.Edition(55) == "Bronze" and G.Edition(60) == "Silver")
G.TABLE.editions[2] = { 50, "Silver" }
G.TABLE.masterwork = 0
local none = 0
for id = 1, 2000 do if G.Roll("acc1", id, "drop", 1).mw then none = none + 1 end end
G.TABLE.masterwork = 0.01
check("a Masterwork chance of 0 gives none", none == 0)

-- WHAT: Keeping the better grade.
local first = G.Keep(nil, { g = 40, mw = false, src = "free", at = 100 })
check("first roll saved with first and best dates", first.g == 40 and first.src == "free" and first.first == 100 and first.best == 100)
local better = G.Keep(first, { g = 70, mw = false, src = "drop", at = 200 })
check("a better roll replaces grade, source and best date, keeps the first date", better.g == 70 and better.src == "drop"
	and better.first == 100 and better.best == 200)
check("the old record is left unchanged", first.g == 40 and first.best == 100)
local worse = G.Keep(better, { g = 30, mw = true, src = "vendor", at = 300 })
check("a worse roll changes nothing (even a Masterwork)", worse.g == 70 and worse.src == "drop" and worse.best == 200 and not worse.mw)
local tie = G.Keep(better, { g = 70, mw = true, src = "quest", at = 400 })
check("same grade with Masterwork wins the tie", tie.mw and tie.src == "quest" and tie.best == 400)
check("same grade without Masterwork doesn't", G.Keep(tie, { g = 70, mw = false, src = "drop", at = 500 }).best == 400)

-- WHAT: The best real (not free-roll) roll is kept apart (issue #12). WHY: Realm records never count free rolls.
check("a free roll has no real grade", first.real == nil)
check("a real roll is the real grade", better.real and better.real.g == 70 and better.real.at == 200)
local hidden = G.Keep(G.Keep(nil, { g = 90, mw = false, src = "free", at = 100 }), { g = 50, mw = false, src = "drop", at = 300 })
check("a lower real roll under a free roll is still kept as real", hidden.g == 90 and hidden.src == "free"
	and hidden.real.g == 50 and hidden.real.at == 300)
local up = G.Keep(hidden, { g = 60, mw = true, src = "craft", at = 400 })
check("a better real roll replaces the real grade", up.g == 90 and up.real.g == 60 and up.real.mw and up.real.at == 400)
check("a worse real roll leaves the real grade", G.Keep(up, { g = 55, mw = false, src = "drop", at = 500 }).real.at == 400)
check("the real grade isn't shared between records", up.real ~= hidden.real and hidden.real.g == 50)

-- WHAT: Set grades: the average of collected pieces' grades, "so far" counts, editions only when finished.
local function p(id, k, ap) return { id = id, k = k, ap = ap == nil and id or ap } end
local s = { pieces = { p(1, 2), p(2, 1), p(3, 0), p(4, 2), { id = 5, k = 2 } } } -- piece 5 has no look
local recs = { [1] = { g = 80 }, [2] = { g = 61 }, [4] = { g = 70 }, [5] = { g = 100 } }
local sg = G.SetGrade(s, recs, "looks")
check("so far: average of collected, graded pieces", sg.grade == 70 and sg.band == "Fine" and sg.graded == 3
	and sg.collected == 3 and sg.total == 4 and not sg.finished and sg.edition == nil, sg.grade)
sg = G.SetGrade(s, recs, "items")
check("items mode leaves shared looks out", sg.collected == 2 and sg.grade == 75)
s.pieces[3].k = 2
recs[3] = { g = 91 }
sg = G.SetGrade(s, recs, "looks")
check("finished: grade rounded and an edition", sg.finished and sg.grade == 76 and sg.edition == "Gold", sg.grade)
sg = G.SetGrade(s, {}, "looks")
check("no graded pieces: no grade, no edition", sg.grade == nil and sg.edition == nil and sg.finished)
check("half up rounding", G.SetGrade({ pieces = { p(1, 2), p(2, 2) } }, { [1] = { g = 74 }, [2] = { g = 75 } }, "looks").grade == 75)
check("piece text", G.Text({ g = 82, mw = false }) == "82 Superb" and G.Text({ g = 12, mw = true }) == "12 Battered, Masterwork"
	and G.Text(nil) == nil)

-- WHAT: The account ID: made once, then kept.
local d = G.DB()
check("account ID is 12 hex digits", type(d.account) == "string" and d.account:match("^%x%x%x%x%x%x%x%x%x%x%x%x$"), d.account)
check("account ID kept", G.DB().account == d.account)

-- WHAT: The free roll.
-- WHAT: The time of GAH's finished scan, as the Album passes it.
local SCAN = 1799000000
check("no catalogue yet: waits, not marked done", G.FreeRoll(nil, SCAN) == nil and d.freeRollAt == nil)
d.pieces[40] = { g = 99, mw = false, src = "drop", first = 1, best = 1 }
local cat = { sets = {
	{ pieces = { p(10, 2), p(11, 1), p(12, 0), { id = 13, k = 2 }, p(40, 2) } }, -- 13 has no look; 40 already graded
	{ pieces = { p(10, 2), p(14, 2) } },                                         -- 10 shared with the first set
} }
-- WHAT: No scan time = GAH's first scan hasn't finished. WHY: Sets from half a scan would lose the rest their roll (#46).
check("an unfinished scan: waits, grades nothing", G.FreeRoll(cat, nil) == nil and d.freeRollAt == nil and d.pieces[10] == nil)
check("still due while it waits", G.FreeRollDue())
local n = G.FreeRoll(cat, SCAN)
check("every collected piece with a look graded once", n == 3 and d.pieces[10] and d.pieces[11] and d.pieces[14], n)
check("uncollected and look-less pieces not graded", d.pieces[12] == nil and d.pieces[13] == nil)
check("a piece already graded keeps its grade", d.pieces[40].g == 99 and d.pieces[40].src == "drop")
local expect = G.Roll(d.account, 10, "free", db.created)
check("free roll = a roll timed at the install time, marked free", d.pieces[10].g == expect.g and d.pieces[10].mw == expect.mw
	and d.pieces[10].src == "free" and d.pieces[10].first == db.created and d.pieces[10].best == db.created)
check("the run is recorded, with its scan", d.freeRollAt == now and d.freeRollScan == SCAN and not G.FreeRollDue())
check("Of reads one piece", G.Of(10) == d.pieces[10] and G.Of(999) == nil)
cat.sets[1].pieces[3].k = 2
check("it never runs again", G.FreeRoll(cat, SCAN) == nil and G.FreeRoll(cat, SCAN + 1) == nil and d.pieces[12] == nil)

-- WHAT: Saved data from 0.1.0, which marked the free roll done without recording a scan (#46). Each case swaps in its own
--       grades table; the one above is put back afterwards.
do
	local keep = db.grades
	local function Old(pieces) db.grades = { account = "0123456789ab", freeRollAt = 1798376109, pieces = pieces }; return db.grades end
	local o = Old({})
	check("0.1.0 roll that graded nothing: runs once more", G.FreeRollDue() and G.FreeRoll(cat, SCAN) == 5 and o.pieces[10].src == "free"
		and o.freeRollScan == SCAN)
	check("and only once", G.FreeRoll(cat, SCAN) == nil)
	-- WHAT: A piece obtained since, but none from the free roll. WHY: The empty roll must still be made good, and the
	--       real grade must not change.
	local real = { g = 7, mw = false, src = "drop", first = 1799500000, best = 1799500000 }
	o = Old({ [10] = real })
	check("a piece obtained since keeps its grade when it reruns", G.FreeRoll(cat, SCAN) == 4 and o.pieces[10] == real and real.g == 7)
	o = Old({ [10] = { g = 50, mw = false, src = "free", first = db.created, best = db.created } })
	check("0.1.0 roll that graded pieces: stays done", not G.FreeRollDue() and G.FreeRoll(cat, SCAN) == nil and o.pieces[11] == nil)
	-- WHAT: Every free grade beaten by a drop since. WHY: The source then says "drop"; only the first date still tells.
	o = Old({ [10] = { g = 90, mw = false, src = "drop", first = db.created, best = 1799500000 } })
	check("beaten free grades still count as a roll that worked", not G.FreeRollDue() and G.FreeRoll(cat, SCAN) == nil)
	-- WHAT: An account with nothing collected. WHY: Its roll is done at 0; it must not rerun and hand out free grades later.
	db.grades = { account = "0123456789ab", pieces = {} }
	check("nothing collected: done at 0, never again", G.FreeRoll({ sets = { { pieces = { p(12, 0) } } } }, SCAN) == 0
		and G.FreeRoll(cat, SCAN) == nil and next(db.grades.pieces) == nil)
	db.grades = keep
end

-- WHAT: Obtaining copies (issue #5). A first copy saves its roll; every later copy keeps the better of the two, the first
--       date stays, and the best date moves only when the new roll wins. WHY: PRD story 15.
-- WHAT: A fixed account ID for this part. WHY: Rolls hash the account; a random one sometimes rolls a first copy no later
--       copy can beat, and the check below needs both a better and a worse copy.
d.account = "0123456789ab"
local roll1, rec1, old1 = G.Obtain(500, "drop", 1800000000)
local want = G.Roll(d.account, 500, "drop", 1800000000)
check("a first copy saves its roll", old1 == nil and rec1.g == want.g and rec1.src == "drop" and rec1.first == 1800000000
	and rec1.best == 1800000000 and roll1.g == want.g and d.pieces[500] == rec1)
local okKeep, better, worse = true, 0, 0
for k = 1, 300 do
	local at = 1800000000 + k * 60
	local before = d.pieces[500]
	local r, rec, old = G.Obtain(500, "quest", at)
	local wins = G.Better(r, before)
	if wins then better = better + 1 else worse = worse + 1 end
	-- WHAT: The kept record is the winner's; the first date never moves.
	if old ~= before or rec.first ~= 1800000000 or d.pieces[500] ~= rec
		or (wins and (rec.g ~= r.g or rec.mw ~= r.mw or rec.src ~= "quest" or rec.best ~= at))
		or (not wins and (rec.g ~= before.g or rec.mw ~= before.mw or rec.src ~= before.src or rec.best ~= before.best)) then
		okKeep = false
	end
end
check("later copies keep the better grade, with first and best dates", okKeep and better > 0 and worse > 0, better .. " better, " .. worse .. " worse")
check("Better: higher grade, or a tie won by Masterwork", G.Better({ g = 5 }, { g = 4 }) and not G.Better({ g = 4 }, { g = 4 })
	and G.Better({ g = 4, mw = true }, { g = 4 }) and not G.Better({ g = 4, mw = true }, { g = 4, mw = true }))
-- WHAT: Vendor copies never pass the cap or get Masterwork, across many items and times.
local vendorOk = true
for id = 1000, 1999 do
	local r = G.Obtain(id, "vendor", 1800000000 + id)
	if r.g > G.TABLE.vendorCap or r.mw then vendorOk = false end
end
check("obtained vendor buys stay at or under the cap, no Masterwork", vendorOk)

Test.Done()
