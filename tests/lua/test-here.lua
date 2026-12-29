-- Tests for Here.lua: matching a piece's source to the zone, the two lists (from here, world drops at these levels),
-- missing pieces and their sources, the alts to bring, the header and rows, the page following zone changes, and
-- world drops by the zone's range on Forever and by the character's level on Retail.
-- Usage: node tests/lua/run.js test-here.lua addon/CollectorsCodex/Here.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-in frames that keep texts, shown state, scripts and registered events.
local function Frame()
	local f = { shown = true, scripts = {}, events = {} }
	return setmetatable(f, { __index = function(_, k)
		if k == "SetText" then return function(self, s) self.text = s end end
		if k == "Show" then return function(self) self.shown = true end end
		if k == "Hide" then return function(self) self.shown = false end end
		if k == "IsVisible" or k == "IsShown" then return function(self) return self.shown end end
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		if k == "RegisterEvent" then return function(self, e) self.events[e] = true end end
		if k == "SetHeight" then return function(self, h) self.height = h end end
		if k == "GetVerticalScroll" then return function() return 0 end end
		if k == "CreateFontString" or k == "CreateTexture" then return function() return Frame() end end
		-- WHAT: Methods (Capitalised) do nothing; other missing fields are nil, as on real frames.
		if type(k) == "string" and k:match("^%u") then return function() end end
		return nil
	end })
end
local made = {}
function CreateFrame() local f = Frame(); made[#made + 1] = f; return f end
C_Timer = { After = function() end }
local zone, sub = "Westfall", ""
function GetRealZoneText() return zone end
function GetSubZoneText() return sub end

local db = { sets = { minPieces = 4 }, created = 1796608304 }
local pages, printed = {}, nil
local ns = Test.Namespace {
	InitDB = function() return db end,
	RegisterPage = function(p) pages[p.id] = p end,
	ShowPage = function() end, OpenPage = function() end,
	Print = function(s) printed = s end,
}
ns.GahBridge = { ItemsScannedAt = function() return 1 end, ItemsSavedMode = function() end, Items = function() return nil, {} end, Alts = function() return {}, true end }
ns.AttBridge = { Mode = function() return "looks" end, Checker = function() return function() return false end end }
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "SetPage.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
local events = #made + 1 -- WHAT: Here.lua's event frame is the next frame made. WHY: The tests fire zone events at it.
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local H = ns.Here
events = made[events]

check("page registered with a tab", pages.here and pages.here.title == "Here" and not pages.here.noTab)
check("listens for zone and area changes", events and events.events.ZONE_CHANGED_NEW_AREA and events.events.ZONE_CHANGED
	and events.events.ZONE_CHANGED_INDOORS)

-- ---------------------------------------------------------------------------------------------
-- Matching a source path to the place
-- ---------------------------------------------------------------------------------------------

local places = H.Places("Westfall", "Moonbrook")
check("places: zone and subzone, lower-case", #places == 2 and places[1] == "westfall" and places[2] == "moonbrook")
check("places: no empty or repeated names", #H.Places("Westfall", "") == 1 and #H.Places("Westfall", "westfall ") == 1
	and #H.Places("", nil) == 0)
check("a path part naming the zone matches", H.LineNames("Outdoor Zones > Westfall > Zone Drop", places))
check("capitals don't matter", H.LineNames("dungeons & raids > MOONBROOK > Boss", places))
check("only whole parts match", not H.LineNames("Westfall Brigade > Vendors", places)
	and not H.LineNames("World Drop > Cloth", places) and not H.LineNames(nil, places))
check("world drop recognised", H.IsWorldDrop({ from = { "Crafted Item > Tailoring", "World Drop > Mail" } })
	and not H.IsWorldDrop({ from = { "Tailoring > Armor" } }) and not H.IsWorldDrop({}))

-- ---------------------------------------------------------------------------------------------
-- The two lists
-- ---------------------------------------------------------------------------------------------

-- WHAT: A set with its own level and pieces { name, slot, look, collected (k), source paths }.
local function Set(key, armor, level, pieces)
	local s = { key = key, name = key, armor = armor, level = level, pieces = {}, total = 0, collected = 0 }
	for i, p in ipairs(pieces) do
		s.pieces[i] = { id = #key * 100 + i, n = p[1], e = p[2], ap = p[3], k = p[4], from = p[5] }
		if p[3] then
			s.total = s.total + 1
			if p[4] and p[4] > 0 then s.collected = s.collected + 1 end
		end
	end
	return s
end
local WD = { "World Drop > Mail" }
local sets = {
	-- WHAT: A Westfall zone drop, one piece left (named, closest to done).
	Set("Zone Set", 3, 15, { { "Zone Helm", "HEAD", 1, 2, { "Outdoor Zones > Westfall > Zone Drop" } },
		{ "Zone Boots", "FEET", 2, 0, { "Outdoor Zones > Westfall > Zone Drop" } } }),
	-- WHAT: A Moonbrook-only piece plus a world drop: named (the subzone), with the piece from here listed first.
	Set("Mine Set", 1, 40, { { "Mine Gloves", "HAND", 3, 0, WD }, { "Mine Belt", "WAIST", 4, 0, { "Moonbrook > Foreman" } },
		{ "Mine Robe", "ROBE", 5, 2, WD } }),
	-- WHAT: World drops at levels 12 and 18 (in Westfall's 10-20), and 30 (out of range).
	Set("Low Drop", 3, 12, { { "Low Chest", "CHEST", 6, 0, WD }, { "Low Legs", "LEGS", 7, 0, WD }, { "Low Feet", "FEET", 8, 2, WD } }),
	Set("Near Drop", 4, 18, { { "Near Chest", "CHEST", 9, 2, WD }, { "Near Legs", "LEGS", 10, 0, WD } }),
	Set("High Drop", 3, 30, { { "High Chest", "CHEST", 11, 0, WD } }),
	-- WHAT: Finished, crafted, and a cloak set with no armour type.
	Set("Done Drop", 3, 15, { { "Done Chest", "CHEST", 12, 2, WD } }),
	Set("Crafted Set", 2, 15, { { "Craft Chest", "CHEST", 13, 0, { "Tailoring > Armor" } } }),
	Set("Cloak Set", nil, 16, { { "Cloak A", "CLOAK", 14, 0, WD }, { "Ring", "FINGER", nil, nil, WD } }),
}

local r = H.Lookup(sets, "Westfall", "Moonbrook", "looks", 10, 20)
local function keys(list) local t = {} for i, e in ipairs(list) do t[i] = e.set.key end return table.concat(t, ",") end
check("from here: zone and subzone sets, fewest left first", keys(r.named) == "Zone Set,Mine Set", keys(r.named))
check("world drops: in the level range, fewest left first, not repeated from the named list",
	keys(r.level) == "Cloak Set,Near Drop,Low Drop", keys(r.level))
check("finished, crafted-only and out-of-range sets are left out", not keys(r.level):find("Done", 1, true)
	and not keys(r.level):find("Craft", 1, true) and not keys(r.level):find("High", 1, true))
local noRange = H.Lookup(sets, "Westfall", "", "looks", nil, nil)
check("a zone with no range: only the named list", keys(noRange.named) == "Zone Set" and #noRange.level == 0)
check("an unknown zone matches nothing", #H.Lookup(sets, "", "", "looks", nil, nil).named == 0)

-- WHAT: Missing pieces of the Moonbrook set: the piece from here first, then the rest in set order; owned left out.
local mine = r.named[2]
check("missing pieces: from here first", #mine.missing == 2 and mine.missing[1].name == "Mine Belt" and mine.missing[1].here
	and mine.missing[1].source == "Moonbrook > Foreman" and mine.missing[2].name == "Mine Gloves" and not mine.missing[2].here)
check("missing piece source and slot", mine.missing[2].source == "World Drop > Mail" and mine.missing[2].slot == "Hands")
check("a missing piece with no source says so",
	H.Missing(Set("X", 1, 5, { { "Bare", "HEAD", 1, 0, nil } }), "looks", {})[1].source == "Source unknown")
check("pieces without a look aren't missing", #r.level[1].missing == 1 and r.level[1].missing[1].name == "Cloak A")
-- WHAT: Two items with one look: one missing look when counting looks, two when counting items.
local twin = Set("Twin", 1, 5, { { "Twin A", "HEAD", 7, 0, WD }, { "Twin B", "HEAD", 7, 0, WD } })
check("same look listed once when counting looks", #H.Missing(twin, "looks", {}) == 1 and #H.Missing(twin, "items", {}) == 2)

-- ---------------------------------------------------------------------------------------------
-- Alts to bring
-- ---------------------------------------------------------------------------------------------

local alts = {
	{ name = "Alpha", armor = "Mail", classColor = "aad372", level = 60 },
	{ name = "Bravo", armor = "Plate", level = 40 },
	{ name = "Charlie", armor = "Mail", level = 30 },
	{ name = "Delta", armor = "Mail", level = 20 },
	{ name = "Echo", armor = "Mail", level = 10 },
	{ name = "Foxtrot", armor = "Mail", level = 5 },
}
local mail = H.Alts(sets[1], alts)
check("alts of the set's armour type, in roster order", #mail == 5 and mail[1].name == "Alpha" and mail[2].name == "Charlie")
check("a set with no armour type suggests no one", #H.Alts(sets[8], alts) == 0 and H.BringText(sets[8], alts) == "")
check("bring line: class colour, four names, then +N",
	H.BringText(sets[1], alts) == "Bring: |cffaad372Alpha|r, Charlie, Delta, Echo +1", H.BringText(sets[1], alts))
check("bring line when no alt wears it", H.BringText(sets[2], alts) == "No alt collects Cloth")

-- ---------------------------------------------------------------------------------------------
-- Header, rows and piece lines
-- ---------------------------------------------------------------------------------------------

local h = H.Header("Westfall", "Moonbrook", 10, 20, r)
check("title: zone and subzone", h.title == "Westfall \194\183 Moonbrook", h.title)
check("counts line", h.counts == "2 sets with a piece from here \194\183 3 world-drop sets at these levels", h.counts)
check("level line", h.levels:find("Levels 10\226\128\14720", 1, true) ~= nil, h.levels)
check("same subzone as zone: zone only", H.Header("Westfall", "westfall", 10, 20, r).title == "Westfall")
local city = H.Header("Stormwind City", "", nil, nil, noRange)
check("no range: says only sets from here are listed", city.levels:find("only sets with a piece from here", 1, true)
	and not city.counts:find("world-drop", 1, true), city.levels)
check("zone not known yet", H.Header("", "", nil, nil, noRange).levels:find("isn't known yet", 1, true))

local rows = H.Rows(r, 10, 20)
check("rows: heading, named sets, heading, world drops", #rows == 7 and rows[1].kind == "head" and rows[2].entry.set.key == "Zone Set"
	and rows[4].kind == "head" and rows[4].text == "World drops, levels 10\226\128\14720 (3)", rows[4] and rows[4].text)
local cityRows = H.Rows(noRange, nil, nil)
check("no range: no world-drop heading", #cityRows == 2 and cityRows[2].entry ~= nil)
check("an empty list says so", H.Rows({ named = {}, level = {} }, 10, 20)[2].kind == "note")
-- WHAT: More world-drop sets than the cap: the rest are counted on a closing note.
local many = { named = {}, level = {} }
for i = 1, H.MAX_LEVEL_SETS + 3 do many.level[i] = { set = sets[3], left = 1, missing = {} } end
local manyRows = H.Rows(many, 10, 20)
check("world drops capped, with a closing note", manyRows[#manyRows].kind == "note"
	and manyRows[#manyRows].text == "and 3 more: see the Album's level groups." and #manyRows == 2 + 1 + H.MAX_LEVEL_SETS + 1)
check("counts line names the cap", H.Header("Westfall", "", 10, 20, many).counts:find("(the 25 closest to done shown)", 1, true))

check("piece line: gold name from here, grey source", H.PieceText(mine.missing[1])
	== "|cffffd100Mine Belt|r (Waist)  |cff9d9d9dMoonbrook > Foreman|r", H.PieceText(mine.missing[1]))
check("piece line: plain name otherwise", H.PieceText(mine.missing[2]) == "Mine Gloves (Hands)  |cff9d9d9dWorld Drop > Mail|r")
check("info line", H.InfoText(sets[1]) == "Mail \194\183 level 15 \194\183 1 / 2 owned", H.InfoText(sets[1]))

-- ---------------------------------------------------------------------------------------------
-- The page: builds, fills, follows the zone
-- ---------------------------------------------------------------------------------------------

local dataCalls = {}
ns.Album.Data = function(skip) dataCalls[#dataCalls + 1] = skip and "skip" or "check"; return { sets = sets, mode = "looks" } end
ns.GahBridge.Alts = function() return alts, true end
local f = Frame()
pages.here.frame = f
local ok, err = pcall(pages.here.Build, f)
check("page builds", ok, err)
ok, err = pcall(pages.here.Refresh, f)
check("page fills for Westfall", ok and f.title.text == "Westfall" and dataCalls[1] == "check", err)
local shownBlocks = 0
for _, b in ipairs(f.blocks) do if b.shown then shownBlocks = shownBlocks + 1 end end
check("one block per set: 1 from here, 3 world drops", shownBlocks == 4, shownBlocks)
check("a block shows the set, its bring line and missing pieces", f.blocks[1].name.text == "Zone Set"
	and f.blocks[1].bring.text:find("Alpha", 1, true) and f.blocks[1].lines[1].text:find("Zone Boots", 1, true))
local opened
ns.ShowSet = function(key) opened = key end
f.blocks[1].scripts.OnClick(f.blocks[1])
check("clicking a block opens its set", opened == "Zone Set")

-- WHAT: Walking into Moonbrook while the page is open refreshes it without the ATT re-check.
sub = "Moonbrook"
events.scripts.OnEvent(events, "ZONE_CHANGED")
check("an area change refreshes the open page, skipping the ATT check", f.title.text == "Westfall \194\183 Moonbrook"
	and dataCalls[2] == "skip", f.title.text)
-- WHAT: With the page hidden, zone changes are ignored until it's opened.
f.shown = false
zone, sub = "Duskwood", ""
events.scripts.OnEvent(events, "ZONE_CHANGED_NEW_AREA")
check("a hidden page isn't refreshed", #dataCalls == 2)
-- WHAT: A page error on a zone change prints one line instead of erroring.
f.shown = true
ns.Album.Data = function() error("boom") end
events.scripts.OnEvent(events, "ZONE_CHANGED_NEW_AREA")
check("a failing refresh prints a line", printed and printed:find("boom", 1, true))
-- WHAT: No set data yet: the page says why.
ns.Album.Data = function() return nil, "Global Alt Helper has no item data yet." end
pages.here.Refresh(f)
check("no data: the reason shows", f.levels.text == "Global Alt Helper has no item data yet.")

-- WHAT: The set's record at the end of the info line (#12).
ns.Records = { ShortLine = function(key) return key == sets[1].key and "record 85 by Ann" or nil end }
check("info line with the record holder", H.InfoText(sets[1]) == "Mail \194\183 level 15 \194\183 1 / 2 owned \194\183 record 85 by Ann",
	H.InfoText(sets[1]))
ns.Records = nil

-- WHAT: The calendar line (#13), with a stand-in calendar: it gets the current zone, fills on refresh (even without
--       set data), redraws every TODAY_TICK seconds while shown, and is empty without Calendar.lua.
local asked = {}
ns.Calendar = {
	Today = function() return { day = 3 } end, DB = function() return {} end,
	HereLine = function(_, _, z) asked[#asked + 1] = z; return "You're in the hot zone, 1h left (" .. z .. ")" end,
}
zone = "Badlands"
pages.here.Refresh(f)
check("here line for the current zone", f.today.text == "You're in the hot zone, 1h left (Badlands)" and asked[1] == "Badlands",
	f.today.text)
local before = #asked
f.scripts.OnUpdate(f, H.TODAY_TICK - 1)
check("the line waits for the tick", #asked == before)
f.scripts.OnUpdate(f, 1)
check("the line redraws on the tick", #asked == before + 1)
ns.Calendar = nil
H.FillToday(f)
check("without Calendar.lua the line is empty", f.today.text == "")

-- ---------------------------------------------------------------------------------------------
-- World drops by game (#44): the zone's range on Forever, the character's level on Retail
-- ---------------------------------------------------------------------------------------------

-- WHAT: The names on the shown blocks, in order. WHY: Checks what the page ends up listing, not how.
local function Shown(frame)
	local t = {}
	for _, b in ipairs(frame.blocks) do if b.shown then t[#t + 1] = b.name.text end end
	return table.concat(t, ",")
end
ns.Album.Data = function() return { sets = sets, mode = "looks" } end
local myLevel = 30
function UnitLevel() return myLevel end
zone, sub = "Westfall", ""

-- WHAT: Forever, with a level 30 character and a map that has levels: neither changes the list.
local maps = { [1] = { lo = 25, hi = 35, mapType = 3, parentMapID = 9 }, [9] = { lo = 1, hi = 90, mapType = 2 } }
local myMap = 1
C_Map = {
	GetBestMapForUnit = function() return myMap end,
	GetMapInfo = function(id) return maps[id] end,
	GetMapLevels = function(id) return maps[id].lo, maps[id].hi end,
}
pages.here.Refresh(f)
check("Forever: the zone's range, whatever the character's level", Shown(f) == "Zone Set,Cloak Set,Near Drop,Low Drop"
	and f.levels.text:find("Levels 10\226\128\14720:", 1, true), Shown(f) .. " / " .. f.levels.text)
check("Forever: level-ups aren't listened for", not events.events.PLAYER_LEVEL_UP)

-- WHAT: A Retail client with max level 90; Here.lua is loaded again. WHY: It picks its events when it loads.
function GetBuildInfo() return "12.1.7", "1", "Dec 1 2026", 120107 end
GetMaxLevelForPlayerExpansion = function() return 90 end
local at = #made + 1
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
H, events = ns.Here, made[at]
local g = Frame()
pages.here.frame = g
pages.here.Build(g)

pages.here.Refresh(g)
check("Retail: sets from the zone, then world drops fitting the character's level", Shown(g) == "Zone Set,High Drop", Shown(g))
check("Retail: the level line names the character's level",
	g.levels.text:find("Levels 25\226\128\14735 (around your level 30)", 1, true), g.levels.text)

-- WHAT: The range's two ends: a level 30 set fits levels 25 to 35, not 24 or 36. The map has no levels here.
maps[1].lo, maps[1].hi = 0, 0
for level, want in pairs({ [24] = false, [25] = true, [35] = true, [36] = false }) do
	myLevel = level
	pages.here.Refresh(g)
	check("Retail: a level 30 set at character level " .. level, (Shown(g):find("High Drop", 1, true) ~= nil) == want, Shown(g))
end

-- WHAT: An old zone that scales 5-30 at level 90: levels 25-35, not 85-90. Then the same from a cave map inside it.
myLevel = 90
maps[1].lo, maps[1].hi = 5, 30
pages.here.Refresh(g)
check("Retail: an old zone holds the level to its own highest", Shown(g) == "Zone Set,High Drop"
	and g.levels.text:find("around level 30, the highest this zone scales to", 1, true), g.levels.text)
maps[2] = { lo = 0, hi = 0, mapType = 5, parentMapID = 1 }
myMap = 2
pages.here.Refresh(g)
check("Retail: a cave uses the levels of the zone it's in", g.levels.text:find("Levels 25\226\128\14735", 1, true), g.levels.text)
-- WHAT: No levels up to the continent, no map, or no map calls: the character's own level, ending at the max level.
maps[1].lo, maps[1].hi = 0, 0
pages.here.Refresh(g)
check("Retail: the continent's levels aren't used; the range ends at the max level",
	g.levels.text:find("Levels 85\226\128\14790 (around your level 90)", 1, true), g.levels.text)
myMap = nil
pages.here.Refresh(g)
check("Retail: no map falls back to the character's level", g.levels.text:find("your level 90", 1, true), g.levels.text)
-- WHAT: A map call that errors, then one giving a secret value: both count as no answer. WHY: PRD-003 story 40.
myMap = 1
local GetLevels = C_Map.GetMapLevels
C_Map.GetMapLevels = function() error("blocked") end
pages.here.Refresh(g)
check("Retail: a failing map call falls back to the character's level", g.levels.text:find("your level 90", 1, true), g.levels.text)
C_Map.GetMapLevels = GetLevels
maps[1].lo, maps[1].hi = 5, 30
function issecretvalue(v) return v == 30 end
pages.here.Refresh(g)
check("Retail: secret zone levels are ignored", g.levels.text:find("your level 90", 1, true), g.levels.text)
issecretvalue = nil
C_Map = nil
pages.here.Refresh(g)
check("Retail: no map calls falls back to the character's level", g.levels.text:find("your level 90", 1, true), g.levels.text)
local lo, hi, line = H.RetailLevels(3, 10, 30)
check("Retail: below the zone's lowest level", lo == 5 and hi == 15 and line:find("the lowest this zone scales to", 1, true), line)
check("Retail: the range starts at level 1", (H.RetailLevels(3)) == 1)

-- WHAT: A level-up while the page is open, with UnitLevel still giving the old level.
myLevel = 24
pages.here.Refresh(g)
check("Retail: level-ups are listened for", events.events.PLAYER_LEVEL_UP)
events.scripts.OnEvent(events, "PLAYER_LEVEL_UP", 25)
check("Retail: a level-up refreshes the open page with the new level", Shown(g) == "Zone Set,High Drop"
	and g.levels.text:find("your level 25", 1, true), g.levels.text)

-- WHAT: No known level: only the sets from the zone, and the page says why.
myLevel = 0
pages.here.Refresh(g)
check("Retail: an unknown level lists only the zone's sets", Shown(g) == "Zone Set"
	and g.levels.text:find("level isn't known yet", 1, true), g.levels.text)

Test.Done()
