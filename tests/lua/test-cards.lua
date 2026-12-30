-- Tests for People.lua and Cards.lua (#53): which sets give a card, who is on it, its pictures and texts, and the page
-- against stand-in frames: pointing shows the whole card, a click opens the set, nothing is saved, no tab on Retail.
-- Usage: node tests/lua/run.js test-cards.lua addon/CollectorsCodex/Cards.lua
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-in frames that also keep the texture they show. WHY: The pictures are what the page is about.
local function Frame()
	local f = Test.Frame()
	rawset(f, "SetTexture", function(self, t) self.texture = t end)
	rawset(f, "CreateTexture", function() return Frame() end)
	return f
end
function CreateFrame() return Frame() end

-- WHAT: A set of `n` items, `have` of them collected.
local function Set(key, name, n, have, level, armor)
	local s = { key = key, name = name, total = n, collected = have, armor = armor, minLevel = level, maxLevel = level, pieces = {} }
	for i = 1, n do s.pieces[i] = { id = level * 100 + i, e = "CHEST", ap = i, rl = level, c = 4, sc = armor } end
	return s
end
local flax = Set("stem:Flax:1:5", "Flax", 5, 5, 5, 1)
local four = Set("stem:Copper Chain:3:10", "Copper Chain", 4, 4, 10, 3)
local almost = Set("stem:Knitted:1:10", "Knitted", 6, 5, 10, 1)
local ranger = Set("stem:Tanned Leather:2:17", "Tanned Leather", 6, 6, 17, 2)
local new = Set("stem:Someday:4:40", "Someday", 8, 8, 40, 4)
local sets = { new, ranger, almost, four, flax }

local db, cat, why = { sets = { minPieces = 3 } }, nil, nil
local page, shown, grades = nil, nil, { [ranger.key] = { grade = 80, edition = "Gold" }, [flax.key] = { grade = 20, edition = "Bronze" } }
local ns = Test.Namespace {
	InitDB = function() return db end,
	RegisterPage = function(p) if p.id == "cards" then page = p end end,
	ShowSet = function(key) shown = key end,
}
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "People.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
ns.Album.Data = function() return cat, why end
ns.Album.GradeOf = function(s) return grades[s.key] end
ns.Album.ItemIcon = function(id) return "icon" .. tostring(id) end
local P, C = ns.People, ns.Cards

-- WHAT: Which sets give a card.
check("five items, all collected: a card", P.GivesCard(flax))
check("four items: no card", not P.GivesCard(four))
check("unfinished: no card", not P.GivesCard(almost))
check("a set with nothing to collect: no card", not P.GivesCard({ total = 0, collected = 0, pieces = { {}, {}, {}, {}, {} } }))
local list = C.List(sets, ns.Album.GradeOf)
check("only the three finished sets of five or more, lowest level first",
	#list == 3 and list[1].set == flax and list[2].set == ranger and list[3].set == new, #list)

-- WHAT: The people.
check("the same set always gives the same person", P.Of(flax) == P.Of(Set("stem:Flax:1:5", "Flax", 5, 5, 5, 1)) and P.Of(flax).role == "The Newly Risen")
local n, art, whole = 0, {}, true
for key, p in pairs(P.LIST) do
	n = n + 1
	if type(p.role) ~= "string" or #p.role < 5 or type(p.line) ~= "string" or #p.line < 5 or type(p.art) ~= "string" or art[p.art] or not key:match("^%a+:.") then whole = false end
	art[p.art or ""] = true
end
check("25 people, each complete and with a painting of its own", n == 25 and whole, n)

-- WHAT: Pictures and texts.
local a = C.Art(list[2])
check("the body follows the armour type, the metal the edition", a.body:match("body%-leather%.jpg$") and a.badge:match("badge%-leather%.png$")
	and a.frame:match("frame%-gold%.png$") and a.tile:match("tile%-gold%.png$") and a.painting:match("tanned%-leather%.jpg$"), a.body .. a.frame)
a = C.Art(list[3])
check("no person: no painting, still a frame", a.painting == nil and a.frame:match("frame%-bronze%.png$") and a.body:match("body%-plate%.jpg$"), a.body)
check("no armour type of its own: the neutral body", C.Art({ set = { pieces = {} } }).body:match("body%-any%.jpg$") ~= nil)
local t = C.Texts(list[2])
check("texts: role, set, grade, items, line", t.title == "The Young Ranger" and t.set:match("^Tanned Leather.*Leather.*Level 17$")
	and t.grade:match("^Gold edition.*80$") and t.items == "6 items, all collected" and t.line:match("They were mine"), t.set .. t.grade)
t = C.Texts(list[3])
check("texts without a person: the set's own name, not graded", t.title == "Someday" and t.grade == "Not graded yet" and t.set:match("^Plate"), t.title .. t.grade)
check("summary: none, one, more", C.Summary(0) == "" and C.Summary(1):match("^1 card from") and C.Summary(3):match("^3 cards from"))

-- WHAT: The page.
local before = 0; for _ in pairs(db) do before = before + 1 end
local f = Frame()
page.Build(f)
why = "Building sets"
page.Refresh(f)
check("sets not ready: says so, shows no card", f.message.text == "Building sets" and not f.whole.shown and not f.scroll.shown, f.message.text)
cat, why = { sets = { four, almost }, mode = "looks" }, nil
page.Refresh(f)
check("no cards: says how to get one", f.message.text:match("5 or more items") and not f.whole.shown, f.message.text)
cat = { sets = sets, mode = "looks" }
page.Refresh(f)
check("three small cards, the first shown whole", f.tiles[3].shown and not f.tiles[4].shown and f.whole.shown and f.whole.title.text == "The Newly Risen"
	and f.message.text == "", f.whole.title.text)
f.tiles[2].scripts.OnEnter(f.tiles[2])
check("pointing at a card shows it whole and marks it", f.whole.title.text == "The Young Ranger" and f.whole.painting.texture:match("tanned%-leather")
	and f.tiles[2].glow.shown and not f.tiles[1].glow.shown, f.whole.title.text)
page.Refresh(f)
check("the card pointed at stays after a redraw", f.whole.title.text == "The Young Ranger")
f.tiles[3].scripts.OnEnter(f.tiles[3])
check("a set nobody is painted for: its item's icon, no painting", f.whole.icon.shown and not f.whole.painting.shown and f.whole.icon.texture == "icon4001", f.whole.icon.texture)
f.tiles[2].scripts.OnClick(f.tiles[2])
check("a click opens the set's page", shown == ranger.key, shown)
grades[ranger.key] = { grade = 97, edition = "Masterwork" }
page.Refresh(f)
check("a better edition changes the metal by itself", f.tiles[2].metal.texture:match("tile%-masterwork"), f.tiles[2].metal.texture)
ranger.collected = 5
page.Refresh(f)
check("a set no longer finished loses its card", not f.tiles[3].shown and f.tiles[2].card.set == new)
ranger.collected = 6
-- WHAT: 25 cards: 7 rows, of which 5 are kept as frames.
local many = {}
for i = 1, 25 do many[i] = Set("stem:Many:1:" .. i, "Many " .. i, 5, 5, i, 1) end
cat = { sets = many, mode = "looks" }
page.Refresh(f)
f.scroll.scroll = 3 * 140 + 10
f.scroll.scripts.OnVerticalScroll(f.scroll)
check("scrolled: the tiles move to the rows in view", f.tiles[1].card.set == many[13] and f.tiles[13].card.set == many[25] and not f.tiles[14].shown)
local after = 0; for _ in pairs(db) do after = after + 1 end
check("nothing is saved", before == after and db.cards == nil)

-- WHAT: On Retail the file adds nothing.
local retailPage
local retail = Test.Namespace { RegisterPage = function(p) retailPage = p end }
retail.Game.IsRetail = function() return true end
assert(loadfile(ADDON_FILE))("CollectorsCodex", retail)
check("Retail: no Cards tab", retailPage == nil and retail.Cards == nil)
Test.Done()
