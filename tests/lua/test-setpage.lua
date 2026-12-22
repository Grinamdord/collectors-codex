-- Tests for SetPage.lua: piece rows (slot, owned, source), header text, finding a set, opening it, and the page
-- building and filling against stand-in frames (with and without a model).
-- Usage: node tests/lua/run.js test-setpage.lua addon/CollectorsCodex/SetPage.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: Stand-in frames that keep texts, shown state and scripts; a model records what it was dressed in.
local modelOK = true
local function Frame(kind)
	local f = { shown = true, scripts = {}, tried = {} }
	return setmetatable(f, { __index = function(_, k)
		if k == "SetText" then return function(self, s) self.text = s end end
		if k == "Show" then return function(self) self.shown = true end end
		if k == "Hide" then return function(self) self.shown = false end end
		if k == "SetShown" then return function(self, v) self.shown = v and true or false end end
		if k == "IsShown" then return function(self) return self.shown end end
		if k == "SetChecked" then return function(self, v) self.checked = v and true or false end end
		if k == "GetChecked" then return function(self) return self.checked end end
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		if k == "GetVerticalScroll" then return function() return 0 end end
		if k == "TryOn" then return function(self, link) self.tried[#self.tried + 1] = link end end
		if k == "Undress" then return function(self) self.tried = {} end end
		if k == "SetPortraitZoom" then return function(self, z) self.portraitZoom = z end end
		if k == "CreateFontString" or k == "CreateTexture" then return function() return Frame() end end
		-- WHAT: Methods (Capitalised) do nothing; other missing fields are nil, as on real frames.
		if type(k) == "string" and k:match("^%u") then return function() end end
		return nil
	end })
end
local models = {}
function CreateFrame(kind)
	if kind == "DressUpModel" then
		if not modelOK then error("unknown frame type") end
		local m = Frame(kind); models[#models + 1] = m; return m
	end
	return Frame(kind)
end
-- WHAT: The timer keeps its last callback so a test can fire it. WHY: The model is dressed again a moment later.
local timerFn
C_Timer = { After = function(_, fn) timerFn = fn end }

local db = { sets = { minPieces = 4 }, created = 1796608304 }
function date(fmt, t) return t == 1796608304 and "2026-12-08" or "?" end
local pages, opened = {}, nil
local ns = {
	InitDB = function() return db end,
	RegisterPage = function(p) pages[p.id] = p end,
	ShowPage = function() end,
	OpenPage = function(id) opened = id end,
}
-- WHAT: The real catalogue, zones and Album, over stand-in GAH and ATT readers.
local items = {
	[1] = { n = "Archer's Jerkin", e = "CHEST", c = 4, sc = 2, il = 38, rl = 33, ap = 11, k = 2, from = { "World Drop > Leather" } },
	[2] = { n = "Archer's Gloves", e = "HAND", c = 4, sc = 2, il = 35, rl = 30, ap = 12, k = 0 },
	[3] = { n = "Archer's Belt", e = "WAIST", c = 4, sc = 2, il = 35, rl = 30, ap = 13, k = 0 },
	[4] = { n = "Archer's Boots", e = "FEET", c = 4, sc = 2, il = 36, rl = 31, ap = 14, k = 2 },
}
ns.GahBridge = { ItemsScannedAt = function() return 1 end, Items = function() return items, {} end, Alts = function() return {}, true end }
ns.AttBridge = { Mode = function() return "looks" end, Checker = function() return function() return false end end }
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua" }) do assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns) end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local P = ns.SetPage

-- WHAT: Pure parts.
check("slot names", P.SlotName("ROBE") == "Chest" and P.SlotName("2HWEAPON") == "Two-hand" and P.SlotName("ODD") == "odd"
	and P.SlotName(nil) == "")
local cat = ns.Album.Data(true)
local s = cat.sets[1]
check("the set is found by key", P.Find(cat, s.key) == s and P.Find(cat, "nope") == nil and P.Find(nil, s.key) == nil)
local rows = P.Rows(s, "looks")
local byName = {}
for _, r in ipairs(rows) do byName[r.name] = r end
check("one row per piece, in slot order", #rows == 4 and rows[1].name == "Archer's Jerkin" and rows[1].slot == "Chest")
check("owned and missing", byName["Archer's Jerkin"].owned and byName["Archer's Boots"].owned and not byName["Archer's Gloves"].owned)
check("source from GAH, or unknown", byName["Archer's Jerkin"].source == "World Drop > Leather"
	and byName["Archer's Belt"].source == "Source unknown")
local ring = P.Rows({ pieces = { { id = 9, n = "Ring", e = "FINGER" } } }, "looks")[1]
check("a piece without a look can't be owned", not ring.hasLook and not ring.owned and ring.slot == "Finger")
local h = P.Header(s)
check("header text", h.name == "Archer's" and h.info == "Leather, level 30\226\128\14733" and h.count == "2 / 4 pieces"
	and h.fill == 0.5 and not h.finished, h.info)
check("finished header reads Complete", P.Header({ name = "X", total = 2, collected = 2, minLevel = 5, maxLevel = 5, pieces = {} }).count == "Complete")
check("no grade line without grades", h.grade == "" and h.edition == nil)

-- WHAT: Grades on the rows and the header (issue #4): owned, graded pieces show grade, band and how obtained.
local recs = { [1] = { g = 82, mw = false, src = "free", first = 1796608304, best = 1796608304 },
	[4] = { g = 40, mw = true, src = "drop", first = 1796608304, best = 1796608304 },
	[2] = { g = 99, mw = false, src = "drop", first = 1, best = 1 } } -- 2 isn't owned: its record must not show
local gr = {}
for _, r in ipairs(P.Rows(s, "looks", recs)) do gr[r.name] = r end
check("graded owned piece: grade, band, how obtained", gr["Archer's Jerkin"].grade == "82 Superb"
	and gr["Archer's Jerkin"].obtained == "Free roll" and gr["Archer's Jerkin"].at == 1796608304)
check("Masterwork shows in the grade", gr["Archer's Boots"].grade == "40 Sturdy, Masterwork" and gr["Archer's Boots"].obtained == "Drop")
check("a missing piece shows no grade", gr["Archer's Gloves"].grade == nil and gr["Archer's Belt"].grade == nil)
check("tooltip line: grade, how obtained, date", P.TooltipLine(gr["Archer's Jerkin"]) == "Collector's Codex: 82 Superb, free roll, 2026-12-08",
	P.TooltipLine(gr["Archer's Jerkin"]))
check("no tooltip line without a grade", P.TooltipLine(gr["Archer's Gloves"]) == nil)
-- WHAT: Luck on owned pieces (#9), from a stand-in Luck: the sentence and short word, and the tooltip line ends with it.
ns.Luck = { Of = function(id) return id == 1 and { v = "lucky" } or (id == 2 and { v = "unlucky" }) or nil end,
	Text = function() return "dropped in 3 kills, expected 20: lucky" end, Word = function(l) return l.v end }
for _, r in ipairs(P.Rows(s, "looks", recs)) do gr[r.name] = r end
check("an owned piece with luck carries it", gr["Archer's Jerkin"].luck == "dropped in 3 kills, expected 20: lucky"
	and gr["Archer's Jerkin"].luckWord == "lucky")
check("a missing piece shows no luck, even with a record", gr["Archer's Gloves"].luck == nil and gr["Archer's Boots"].luck == nil)
check("tooltip line ends with the luck", P.TooltipLine(gr["Archer's Jerkin"])
	== "Collector's Codex: 82 Superb, free roll, 2026-12-08 \194\183 dropped in 3 kills, expected 20: lucky")
ns.Luck = nil
local hg = P.Header(s, ns.Grades.SetGrade(s, recs, "looks"))
check("header grade line for a started set", hg.grade == "So far 61 (Fine), 2 of 4 pieces" and hg.edition == nil, hg.grade)

-- WHAT: Hide helm / hide cape: saved defaults, bad saved data, and which pieces go on the model.
local hs = P.Settings()
check("hide settings default to shown", hs.hideHelm == false and hs.hideCape == false and db.setPage == hs)
db.setPage = { hideHelm = "yes" }
check("bad saved hide data counts as not hidden", P.Settings().hideHelm == false)
local dressed = { pieces = { { id = 1, e = "HEAD", ap = 1 }, { id = 2, e = "CLOAK", ap = 2 }, { id = 3, e = "CHEST", ap = 3 },
	{ id = 4, e = "FINGER" } } }
check("all pieces with a look are worn by default", #P.Worn(dressed, { hideHelm = false, hideCape = false }) == 3)
local worn = P.Worn(dressed, { hideHelm = true, hideCape = true })
check("hidden helm and cape are left off", #worn == 1 and worn[1].id == 3)
check("hiding only the cape keeps the helm", #P.Worn(dressed, { hideCape = true }) == 2)
db.setPage = nil

-- WHAT: Opening a set from elsewhere.
ns.ShowSet(s.key)
check("ShowSet remembers the set and opens the page", P.key == s.key and opened == "set")
check("the page has no tab", pages.set and pages.set.noTab == true)
check("back goes to the Album by default", P.back.id == "album" and P.back.title == "Album")

-- WHAT: The back button follows the page a set was opened from (issue #7). WHY: "< Here" returns to the Here page.
local onScreen = { "here", "Here" }
ns.CurrentPage = function() if onScreen then return onScreen[1], onScreen[2] end end
ns.ShowSet(s.key)
check("opened from Here: back goes to Here", P.back.id == "here" and P.back.title == "Here")
onScreen = { "set", "Set" }
ns.ShowSet(s.key)
check("opened from the set page: back still goes to Here", P.back.id == "here")
onScreen = nil
ns.ShowSet(s.key)
check("opened with the window closed (the popup): back goes to the Album", P.back.id == "album")

-- WHAT: The page builds and fills; the model wears only the pieces with a look.
local f = Frame()
local ok, err = pcall(pages.set.Build, f)
check("page builds", ok, err)
ok, err = pcall(pages.set.Refresh, f)
check("page fills", ok and f.name.text == "Archer's" and f.count.text == "2 / 4 pieces", err)
check("the back button names its page", f.back.text == "< Album", f.back.text)
local shownPage
ns.ShowPage = function(id) shownPage = id end
f.back.scripts.OnClick()
check("the back button opens that page", shownPage == "album")
check("a row per piece", #f.rows == 4 and f.rows[1].name.text == "Archer's Jerkin" and f.rows[2].source.text ~= nil)
-- WHAT: With saved grades, the page shows them. WHY: The page reads the grade engine's saved data, not test tables.
ns.Grades.DB().pieces[1] = { g = 82, mw = false, src = "free", first = 1796608304, best = 1796608304 }
pages.set.Refresh(f)
check("page row shows the grade and how obtained", f.rows[1].grade.text == "82 Superb"
	and f.rows[1].source.text == "Free roll \194\183 World Drop > Leather", f.rows[1].source.text)
-- WHAT: "2 of 4 pieces" counts owned pieces (two), though only one is graded. WHY: PRD story 27's "n of m pieces".
check("page header shows the so-far grade", f.grade.text == "So far 82 (Superb), 2 of 4 pieces", f.grade.text)
check("an ungraded owned piece shows no grade", f.rows[4].grade.text == "" and f.rows[4].name.text == "Archer's Boots")
-- WHAT: A piece with luck shows its word beside the grade (#9); its tooltip line isn't added twice when the item
--       tooltip hook (Luck.lua) already adds it.
ns.Luck = { Of = function(id) return id == 1 and { v = "lucky" } or nil end, Text = function() return "lucky text" end,
	Word = function(l) return l.v end }
pages.set.Refresh(f)
check("luck beside the grade", f.rows[1].grade.text == "82 Superb \194\183 lucky", f.rows[1].grade.text)
local tipLines = {}
GameTooltip = { SetOwner = function() end, SetItemByID = function() end, Show = function() end,
	AddLine = function(_, t) tipLines[#tipLines + 1] = t end }
f.rows[1].scripts.OnEnter(f.rows[1])
check("without the tooltip hook the row adds the Codex line", #tipLines == 1 and tipLines[1]:find("lucky text", 1, true) ~= nil)
ns.Luck.hooked, tipLines = true, {}
f.rows[1].scripts.OnEnter(f.rows[1])
check("with the hook the row doesn't add it again", #tipLines == 0)
GameTooltip, ns.Luck = nil, nil
pages.set.Refresh(f)
check("model dressed in the set", #models == 1 and #models[1].tried == 4 and models[1].shown and not f.noModel.shown)
-- WHAT: The second dressing a moment later (issue #8 moved it into a shared function; this pins its behaviour).
-- WHY:  Items tried on before the character model has loaded can be lost, so the set is put on again; but only if
--       the same set is still shown on a visible page.
models[1].tried = {}
timerFn()
check("dressed again a moment later", #models[1].tried == 4)
models[1].tried = {}
f.shown = false
timerFn()
check("not dressed again once the page is hidden", #models[1].tried == 0)
f.shown = true
-- WHAT: Another set opened: ShowSet changes the key and Refresh the frame's shown set, so both change here.
local savedKey, savedSet = P.key, f.set
P.key, f.set = "other", { key = "other", pieces = {} }
timerFn()
check("not dressed again once another set is shown", #models[1].tried == 0)
P.key, f.set = savedKey, savedSet
-- WHAT: Mouse-wheel zoom (owner request, #8): limits, the wheel, and the zoom kept when the model is dressed again.
check("zoom steps in and out", P.Zoom(0, 1) == 0.1 and P.Zoom(0.3, -1) == 0.2 and P.Zoom(nil, 1) == 0.1)
check("zoom stops at the whole character and at the closest", P.Zoom(0, -1) == 0 and P.Zoom(0.7, 1) == 0.7)
local z = 0
for _ = 1, 7 do z = P.Zoom(z, 1) end
check("seven steps reach the closest exactly", z == 0.7, z)
local m = models[1]
m.scripts.OnMouseWheel(m, 1); m.scripts.OnMouseWheel(m, 1)
check("the wheel zooms the model", m.zoom == 0.2 and m.portraitZoom == 0.2, m.portraitZoom)
m.portraitZoom = nil
pages.set.Refresh(f)
check("the zoom is kept when the model is dressed again", m.portraitZoom == 0.2 and #m.tried == 4)
m.scripts.OnMouseWheel(m, -1); m.scripts.OnMouseWheel(m, -1)
check("the wheel zooms back out to the whole character", m.zoom == 0 and m.portraitZoom == 0)
check("the hint mentions zoom", f.hint.text == "Drag to turn, scroll to zoom")
check("hide boxes start unticked", f.hideBoxes.hideHelm.checked == false and f.hideBoxes.hideCape.checked == false)
-- WHAT: Ticking "Hide cape" saves it and redresses the set at once. The test set has no cape, so this uses one that does.
f.set = { pieces = { { id = 5, e = "CLOAK", ap = 5 }, { id = 6, e = "LEGS", ap = 6 } } }
local box = f.hideBoxes.hideCape
box:SetChecked(true)
box.scripts.OnClick(box)
check("ticking Hide cape saves and redresses without it", db.setPage.hideCape == true and #models[1].tried == 1
	and models[1].tried[1] == "item:6", #models[1].tried)
box:SetChecked(false)
box.scripts.OnClick(box)
check("unticking puts the cape back", db.setPage.hideCape == false and #models[1].tried == 2)
P.key = "gone"
pages.set.Refresh(f)
check("an unknown set says so", f.name.text == "Set not found" and not f.rows[1].shown)

-- WHAT: A client without the model: the page still works and says why.
modelOK = false
P.key = s.key
local g = Frame()
pages.set.Build(g)
ok, err = pcall(pages.set.Refresh, g)
check("no model: page still fills and explains", ok and g.name.text == "Archer's" and g.noModel.shown
	and g.noModel.text:find("isn't available", 1, true), err)

-- WHAT: The header's record lines (#12): the record, "No realm record yet", or nothing without Records.lua.
ns.Records = { Line = function(key) return key == "rec" and "Realm record: 85 Superb by Ann, 2026-12-20" or nil end,
	ShortLine = function(key) return key == "rec" and "record 85 by Ann" or nil end }
local hr = P.Header({ key = "rec", name = "X", total = 2, collected = 1, minLevel = 5, maxLevel = 5, pieces = {} })
check("header record line", hr.record == "Realm record: 85 Superb by Ann, 2026-12-20" and hr.recordShort == "record 85 by Ann")
local hn = P.Header({ key = "none", name = "X", total = 2, collected = 1, minLevel = 5, maxLevel = 5, pieces = {} })
check("header without a record", hn.record == "No realm record yet" and hn.recordShort == nil)
ns.Records = nil
check("header without Records.lua", P.Header({ key = "rec", name = "X", total = 2, collected = 1, minLevel = 5, maxLevel = 5,
	pieces = {} }).record == "")

print(passes .. " passed, " .. fails .. " failed")
