-- Tests for TransmogSets.lua (#42): the game's transmog sets read into plain sets, and merged through the real Album.
-- Usage: node tests/lua/run.js test-transmogsets.lua addon/CollectorsCodex/TransmogSets.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

function CreateFrame() return Test.Fake() end
function time() return 1800000000 end
local db = { sets = { minPieces = 3 }, created = 1796608304 }
local printed, pages = {}, {}
local ns = Test.Namespace { InitDB = function() return db end, RegisterPage = function(p) pages[p.id] = p end,
	Print = function(s) printed[#printed + 1] = s end }
-- WHAT: The real readers, catalogue, grades and pages. WHY: The whole path from the game's calls to the pages is tested.
for _, f in ipairs({ "GahBridge.lua", "AttBridge.lua", "SetCatalogue.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
for _, f in ipairs({ "Grades.lua", "Zones.lua", "Window.lua", "Album.lua", "Wardrobe.lua", "SetPage.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
local T = ns.TransmogSets

-- ---------------------------------------------------------------------------------------------
-- No API, no sets
-- ---------------------------------------------------------------------------------------------
check("no transmog API: an empty list", #T.Read({}) == 0 and T.Count() == 0)
C_TransmogSets = { GetAllSets = function() error("not here") end }
check("a call that errors: an empty list", #T.Read({}) == 0 and T.Count() == 0)
C_TransmogSets = { GetAllSets = function() return nil end }
check("a call that returns nothing: an empty list", #T.Read({}) == 0)

-- ---------------------------------------------------------------------------------------------
-- The faked game: two variants sharing item numbers, a hidden set, and a set for every class
-- ---------------------------------------------------------------------------------------------
-- WHAT: Sources: number -> item, look. Normal (1xx) and Heroic (2xx) are the same items with other looks.
-- WHY:  invType is one higher than the item's slot, as in the owner's saved Retail report.
local sources = {
	[101] = { itemID = 1, visualID = 11, invType = 2 }, [102] = { itemID = 2, visualID = 12, invType = 6 },
	[103] = { itemID = 3, visualID = 13, invType = 9 },
	[201] = { itemID = 1, visualID = 21, invType = 2 }, [202] = { itemID = 2, visualID = 22, invType = 6 },
	[301] = { itemID = 9, visualID = 31, invType = 2 },
}
local looks = { [7] = { 101, 102, 103 }, [8] = { 201, 202 }, [9] = { 301 }, [10] = { 999 } }
local list = {
	{ setID = 7, baseSetID = 7, name = "Wolf Mail", description = "Normal", expansionID = 5, classMask = 4 },
	{ setID = 8, baseSetID = 7, name = "Wolf Mail", description = "Heroic", expansionID = 5, classMask = 4 },
	{ setID = 9, baseSetID = 9, name = "Hidden", classMask = 0, hiddenUntilCollected = true, collected = false },
	{ setID = 10, baseSetID = 10, name = "Unreadable", classMask = 0 },
}
C_TransmogSets = {
	GetAllSets = function() return list end,
	GetSetPrimaryAppearances = function(id)
		local out = {}
		for i, s in ipairs(looks[id] or {}) do out[i] = { appearanceID = s, collected = true } end
		return out
	end,
}
local gameHas = {}
C_TransmogCollection = {
	GetSourceInfo = function(s) return sources[s] end,
	GetItemInfo = function(id) return id + 10, id + 100 end,
	PlayerHasTransmogItemModifiedAppearance = function(s) return gameHas[s] == true end,
}
local from = { "Raid > Boss" }
local items = {
	[1] = { n = "Wolf Helm", q = 4, e = "HEAD", c = 4, sc = 3, il = 45, rl = 40, ap = 11, k = 2, from = from },
	[2] = { n = "Wolf Hauberk", q = 4, e = "CHEST", c = 4, sc = 3, il = 45, rl = 40, ap = 12, k = 0 },
}

local read = T.Read(items)
local normal, heroic = read[1], read[2]
check("each variant is its own set; hidden and unreadable ones are left out", #read == 2 and normal.key == "tmog:7" and heroic.key == "tmog:8")
check("the variant is in the name", normal.name == "Wolf Mail (Normal)" and heroic.name == "Wolf Mail (Heroic)")
check("expansion and the class's armour type", normal.expansion == 5 and normal.armor == 3)
local p = normal.pieces[1]
check("a piece has a scan piece's fields, from GAH's item", p.id == 1 and p.n == "Wolf Helm" and p.q == 4 and p.e == "HEAD"
	and p.c == 4 and p.sc == 3 and p.il == 45 and p.rl == 40 and p.from == from)
check("its look and source come from the game", p.ap == 11 and p.src == 101 and heroic.pieces[1].ap == 21 and heroic.pieces[1].src == 201)
check("GAH's collected answer isn't copied to a source", heroic.pieces[1].k == 0)
check("an item nobody knows still has a name, and the set's levels", normal.pieces[3].n == "Item 3" and normal.pieces[3].il == 45
	and normal.pieces[3].rl == 40)

-- WHAT: An item GAH lacks is asked of the game. WHY: New items can be in the game before the next GAH scan.
C_Item = {
	GetItemInfoInstant = function(id) return id, "Armor", "Mail", "INVTYPE_LEGS", 1, 4, 3 end,
	GetItemInfo = function() return "Wolf Legs", "link", 3, 50, 42 end,
}
local legs = T.Read(items)[1].pieces[3]
check("an item GAH lacks comes from the game", legs.n == "Wolf Legs" and legs.e == "LEGS" and legs.c == 4 and legs.sc == 3
	and legs.q == 3 and legs.il == 50 and legs.rl == 42)

-- WHAT: 12.x secret values are never kept. WHY: PRD-003 story 40.
issecretvalue = function(v) return v == "Wolf Mail" or v == 5 end
local secret = T.Read(items)[1]
check("secret values are left out", secret.name == "Set 7 (Normal)" and secret.expansion == nil)
issecretvalue = nil

check("armour: classes sharing a type", T.ArmorOf(16 + 128 + 256) == 1 and T.ArmorOf(8) == 2 and T.ArmorOf(4096) == 3 and T.ArmorOf(35) == 4)
check("armour: mixed classes, none or nothing", T.ArmorOf(1 + 128) == nil and T.ArmorOf(0) == nil and T.ArmorOf(nil) == nil)

-- WHAT: The hidden set shows, and is counted, once collected.
check("hidden sets aren't counted", T.Count() == 3)
list[3].collected = true
check("a hidden set counts once collected", T.Count() == 4 and #T.Read(items) == 3)
list[3].collected = false

-- ---------------------------------------------------------------------------------------------
-- Through the Album, on Forever
-- ---------------------------------------------------------------------------------------------
items[3] = { n = "Wolf Legs", q = 4, e = "LEGS", c = 4, sc = 3, il = 45, rl = 40, ap = 13, k = 2 }
items[2].k = 2
GlobalAltHelper = { characters = {}, itemDB = { items = items, scannedAt = 100 } }
ATTAccountWideData = { Sources = { [101] = 1, [102] = 1, [103] = 1 } }
local unique = {}
AllTheThings = { AccountUniqueSources = unique, SearchForFieldContainer = function() return {} end }

-- WHAT: First without the game's sets: the scan set is finished and graded.
local all = C_TransmogSets
C_TransmogSets = nil
local A = ns.Album
local before = A.Data()
check("no transmog sets: the scan set shows", #before.sets == 1 and before.sets[1].key:find("stem:Wolf", 1, true) == 1
	and before.sets[1].collected == 3)
check("no transmog sets: nothing about names", #printed == 1 and printed[1]:find("free roll: 3", 1, true))
local gradeBefore = A.GradeOf(before.sets[1])
local pieceBefore = ns.Grades.Of(1)

-- WHAT: A patch adds the transmog sets: the count changes, so the list is rebuilt.
C_TransmogSets = all
local cat = A.Data()
local function find(key) return ns.SetPage.Find(cat, key) end
check("new transmog sets rebuild the list", cat ~= before and find("tmog:7") and find("tmog:8"))
check("the covered scan set is gone", #cat.sets == 2 and cat.replaced[before.sets[1].key] == find("tmog:7"))
check("the pieces and the set keep their grade", ns.Grades.Of(1) == pieceBefore
	and A.GradeOf(find("tmog:7")).grade == gradeBefore.grade and A.GradeOf(find("tmog:7")).edition == gradeBefore.edition)
local function told() local n = 0; for _, s in ipairs(printed) do if s:find("game's own names", 1, true) then n = n + 1 end end; return n end
check("the names line prints", told() == 1)
A.ClearCache(); A.Data()
check("the names line prints only once", told() == 1)

-- WHAT: Owned exactly when ATT says so, per source.
check("Normal is owned, Heroic with the same items isn't", find("tmog:7").collected == 3 and find("tmog:8").collected == 0)
ATTAccountWideData.Sources[201] = 1
cat = A.Data()
check("a source ATT learns counts on the next check", find("tmog:8").collected == 1)
unique[202] = 1
cat = A.Data()
check("a look ATT counts as shared counts in Unique mode", find("tmog:8").collected == 2)
AllTheThings.Settings = { Get = function() return true end }
cat = A.Data()
check("but not in Completionist mode", find("tmog:8").collected == 1 and cat.mode == "items")
AllTheThings.Settings = nil

-- WHAT: A filter click doesn't walk the game's list again.
cat = A.Data()
local calls = 0
local getAll = C_TransmogSets.GetAllSets
C_TransmogSets.GetAllSets = function() calls = calls + 1; return getAll() end
A.Data(true)
check("a filter click doesn't re-read the game's sets", calls == 0)
C_TransmogSets.GetAllSets = getAll

-- WHAT: The Album's filters, the set page's rows and header, and the Wardrobe's list take transmog sets.
check("in the Album under its armour type", #A.Filter(cat.sets, { armor = "Mail", level = "all", show = "all" }) == 2
	and #A.Filter(cat.sets, { armor = "Cloth", level = "all", show = "all" }) == 0 and A.Card(find("tmog:7")).armor == "Mail")
check("in its level group", A.SetLevel(find("tmog:8")) == 40)
local header = ns.SetPage.Header(find("tmog:7"), nil)
check("the set page shows it with its armour", header.name == "Wolf Mail (Normal)" and header.info:find("Mail, level 40", 1, true))
local rows = ns.SetPage.Rows(find("tmog:7"), cat.mode, ns.Grades.DB().pieces)
check("the set page lists its pieces with grades and sources", #rows == 3 and rows[1].name == "Wolf Helm" and rows[1].slot == "Head"
	and rows[1].grade and rows[1].source == "Raid > Boss")
check("the Wardrobe can pick it", ns.Wardrobe.Pick(cat.sets, "tmog:8") == find("tmog:8"))
local model = Test.Frame()
ns.SetPage.Dress(model, find("tmog:8"))
check("the model wears the Heroic sources", #model.tried == 2 and model.tried[1] == 201 and model.tried[2] == 202)

-- WHAT: The same first merge on Retail prints no names line.
db.sets.gameNamesTold = nil
function GetBuildInfo() return "12.1.7" end
local n = told()
A.ClearCache(); A.Data()
check("Retail isn't told about names", told() == n and db.sets.gameNamesTold == nil)
GetBuildInfo = nil

-- WHAT: The Album still works when the new file isn't loaded (a /reload without a restart).
ns.TransmogSets = nil
A.ClearCache()
check("without this file the Album shows the scan sets", #A.Data().sets == 1)

Test.Done()
