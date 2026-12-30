-- Tests for Wardrobe.lua: the set list (the Album's filters, shared), keeping the chosen set, row looks, the piece
-- summary, and the page against stand-in frames: choosing a set redresses the model, filters shared with the Album.
-- Usage: node tests/lua/run.js test-wardrobe.lua addon/CollectorsCodex/Wardrobe.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-in frames that keep texts, shown state, scripts and scroll; a model records what it was dressed in.
local Frame = Test.Frame
local models = {}
function CreateFrame(kind)
	if kind == "DressUpModel" then local m = Frame(); models[#models + 1] = m; return m end
	return Frame()
end
C_Timer = { After = function() end }
-- WHAT: The game's clock. WHY: Opening the page re-checks with ATT, and the one-time free roll stamps its grades.
function time() return 1800000000 end

local db = { sets = { minPieces = 4 }, created = 1796608304 }
local pages, opened = {}, nil
local ns = Test.Namespace {
	InitDB = function() return db end,
	RegisterPage = function(p) pages[p.id] = p end,
	OpenPage = function(id) opened = id end,
	Print = function() end,
}
-- WHAT: Two sets: Archer's (leather, levels 30-33, 2 of 4 owned) and Disciple's (cloth, level 10, 1 of 4 owned).
local items = Test.Disciple(Test.Archer(nil, 1, 11), 5, 21)
local gahItems = items
ns.GahBridge = { ItemsScannedAt = function() return 1 end, ItemsSavedMode = function() end, Items = function() return gahItems, {} end, Alts = function() return {}, true end }
ns.AttBridge = { Mode = function() return "looks" end, Checker = function() return function() return false end end }
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "SetPage.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local W, A = ns.Wardrobe, ns.Album
local function names(list) local t = {}; for i, s in ipairs(list) do t[i] = s.name end; return table.concat(t, ",") end

-- WHAT: Pure parts.
local cat = A.Data(true)
local all = { armor = "all", level = "all", show = "all", sort = "name" }
check("the list: every set, sorted by name", names(A.List(cat.sets, all)) == "Archer's,Disciple's", names(A.List(cat.sets, all)))
check("the list uses the Album's armour filter", names(A.List(cat.sets, { armor = "Cloth", level = "all", show = "all", sort = "name" })) == "Disciple's")
check("the list uses the Album's level groups", names(A.List(cat.sets, { armor = "all", level = 1, show = "all", sort = "name" })) == "Disciple's")
check("the list searches piece names", names(A.List(cat.sets, all, nil, "JERKIN")) == "Archer's")
check("the list sorts as asked", names(A.List(cat.sets, { armor = "all", level = "all", show = "all", sort = "complete" })) == "Archer's,Disciple's")
local list = A.List(cat.sets, all)
local s, i = W.Pick(list, list[2].key)
check("pick keeps the chosen set", s == list[2] and i == 2)
s, i = W.Pick(list, "gone")
check("pick falls back to the first set", s == list[1] and i == 1)
check("pick on an empty list is nil", W.Pick({}, "x") == nil and W.Pick({}, nil) == nil)
local look = W.RowLook(list[1])
check("row look: name, short count, started", look.name == "Archer's" and look.count == "2/4" and look.state == "started", look.count)
check("row look: finished, not started", W.RowLook({ name = "F", total = 2, collected = 2, pieces = {} }).state == "finished"
	and W.RowLook({ name = "N", total = 2, collected = 0, pieces = {} }).state == "none")
check("row look: a graded finished set carries its edition",
	W.RowLook({ name = "F", total = 2, collected = 2, pieces = {} }, { grade = 80, edition = "Gold" }).edition == "Gold")
local rows = ns.SetPage.Rows(list[1], "looks")
check("piece summary: owned and missing", W.PieceSummary(rows) == "2 owned, 2 missing", W.PieceSummary(rows))
rows[#rows + 1] = { hasLook = false, owned = false }
check("piece summary: pieces without a look counted apart", W.PieceSummary(rows) == "2 owned, 2 missing, 1 without a look")

-- WHAT: The page. ShowPage refreshes it, as the window does. WHY: A click on a row or a control redraws through it.
local f = Frame()
ns.ShowPage = function(id) pages[id].Refresh(f) end
check("the page has a tab", pages.wardrobe and not pages.wardrobe.noTab and pages.wardrobe.title == "Wardrobe")
local ok, err = pcall(pages.wardrobe.Build, f)
check("page builds", ok, err)
ok, err = pcall(pages.wardrobe.Refresh, f)
check("page fills", ok, err)
check("control buttons read the Album's choices", f.controls[1].text == "Level: Within reach" and f.controls[4].text == "Sort: Name",
	f.controls[1].text)
check("summary line", f.summary.text == "2 sets, 0 finished", f.summary.text)
check("a row per listed set", f.rows[1].shown and f.rows[2].shown and not f.rows[3].shown and f.rows[1].name.text == "Archer's")
check("first set chosen and marked", f.set.name == "Archer's" and f.rows[1].chosen and not f.rows[2].chosen)
check("details: name, count, pieces", f.name.text == "Archer's" and f.count.text == "2 / 4 pieces"
	and f.pieceSummary.text == "2 owned, 2 missing" and f.pieces[1].name.text == "Archer's Jerkin")
check("owned and missing pieces marked", f.pieces[1].data.owned and not f.pieces[2].data.owned and f.pieces[2].slot.text == "Hands")
-- WHAT: A piece with luck (#9) shows its short word after the slot (stand-in Luck).
ns.Luck = { Of = function(id) return id == 1 and { v = "as expected" } or nil end, Text = function() return "t" end,
	Word = function(l) return l.v end }
pages.wardrobe.Refresh(f)
check("luck word after the slot", f.pieces[1].slot.text == "Chest \194\183 as expected" and f.pieces[2].slot.text == "Hands",
	f.pieces[1].slot.text)
ns.Luck = nil
models[1].tried = {}
pages.wardrobe.Refresh(f)
check("model dressed in the chosen set", #models == 1 and #models[1].tried == 4 and models[1].shown and f.open.shown)

-- WHAT: Clicking a row chooses that set and redresses the model, without leaving the page; a zoom set with the wheel
--       is kept (owner request: browse sets zoomed in).
models[1].scripts.OnMouseWheel(models[1], 1)
f.rows[2].scripts.OnClick(f.rows[2])
check("the zoom is kept when choosing another set", models[1].portraitZoom == 0.1, models[1].portraitZoom)
check("clicking a row chooses its set", W.key == f.set.key and f.set.name == "Disciple's" and f.rows[2].chosen and f.name.text == "Disciple's")
-- WHAT: The worn items as a set. WHY: Pieces go on in the set's slot order (the robe first), not by item number.
local function wears(...)
	local want = { ... }
	if #models[1].tried ~= #want then return false end
	local got = {}
	for _, link in ipairs(models[1].tried) do got[link] = true end
	for _, id in ipairs(want) do if not got["item:" .. id] then return false end end
	return true
end
check("the model wears the new set", wears(5, 6, 7, 8), table.concat(models[1].tried, " "))

-- WHAT: A filter click keeps the chosen set and doesn't redress (the model keeps the way it was turned).
models[1].tried = { "kept" }
local armour = f.controls[2]
armour.scripts.OnClick(armour, "LeftButton")
check("the Armour button cycles the Album's saved choice", db.album.armor == "Cloth" and armour.text == "Armour: Cloth", armour.text)
check("a filter that keeps the set doesn't redress", f.set.name == "Disciple's" and models[1].tried[1] == "kept")
-- WHAT: Right-click goes back; Leather hides Disciple's, so Archer's stands in, but the choice is kept.
armour.scripts.OnClick(armour, "LeftButton")
check("a filter hiding the chosen set shows the first listed set", db.album.armor == "Leather" and f.set.name == "Archer's"
	and wears(1, 2, 3, 4) and W.key ~= f.set.key)
armour.scripts.OnClick(armour, "RightButton")
check("right-click goes back, and the chosen set returns", db.album.armor == "Cloth" and f.set.name == "Disciple's")
db.album.armor = "all"

-- WHAT: The Album's filters are the same saved choices. WHY: Owner, 2026-12-21: shared with the Album.
A.Settings().show = "finished"
pages.wardrobe.Refresh(f)
check("a filter set in the Album applies here", f.controls[3].text == "Show: Finished" and #f.list == 0)
check("no set listed: says so, model hidden", f.name.text == "No set chosen" and f.info.text == "No set matches these filters."
	and not models[1].shown and not f.open.shown and not f.pieces[1].shown)
A.Settings().show = "all"

-- WHAT: The expansion filter (PRD-003 #43): hidden here (Forever, nothing known), then shown for two expansions.
check("no expansion button without two expansions", not f.expansion.shown)
local known = A.Data(true)
for _, set in ipairs(known.sets) do set.expansion = set.name == "Archer's" and 0 or 2 end
A.Settings().expansion = 2
f.filterOnly = true
pages.wardrobe.Refresh(f)
check("an expansion chosen in the Album applies here", f.expansion.shown and f.expansion.text == "Expansion: Wrath"
	and names(f.list) == "Disciple's", f.expansion.text)
f.expansion.scripts.OnClick(f.expansion, "LeftButton")
check("left-click goes to Other, saved for the Album", A.Settings().expansion == "other" and #f.list == 0
	and f.expansion.text == "Expansion: Other")
f.expansion.scripts.OnClick(f.expansion, "RightButton")
f.expansion.scripts.OnClick(f.expansion, "RightButton")
check("right-click goes back", A.Settings().expansion == 0 and names(f.list) == "Archer's")
A.Settings().expansion = "all"
for _, set in ipairs(known.sets) do set.expansion = nil end

-- WHAT: The search box is this page's own and filters as you type.
f.searchText = "jerkin"
pages.wardrobe.Refresh(f)
check("search filters the list", #f.list == 1 and f.set.name == "Archer's")
f.searchText = nil

-- WHAT: "Open set page" opens the chosen set's page.
pages.wardrobe.Refresh(f)
f.open.scripts.OnClick()
check("open set page", opened == "set" and ns.SetPage.key == f.set.key)

-- WHAT: The hide boxes are the set page's saved choices: ticking one here redresses this model.
local cape = f.hideBoxes.hideCape
cape:SetChecked(true)
cape.scripts.OnClick(cape)
check("hide cape is the shared saved choice", db.setPage.hideCape == true)
db.setPage.hideCape = false

-- WHAT: No GAH item scan: the page says what to do, without errors.
A.ClearCache()
gahItems = nil
ok, err = pcall(pages.wardrobe.Refresh, f)
check("no item data: explains, nothing chosen", ok and f.summary.text:find("/gah scanitems", 1, true) and f.set == nil
	and not f.rows[1].shown and not models[1].shown, err)

Test.Done()
