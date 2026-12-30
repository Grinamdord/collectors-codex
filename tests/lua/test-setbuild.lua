-- Tests for the set build spread over frames (#45): the real readers, catalogue, Album and pages with a stand-in clock.
-- Usage: node tests/lua/run.js test-setbuild.lua addon/CollectorsCodex/Album.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

CreateFrame = Test.Frame
UIParent = {}
function time() return 1800000000 end
local timers, RunTimers = Test.StubTimers()
local db = { sets = { minPieces = 3 }, created = 1796608304 }
local printed, pages, open, redraws = {}, {}, nil, 0
local ns = Test.Namespace { InitDB = function() return db end, RegisterPage = function(p) pages[p.id] = p end,
	Print = function(s) printed[#printed + 1] = s end, CurrentPage = function() return open end, ShowPage = function() end }
for _, f in ipairs({ "GahBridge.lua", "AttBridge.lua", "SetCatalogue.lua", "TransmogSets.lua", "Grades.lua", "Zones.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
for _, f in ipairs({ "Card.lua", "SetPage.lua", "People.lua", "Cards.lua", "Here.lua", "Wardrobe.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
local A = ns.Album

-- WHAT: Each page built once, and the redraw of the open one, as the window does it.
local frames = {}
local function Draw(id)
	if not frames[id] then frames[id] = Test.Frame(); pages[id].Build(frames[id]) end
	pages[id].frame = frames[id]
	pages[id].Refresh(frames[id])
	return frames[id]
end
function ns.RefreshOpenPage() redraws = redraws + 1; Draw(open) end

-- WHAT: GAH's saved items: 60 families of 6 named pieces, 20 game sets (some with 3 styles) and pieces with shared looks.
-- WHY:  Covers every grouping path, with enough items for many frames; item numbers are spread out, so the sort in
--       blocks has several blocks to put in order.
local SLOTS = { "HEAD", "SHOULDER", "CHEST", "HAND", "LEGS", "FEET" }
local function Items()
	local items = {}
	for f = 1, 60 do
		for i, slot in ipairs(SLOTS) do
			items[(f * 7919 + i * 1301) % 200003] = { n = "Family" .. string.char(65 + f % 26) .. f .. " " .. slot, e = slot, c = 4,
				sc = f % 4 + 1, il = 10 + f % 50, rl = 5 + f % 50, ap = (f % 40) * 10 + i, k = (f + i) % 3 == 0 and 2 or 0, q = 2,
				from = { "World Drop > Cloth" } }
		end
	end
	for s = 1, 20 do
		for i, slot in ipairs(SLOTS) do
			for style = 1, s % 5 == 0 and 3 or 1 do
				items[300000 + s * 100 + i * 10 + style] = { n = "Relic" .. s .. " " .. slot .. style, e = slot, c = 4, sc = 4, il = 60,
					ap = 5000 + s * 100 + i * 10 + style, k = i == 1 and 2 or 0, q = 4, set = s }
			end
		end
	end
	return items
end
GlobalAltHelper = { itemDB = { scannedAt = 100, items = Items() }, characters = {} }

-- WHAT: The game's transmog sets: one covering game set 1 (its six looks), one with looks of its own.
C_TransmogSets = {
	GetAllSets = function() return { { setID = 7, name = "Covering", expansionID = 1 }, { setID = 8, name = "New", expansionID = 2 } } end,
	GetSetPrimaryAppearances = function(id)
		local t = {}
		for i = 1, 6 do t[i] = { appearanceID = id * 100 + i } end
		return t
	end,
}
C_TransmogCollection = { GetSourceInfo = function(src)
	local set, i = math.floor(src / 100), src % 100
	return { itemID = 300100 + i * 10 + 1, visualID = set == 7 and 5100 + i * 10 + 1 or 9000 + i }
end }
C_Item = { GetItemInfo = function(id) return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, id % 3 end }

-- WHAT: Everything in a table as text, keys in order. WHY: "Identical" means every field of every set and piece.
local function Dump(v)
	if type(v) ~= "table" then return tostring(v) end
	local keys, out = {}, {}
	for k in pairs(v) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return type(a) .. tostring(a) < type(b) .. tostring(b) end)
	for i, k in ipairs(keys) do out[i] = tostring(k) .. "=" .. Dump(v[k]) end
	return "{" .. table.concat(out, ",") .. "}"
end
-- WHAT: Runs frames until the build ends (`each` before every frame); returns how many. WHY: Stops at 5,000, so a build
--       that never ends fails instead of hanging the tests.
local function Frames(each)
	local n = 0
	while #timers > 0 and n < 5000 do n = n + 1; if each then each(n) end; RunTimers() end
	return n
end
-- WHAT: A clock that moves 1 ms each time it is read. WHY: Every build then runs out of time often, whatever the computer.
local ms = 0
local function SlowClock() ms = ms + 1; return ms end

-- ---------------------------------------------------------------------------------------------
-- The same sets either way
-- ---------------------------------------------------------------------------------------------
local whole = A.Data(true)
check("without the game's clock the build ends in one go", whole and #timers == 0 and #whole.sets > 60, whole and #whole.sets)
check("the data covers styles, a replaced set and a new one", whole and whole.replaced["set:1"]
	and Dump(whole.sets):find("style 3 of 3", 1, true) ~= nil and ns.SetPage.Find(whole, "tmog:8") ~= nil)
local wholeText = Dump(whole)

A.ClearCache()
debugprofilestop = SlowClock
local cat, why = A.Data(true)
check("a long build gives no sets yet, and says why", cat == nil and why == A.BUILDING and why:find("Building sets", 1, true) == 1)
local again = A.Data(true)
check("asking again doesn't start a second build", again == nil and #timers == 1)
local n = Frames()
check("the build takes many frames", n > 10, n)
check("the split build gives exactly the one-frame sets", Dump(A.Data(true)) == wholeText)

-- WHAT: A fast computer: the clock hardly moves. WHY: Forever's build must still finish promptly.
A.ClearCache()
debugprofilestop = function() ms = ms + 0.01; return ms end
check("a build within one frame's time is ready at once", A.Data(true) ~= nil and #timers == 0)

-- ---------------------------------------------------------------------------------------------
-- The pages
-- ---------------------------------------------------------------------------------------------
debugprofilestop = SlowClock
function GetRealZoneText() return "Westfall" end
db.album = { v = 2, level = "all" }
ns.SetPage.key = "set:2"
-- WHAT: Where each page shows its text while there are no sets.
local TEXT = { album = "summary", wardrobe = "summary", here = "levels", card = "message", cards = "message", set = "name" }
for _, id in ipairs({ "album", "wardrobe", "here", "card", "cards", "set" }) do
	A.ClearCache()
	open, redraws = id, 0
	local f = Draw(id)
	check(id .. ": shows that the sets are being built", f[TEXT[id]].text == A.BUILDING, f[TEXT[id]].text)
	Frames()
	check(id .. ": redrawn once with the sets when they're ready", redraws == 1 and f[TEXT[id]].text ~= A.BUILDING, redraws)
end
check("the Album lists the sets", #frames.album.list == #whole.sets and frames.album.summary.text:find(#whole.sets .. " sets", 1, true) == 1)
check("the Wardrobe lists the sets", #frames.wardrobe.list == #whole.sets)
check("the set page shows its set", frames.set.set and frames.set.set.key == "set:2")
A.ClearCache()
open, redraws = "settings", 0
A.Data(); Frames()
check("a page without sets isn't redrawn", redraws == 0)

-- ---------------------------------------------------------------------------------------------
-- Changes during a build
-- ---------------------------------------------------------------------------------------------
open = nil
A.ClearCache()
A.Data(true)
RunTimers()
db.sets.minPieces = 7
A.Data(true)
Frames()
local seven = A.Data(true)
check("a setting changed during a build starts it again", seven and seven.minPieces == 7 and #seven.sets < #whole.sets)
db.sets.minPieces = 3
A.Data(true)
RunTimers()
db.sets.minPieces = 7
local ran = 0
check("work can wait for the build", A.WhenReady("job", function() ran = ran + 1 end) == true)
check("changed back: the sets already built are used", A.Data(true) == seven)
Frames()
check("changed back: the waiting work still runs", ran == 1)
db.sets.minPieces = 3

-- WHAT: GAH scans while the build runs: new items every frame, then a finished scan.
A.ClearCache()
GlobalAltHelper.itemDB.items = Items()
printed = {}
A.Data(true)
Frames(function(i) GlobalAltHelper.itemDB.items[400000 + i] = { n = "Late Item" .. i } end)
check("items GAH adds during a build don't break it", Dump(A.Data(true)) == wholeText and #printed == 0, printed[1])
GlobalAltHelper.itemDB.scannedAt = 200
check("a new scan builds again", A.Data(true) == nil and #timers == 1)
Frames()

-- ---------------------------------------------------------------------------------------------
-- Waiting work, failures, no data
-- ---------------------------------------------------------------------------------------------
check("nothing waits when no build runs", A.WhenReady("job", function() end) == false)
A.ClearCache()
A.Data(true)
local order = {}
A.WhenReady("one", function() order[#order + 1] = "one"; error("boom") end)
A.WhenReady("one", function() order[#order + 1] = "twice" end)
A.WhenReady("two", function() order[#order + 1] = A.Data(true) and "two" or "too early" end)
printed = {}
Frames()
check("waiting work runs once each, in order, with the sets there", table.concat(order, ",") == "one,two", table.concat(order, ","))
check("an error in one prints a line and doesn't stop the next", #printed == 1 and printed[1]:find("one error", 1, true) == 1, printed[1])

A.ClearCache()
printed, open, redraws = {}, "album", 0
local merge, merges = ns.SetCatalogue.Merge, 0
ns.SetCatalogue.Merge = function() merges = merges + 1; error("bad set") end
Draw("album")
local frameCount = Frames()
check("a failed build says so once and isn't repeated", merges == 1 and #printed == 1 and printed[1]:find("bad set", 1, true)
	and frameCount < 5000, merges)
check("the page says it failed", frames.album.summary.text:find("could not be built", 1, true) ~= nil, frames.album.summary.text)
ns.SetCatalogue.Merge = merge
GlobalAltHelper.itemDB.scannedAt = 300
Draw("album"); Frames()
check("the next scan tries again", #frames.album.list == #whole.sets)

GlobalAltHelper.itemDB = nil
cat, why = A.Data()
check("no scan at all still says how to make one", cat == nil and why:find("/gah scanitems", 1, true) ~= nil and #timers == 0)

Test.Done()
