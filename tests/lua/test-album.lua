-- Tests for Album.lua: filters, sorting, card text, labels, zone line, the cached catalogue and a page refresh.
-- Usage: node tests/lua/run.js test-album.lua addon/CollectorsCodex/Album.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-in frames: every method does nothing except SetText (kept) and the scroll position.
local function Frame()
	local f = { texts = {}, scroll = 0 }
	return setmetatable(f, { __index = function(_, k)
		if k == "SetText" then return function(self, s) self.text = s end end
		if k == "GetVerticalScroll" then return function(self) return self.scroll end end
		if k == "SetVerticalScroll" then return function(self, v) self.scroll = v end end
		if k == "CreateFontString" or k == "CreateTexture" then return function() return Frame() end end
		return function() end
	end })
end
function CreateFrame() return Frame() end

local db = { sets = { minPieces = 4 }, created = 1796608304 }
local page
local printed = {}
local ns = Test.Namespace { InitDB = function() return db end, RegisterPage = function(p) page = p end, ShowPage = function() end,
	Print = function(s) printed[#printed + 1] = s end }
function time() return 1800000000 end
-- WHAT: The real catalogue, grade engine and zone files, loaded beside the Album. WHY: The Album is tested with what it
--       really uses.
assert(loadfile(ADDON_DIR .. "SetCatalogue.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_DIR .. "Grades.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_DIR .. "Zones.lua"))("CollectorsCodex", ns)
-- WHAT: Stand-in readers: GAH's items (counting how often they're copied) and ATT (mode and checker).
local items = Test.Disciple(nil, 1, 11)
local copies, scannedAt, attMode, owned = 0, 100, "looks", {}
local alts = { { level = 14 }, { level = 3 } }
ns.GahBridge = {
	Alts = function() return alts, true end,
	ItemsScannedAt = function() return scannedAt end,
	ItemsSavedMode = function() return false end,
	Items = function() copies = copies + 1; if not items then return nil, {} end; return items, { attCompletionist = false } end,
}
ns.AttBridge = { Mode = function() return attMode end, Checker = function() return function(id) return owned[id] end end }
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local A = ns.Album

-- WHAT: Sets for the pure checks.
local function set(name, armor, total, collected, lo, hi)
	return { name = name, key = name, armor = armor, total = total, collected = collected, minLevel = lo, maxLevel = hi, pieces = {} }
end
local sets = {
	set("Zeta", 1, 4, 4, 5, 8),       -- finished cloth, levels 5-8
	set("Alpha", 3, 8, 2, 25, 32),    -- mail, spans 21-30 and 31-40
	set("Beta", nil, 3, 0, 55, 60),   -- no armour type ("other")
	set("Gamma", 4, 6, 5, 42, 48),    -- plate, one piece left
}
local function names(list) local t = {}; for i, s in ipairs(list) do t[i] = s.name end; return table.concat(t, ",") end
local all = { armor = "all", level = "all", show = "all" }

check("no filter keeps everything", #A.Filter(sets, all) == 4)
check("armour filter", names(A.Filter(sets, { armor = "Mail", level = "all", show = "all" })) == "Alpha")
check("'other' = no armour type", names(A.Filter(sets, { armor = "other", level = "all", show = "all" })) == "Beta")
-- WHAT: Each set in one level group only (incident-004). Alpha spans 25-32 but its own level (28) is in 21-30.
check("a set spanning two ranges is in one group only", names(A.Filter(sets, { armor = "all", level = 3, show = "all" })) == "Alpha"
	and #A.Filter(sets, { armor = "all", level = 4, show = "all" }) == 0)
local function lv(rl) return { rl = rl, il = rl + 5 } end
check("set level = median piece level", A.SetLevel({ pieces = { lv(29), lv(33), lv(31), lv(30), lv(32) } }) == 31)
check("even count: the lower middle", A.SetLevel({ pieces = { lv(29), lv(30), lv(31), lv(32) } }) == 30)
check("one odd piece doesn't move it", A.SetLevel({ pieces = { lv(20), lv(41), lv(41), lv(42) } }) == 41)
check("group of a level", A.GroupOf(1) == 1 and A.GroupOf(30) == 3 and A.GroupOf(31) == 4 and A.GroupOf(60) == 6
	and A.GroupOf(63) == 6 and A.GroupOf(0) == 1)
check("finished filter", names(A.Filter(sets, { armor = "all", level = "all", show = "finished" })) == "Zeta")

check("sort by name", names(A.Sort(A.Filter(sets, all), "name")) == "Alpha,Beta,Gamma,Zeta")
check("sort by most complete", names(A.Sort(A.Filter(sets, all), "complete")) == "Zeta,Gamma,Alpha,Beta")
check("sort by fewest missing, finished last", names(A.Sort(A.Filter(sets, all), "missing")) == "Gamma,Beta,Alpha,Zeta")
check("sort by level", names(A.Sort(A.Filter(sets, all), "level")) == "Zeta,Alpha,Gamma,Beta")

-- WHAT: "Within reach": sets whose lowest level is at most the highest character's level + 5.
check("highest level from alts and the live player", A.HighestLevel(alts, 2) == 14 and A.HighestLevel(alts, 20) == 20
	and A.HighestLevel({}, nil) == 0)
check("reach = highest + 5, none when unknown", A.ReachLevel(14) == 19 and A.ReachLevel(0) == nil)
check("within reach keeps sets starting at or below the reach level",
	names(A.Sort(A.Filter(sets, { armor = "all", level = "reach", show = "all", reach = 25 }), "name")) == "Alpha,Zeta")
check("within reach with no known level keeps everything", #A.Filter(sets, { armor = "all", level = "reach", show = "all" }) == 4)
check("within reach is first, so it's the default", A.OPTIONS.level[1] == "reach" and A.Label("level", "reach") == "Level: Within reach")
check("Forever: the level choices are reach, all and six ranges", #A.OPTIONS.level == 8 and A.OPTIONS.level[8] == 6
	and A.GroupName(6) == "Levels 51\226\128\14760")

local card = A.Card(sets[2])
check("card text", card.name == "Alpha" and card.armor == "Mail" and card.count == "2 / 8" and card.fill == 0.25
	and card.level == "Level 25\226\128\14732" and not card.finished)
check("card for a set with no armour type", A.Card(sets[3]).armor == "Any armour")
check("finished card reads Complete", A.Card(sets[1]).finished == true and A.Card(sets[1]).count == "Complete")

-- WHAT: Cards and tooltip lines with grades (issue #4).
local DOT = " \194\183 "
local gFin = { grade = 82, band = "Superb", finished = true, edition = "Gold", collected = 4, total = 4, graded = 4 }
local gSoFar = { grade = 61, band = "Fine", finished = false, collected = 2, total = 8, graded = 2 }
local cf = A.Card(sets[1], gFin)
check("finished graded card: edition and grade", cf.count == "Gold" .. DOT .. "82" and cf.edition == "Gold", cf.count)
check("finished card with no graded piece still reads Complete", A.Card(sets[1], { finished = true, graded = 0 }).count == "Complete"
	and A.Card(sets[1], { finished = true, graded = 0 }).edition == nil)
local cs = A.Card(sets[2], gSoFar)
check("started card: count and so-far grade, no edition", cs.count == "2 / 8" .. DOT .. "61 so far" and cs.edition == nil, cs.count)
check("ungraded started card unchanged", A.Card(sets[2], { finished = false, graded = 0 }).count == "2 / 8")
check("tooltip line for a finished set", A.GradeLine(gFin) == "Grade 82 (Superb), Gold edition")
check("tooltip line for a started set", A.GradeLine(gSoFar) == "So far 61 (Fine), 2 of 8 pieces")
check("no tooltip line without a grade", A.GradeLine(nil) == nil and A.GradeLine({ finished = true }) == nil)
check("every edition has a colour", A.EDITION_COLOURS.Bronze and A.EDITION_COLOURS.Silver and A.EDITION_COLOURS.Gold
	and A.EDITION_COLOURS.Masterwork)

-- WHAT: The big icon's piece and the icon row.
local function piece(id, e, ap) return { id = id, e = e, ap = ap, n = "P" .. id } end
check("main piece is the chest", A.MainPiece({ pieces = { piece(1, "HEAD", 1), piece(2, "CHEST", 2) } }).id == 2)
check("robe counts as chest", A.MainPiece({ pieces = { piece(1, "FEET", 1), piece(2, "ROBE", 2) } }).id == 2)
check("no main slot: first piece", A.MainPiece({ pieces = { piece(7, "FINGER", nil), piece(8, "FEET", 1) } }).id == 7)

-- WHAT: Started / not started, search, sidebar groups.
check("started = some owned, not finished", names(A.Sort(A.Filter(sets, { armor = "all", level = "all", show = "started" }), "name")) == "Alpha,Gamma")
check("not started = nothing owned", names(A.Filter(sets, { armor = "all", level = "all", show = "none" })) == "Beta")
sets[2].pieces = { { n = "Bloodmail Gauntlets" } }
check("search by set name, any case", names(A.Filter(sets, { armor = "all", level = "all", show = "all", search = " zET " })) == "Zeta")
check("search by a piece's name", names(A.Filter(sets, { armor = "all", level = "all", show = "all", search = "bloodmail" })) == "Alpha")
check("blank search keeps everything", #A.Filter(sets, { armor = "all", level = "all", show = "all", search = "  " }) == 4)
local gc = A.GroupCounts(sets, 25)
check("group counts: finished / total per group", gc.all[1] == 1 and gc.all[2] == 4 and gc.reach[2] == 2 and gc[3][2] == 1
	and gc[1][1] == 1 and gc[6][2] == 1)
check("group names", A.GroupName("reach") == "Within reach" and A.GroupName("all") == "All sets"
	and A.GroupName(3) == "Levels 21\226\128\14730")
check("summary unfiltered", A.Summary(sets, sets) == "4 sets, 1 finished")
check("summary filtered", A.Summary({ sets[1] }, sets) == "1 of 4 sets shown, 1 finished")

check("labels", A.Label("armor", "Cloth") == "Armour: Cloth" and A.Label("level", 3) == "Level: 21\226\128\14730"
	and A.Label("level", "all") == "Level: All" and A.Label("sort", "missing") == "Sort: Fewest missing")
check("cycle forward and wrap", A.Cycle("sort", "name", 1) == "complete" and A.Cycle("sort", "level", 1) == "name")
check("cycle back and wrap", A.Cycle("sort", "name", -1) == "level")
check("zone line names levelling zones for the range", A.ZoneLine(3):find("Levelling zones for 21\226\128\14730: ", 1, true) == 1
	and A.ZoneLine(3):find("Duskwood", 1, true) and not A.ZoneLine(3):find("Elwynn", 1, true))
check("no zone line for all levels", A.ZoneLine("all") == "")
local zl = A.ZoneLine("reach", 14)
check("within reach line: reach level, highest, zones from highest to reach",
	zl:find("Sets up to level 19 (highest character 14). Levelling zones for 14\226\128\14719: ", 1, true) == 1
	and zl:find("Westfall", 1, true) and not zl:find("Duskwood", 1, true), zl)
check("within reach line with no levels known", A.ZoneLine("reach", 0):find("showing every set", 1, true))
db.album = { sort = "bogus", level = 3, v = 2 }
local st = A.Settings()
check("saved choices kept, bad ones reset", st.sort == "name" and st.level == 3 and st.armor == "all" and st.show == "all")
db.album = { sort = "level", level = 3 }
st = A.Settings()
check("older saved choices switch to within reach once", st.level == "reach" and st.sort == "level" and st.v == 2)
st.level = "all"
check("after that the choice is kept", A.Settings().level == "all")

-- WHAT: GAH's first scan still running (items, but no scan time yet). WHY: The free roll must wait for all the items, and
--       say so once a session, not on every redraw (#46).
scannedAt = nil
local cat = A.Data()
check("unfinished scan: sets shown, free roll waits", cat and #cat.sets == 1 and db.grades.freeRollAt == nil
	and next(db.grades.pieces) == nil)
A.Data()
check("the waiting line is printed once", #printed == 1 and printed[1]:find("/gah scanitems", 1, true), printed[1])
printed, copies, scannedAt = {}, 0, 100

-- WHAT: The cached catalogue.
cat = A.Data()
check("catalogue built from GAH's items", cat and #cat.sets == 1 and cat.sets[1].collected == 1 and copies == 1)
-- WHAT: The first checked build runs the free roll: the one collected piece graded, and a chat line says so.
check("free roll on the first checked build", db.grades.freeRollAt and db.grades.pieces[1] and db.grades.pieces[1].src == "free"
	and db.grades.pieces[2] == nil and #printed == 1 and printed[1]:find("free roll: 1 collected", 1, true), printed[1])
local so = A.GradeOf(cat.sets[1])
check("the set's grade comes from the saved grades", so and so.grade == db.grades.pieces[1].g and so.collected == 1)
A.Data()
check("second open reuses the cache", copies == 1)
check("the free roll doesn't run again", #printed == 1)
owned[2] = true
cat = A.Data(true)
check("a filter click skips the ATT check", cat.sets[1].collected == 1)
cat = A.Data()
check("a look collected since is counted on the next open", cat.sets[1].collected == 2)
check("a piece collected after the free roll isn't graded by it", db.grades.pieces[2] == nil and #printed == 1)
db.sets.minPieces = 5
cat = A.Data()
check("changing the minimum size rebuilds", copies == 2 and #cat.sets == 0)
db.sets.minPieces = 4
A.Data()
attMode = "items"
A.Data()
check("ATT mode change rebuilds", copies == 4)
scannedAt = 200
A.Data()
check("a new GAH scan rebuilds", copies == 5)
A.ClearCache()
items = nil
scannedAt = nil
local none, why = A.Data()
check("no GAH item data: says to scan", none == nil and why:find("/gah scanitems", 1, true))

-- WHAT: The page builds and refreshes against stand-in frames without errors. A look-less set is in the scan too.
-- WHY:  The summary below must still say 1 set: a "0 / 0" tile was once listed (incident-008).
items = { [1] = { n = "Disciple's Gloves", e = "HAND", c = 4, sc = 1, il = 10, rl = 10, ap = 11, k = 2 },
	[2] = { n = "Disciple's Boots", e = "FEET", c = 4, sc = 1, il = 10, rl = 10, ap = 12, k = 0 },
	[3] = { n = "Disciple's Robe", e = "ROBE", c = 4, sc = 1, il = 10, rl = 10, ap = 13, k = 0 },
	[4] = { n = "Disciple's Belt", e = "WAIST", c = 4, sc = 1, il = 10, rl = 10, ap = 14, k = 0 } }
for i, e in ipairs({ "ROBE", "WAIST", "HAND", "FEET" }) do
	items[20 + i] = { n = "Mind-Seeker P" .. i, e = e, c = 4, sc = 1, il = 10, rl = 10, k = 0 }
end
scannedAt, db.album = 300, nil
check("page registered", page and page.id == "album")
local f = Frame()
local ok, err = pcall(page.Build, f)
check("page builds", ok, err)
ok, err = pcall(page.Refresh, f)
check("page refreshes", ok, err)
check("page summary shown", f.summary and f.summary.text == "1 set, 0 finished", f.summary and f.summary.text)
check("one card in the list", f.list and #f.list == 1)

-- WHAT: The Album on Retail (PRD-003 #41): a fresh Album loaded with Retail's max level of 90.
-- WHY:  Its level ranges run past 60, a set of level 75 sits in 71-80, and the Forever zone line is hidden.
function GetBuildInfo() return "12.1.7" end
function GetMaxLevelForPlayerExpansion() return 90 end
local rns = Test.Namespace { InitDB = function() return db end, RegisterPage = function() end, ShowPage = function() end }
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", rns)
end
local RA = rns.Album
check("Retail: the level choices run to nine ranges", #RA.OPTIONS.level == 11 and RA.OPTIONS.level[11] == 9
	and RA.GroupName(9) == "Levels 81\226\128\14790" and RA.GroupName(7) == "Levels 61\226\128\14770")
local high = { set("High", 3, 6, 1, 74, 76), set("Low", 3, 6, 1, 25, 27) }
check("Retail: a level-75 set is in 71-80, not lumped into 51-60", RA.GroupOf(75) == 8
	and names(RA.Filter(high, { armor = "all", level = 8, show = "all" })) == "High"
	and #RA.Filter(high, { armor = "all", level = 6, show = "all" }) == 0)
check("Retail: no Forever zone line", RA.ZoneLine(3) == "" and RA.ZoneLine("reach", 14) == "")

-- WHAT: The expansion filter (PRD-003 #43): its choices, the filter, the saved choice and the chips.
local function eset(name, exp) local s = set(name, 3, 6, 1, 10, 20); s.expansion = exp; return s end
local mixed = { eset("Wrath1", 2), eset("Classic1", 0), eset("Wrath2", 2), eset("Lost", nil) }
local function joined(list) local t = {}; for i, v in ipairs(list or {}) do t[i] = tostring(v) end; return table.concat(t, ",") end
check("expansion choices: those with sets, oldest first, then other", joined(RA.Expansions(mixed)) == "all,0,2,other", joined(RA.Expansions(mixed)))
check("Retail: the filter is offered even with one expansion", joined(RA.Expansions({ mixed[1] })) == "all,2,other")
local function by(exp) return names(RA.Filter(mixed, { armor = "all", level = "all", show = "all", expansion = exp })) end
check("expansion filter keeps only matching sets", by(2) == "Wrath1,Wrath2" and by(0) == "Classic1")
check("'other' = no known expansion; all keeps everything", by("other") == "Lost" and by("all") == "Wrath1,Classic1,Wrath2,Lost")
check("a saved choice with no sets counts as all", RA.ExpansionChoice(7, { "all", 0, 2, "other" }) == "all"
	and RA.ExpansionChoice(2, { "all", 0, 2, "other" }) == 2 and RA.ExpansionChoice(2, nil) == "all")
check("expansion labels", RA.Label("expansion", 2) == "Expansion: Wrath" and RA.Label("expansion", "all") == "Expansion: All"
	and RA.Label("expansion", "other") == "Expansion: Other")
db.album = { v = 2, expansion = 2 }
check("the saved expansion is kept", RA.Settings().expansion == 2)
db.album.expansion = "bogus"
check("a bad saved expansion becomes all", RA.Settings().expansion == "all")
local places, lines = RA.WrapChips({ 50, 50, 50 }, 110)
check("chips wrap when the line is full", lines == 2 and places[2][1] == 54 and places[2][2] == 0 and places[3][1] == 0 and places[3][2] == 1)
check("no chips take no lines", select(2, RA.WrapChips({}, 110)) == 0)

-- WHAT: The page itself on frames that keep text and scripts: two scan sets, each from one expansion.
-- WHY:  The whole path: item info -> set -> chips -> a click -> the list and the saved choice.
local loaded = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 2, [6] = 2, [7] = 2, [8] = 2 }
local function PageWith(version)
	GetBuildInfo = function() return version end
	CreateFrame = function() return Test.Frame() end
	C_Item = { GetItemInfo = function(id)
		if not loaded[id] then return nil end
		return "N", "l", 1, 1, 1, "", "", 1, "", 1, 1, 4, 1, 1, loaded[id]
	end }
	db.album, db.sets.minPieces = { v = 2, level = "all" }, 4
	local pg
	local n = Test.Namespace { InitDB = function() return db end, RegisterPage = function(p) pg = p end, Print = function() end }
	for _, name in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua" }) do assert(loadfile(ADDON_DIR .. name))("CollectorsCodex", n) end
	local own = Test.Disciple(Test.Archer(nil, 1, 11), 5, 21)
	n.GahBridge = { Alts = function() return {}, true end, ItemsScannedAt = function() return 1 end, ItemsSavedMode = function() end, Items = function() return own, {} end }
	n.AttBridge = { Mode = function() return "looks" end, Checker = function() return function() return false end end }
	assert(loadfile(ADDON_FILE))("CollectorsCodex", n)
	local fr = Test.Frame()
	n.ShowPage = function() pg.Refresh(fr) end
	pg.Build(fr)
	pg.Refresh(fr)
	local function shown()
		local t = {}
		for _, b in ipairs(fr.expansionChips) do if b.shown then t[#t + 1] = b.label.text .. (b.selected and "*" or "") end end
		return table.concat(t, ",")
	end
	return fr, shown, n.ShowPage
end
local fr, shown, refresh = PageWith("12.1.7")
check("Retail: a chip per expansion with sets", shown() == "All expansions*,Classic,Wrath,Other", shown())
fr.expansionChips[3].scripts.OnClick(fr.expansionChips[3])
check("a chip click filters, saves and marks the chip", names(fr.list) == "Disciple's" and db.album.expansion == 2
	and shown() == "All expansions,Classic,Wrath*,Other", shown())
fr.expansionChips[4].scripts.OnClick(fr.expansionChips[4])
check("Other can be chosen, empty here", #fr.list == 0 and db.album.expansion == "other")

-- WHAT: The game hasn't loaded the second set's items yet, then has.
for id = 5, 8 do loaded[id] = nil end
fr, shown, refresh = PageWith("12.1.7")
db.album.expansion = "other"
refresh()
check("a set whose items aren't loaded is under Other", names(fr.list) == "Disciple's", names(fr.list))
for id = 5, 8 do loaded[id] = 2 end
db.album.expansion = 2
refresh()
check("reopening after they load finds its expansion", names(fr.list) == "Disciple's" and shown() == "All expansions,Classic,Wrath*,Other", shown())

-- WHAT: Forever: two known expansions show the row; one, or none known (254), hides it and ignores a saved choice.
fr, shown = PageWith("1.60.1")
check("Forever: the row shows with two expansions", shown() == "All expansions*,Classic,Wrath,Other", shown())
for id = 5, 8 do loaded[id] = 0 end
fr, shown, refresh = PageWith("1.60.1")
check("Forever: no row when every set is from one expansion", shown() == "")
db.album.expansion = "other"
refresh()
check("a hidden row's saved choice hides no sets, and is kept", #fr.list == 2 and db.album.expansion == "other")
for id = 1, 8 do loaded[id] = 254 end
fr, shown = PageWith("1.60.1")
check("Forever: no row when the game doesn't say", shown() == "" and #fr.list == 2)
C_Item = nil
GetBuildInfo, GetMaxLevelForPlayerExpansion = nil, nil

Test.Done()
