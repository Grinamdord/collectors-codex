-- Tests for People.lua and Cards.lua (#53, #54, #63): which sets give a card, who is on it, its pictures and texts, and the page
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
-- WHAT: A set without an armour type. WHY: The only kind that still has no person.
local new = Set("stem:Someday::40", "Someday", 8, 8, 40, nil)
local sets = { new, ranger, almost, four, flax }

local db, cat, why = { sets = { minPieces = 3 } }, nil, nil
local pages = 0 -- WHAT: How often the page was asked to redraw itself.
local page, shown, grades = nil, nil, { [ranger.key] = { grade = 80, edition = "Gold" }, [flax.key] = { grade = 20, edition = "Bronze" } }
local ns = Test.Namespace {
	InitDB = function() return db end,
	RegisterPage = function(p) if p.id == "cards" then page = p end end,
	ShowSet = function(key) shown = key end,
}
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "People.lua", "CardRules.lua", "CardMatch.lua" }) do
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

-- WHAT: The shared people (#55): every field, no painting or role twice, in order, and who a set gets.
local bad, roles, last = {}, {}, 0
for _, p in pairs(P.LIST) do roles[p.role] = true end
for i, p in ipairs(P.SHARED) do
	local place = (tonumber(p.armor) or 0) * 10 + (tonumber(p.group) or 0)
	if not (ns.SetCatalogue.ARMOR[p.armor] and p.group and p.group >= 1 and p.group <= 6 and p.shared and type(p.role) == "string" and #p.role >= 5
		and type(p.line) == "string" and #p.line >= 5 and type(p.art) == "string" and p.art:match("^[%w%-]+$")) or art[p.art] or roles[p.role] or place < last then bad[#bad + 1] = tostring(p.role or i) end
	art[p.art or ""], roles[p.role or ""], last = true, true, place
end
check("30 shared people, each complete, low to high, with a role and painting of its own", #P.SHARED == 30 and #bad == 0, table.concat(bad, ", "))
local function Who(armor, level, name) return P.Of(Set("stem:" .. (name or "Other") .. ":" .. armor .. ":" .. level, "Other", 5, 0, level, armor)) end
local wrong, seen, kinds = {}, {}, 0
for armor = 1, 4 do for group = armor == 4 and 4 or 1, 6 do for i = 1, 40 do
	local p = Who(armor, group * 10 - i % 10, "Set " .. i)
	if not p or p.armor ~= armor or p.group ~= group then wrong[#wrong + 1] = armor .. "/" .. group end
	if p and not seen[p] then seen[p] = true; kinds = kinds + 1 end
end end end
check("a set gets someone of its armour type and levels, and everybody is used", #wrong == 0 and kinds == 30, kinds .. " " .. table.concat(wrong, ", "))
check("the choice is fixed: these sets keep these people", Who(1, 55, "Alpha").role == "The Shadow Oracle" and Who(1, 55, "Beta").role == "The Frost Magistrate"
	and Who(1, 55, "Gamma").role == "The Star Thief" and Who(1, 55, "Delta").role == "The Shadow Oracle")
check("no one at those levels: the nearest", Who(4, 5).role == "The Siege Smith" and Who(4, 30).role == "The Siege Smith" and Who(1, 75).group == 6)
check("a set's own person comes before a shared one", P.Of(flax).shared == nil and P.Of(new) == nil)
local keep = P.SHARED
P.SHARED = { { armor = 1, group = 2, role = "low" }, { armor = 1, group = 4, role = "high" } }
check("two groups equally near: the lower one", Who(1, 25).role == "low" and Who(1, 31).role == "high")
P.SHARED = keep
local late = Set("stem:Late:2:5", "Late", 5, 0, 5, 2)
local early = P.Of(late)
for _, p in ipairs(late.pieces) do p.rl = 45 end
ns.SetCatalogue.SetLevels(late)
check("a set whose levels are corrected gets the person of its new level", early.group == 1 and P.Of(late).group == 5)

-- WHAT: Pictures and texts.
local a = C.Art(list[2])
check("the body follows the armour type, the metal the edition", a.body:match("body%-leather%.jpg$") and a.badge:match("badge%-leather%.png$")
	and a.frame:match("frame%-gold%.png$") and a.tile:match("tile%-gold%.png$") and a.painting:match("tanned%-leather%.jpg$"), a.body .. a.frame)
a = C.Art(list[3])
check("no person: no painting, still a frame", a.painting == nil and a.frame:match("frame%-bronze%.png$") and a.body:match("body%-any%.jpg$"), a.body)
check("no armour type of its own: the neutral body", C.Art({ set = { pieces = {} }, key = "x" }).body:match("body%-any%.jpg$") ~= nil)
local t = C.Texts(list[2])
check("texts: role, set, grade, items, line", t.title == "The Young Ranger" and t.set:match("^Tanned Leather.*Leather.*Level 17$")
	and t.grade == "Gold, grade 80: +1 on two sides" and t.rule == "Cunning" and t.ruleText:match("equal numbers") and t.line:match("They were mine"), t.set .. t.grade)
t = C.Texts(list[3])
check("texts without a person: the set's own name, not graded", t.title == "Someday" and t.grade == "Not graded yet" and t.set:match("Level 40$"), t.title .. t.grade)
local shared = C.Of(Set("stem:Other:4:40", "Other", 5, 5, 40, 4))
t = C.Texts(shared)
check("a shared person: the set's name is the title, the role stands below it", t.title == "Other" and t.set:match("^The Siege Smith.*Plate.*Level 40$") and t.line == "This is the small one."
	and C.Art(shared).painting:match("siege%-smith%.jpg$"), t.title .. " " .. t.set)
check("a set without an armour type says it has no rule", C.Texts({ set = Set("x", "Rings", 5, 5, 5, nil) }).rule == "No armour rule")
local function S(n, all, won) local l = {}; for i = 1, all do l[i] = {} end; for i = 1, won or 0 do l[all + i] = { char = "c" .. i } end return C.Summary(n, l) end
check("summary: none, one, more, filtered", S(0, 0) == "" and S(1, 1):match("^1 card from") and S(3, 3):match("^3 cards from")
	and S(1, 3):match("^1 of 3 cards") and S(0, 3):match("^0 of 3 cards"))
check("summary: fewer than five say how many are missing", S(3, 3):match("2 more needed to play$") and S(5, 5):match("click one to open its set$"), S(3, 3))
check("summary: character cards are counted apart, and one of them helps to fill a hand", S(27, 25, 2):match("^25 cards from your finished sets and 2 won") and S(5, 3, 2):match("1 more needed") and S(2, 25, 1):match("^2 of 26 cards"), S(5, 3, 2))

-- WHAT: The orders and the filter.
local function Order(l) local out = {}; for i, c in ipairs(l) do out[i] = c.set.name end; return table.concat(out, ", ") end
check("by cost: cheapest first", Order(C.Sort(list, "cost")) == "Flax, Tanned Leather, Someday", Order(list))
check("by edition: best first, not graded last", Order(C.Sort(list, "edition")) == "Tanned Leather, Flax, Someday", Order(list))
check("by name: the name on the card", Order(C.Sort(list, "name")) == "Someday, Flax, Tanned Leather", Order(list))
check("one armour type only", Order(C.Filter(list, "Leather")) == "Tanned Leather" and #C.Filter(list, "Mail") == 0 and #C.Filter(list, "all") == 3)
check("other: sets without an armour type", #C.Filter({ { set = { } }, list[2] }, "other") == 1)
check("other: also character cards, which come first of their cost", #C.Filter({ { char = "x" }, list[2] }, "other") == 1 and C.Sort({ list[2], { char = "x", key = "npc:x", cost = list[2].cost, person = { role = "X" } } }, "cost")[1].char == "x")

-- WHAT: The sets closest to a card (#56).
do
	local function Keys(l) local out = {}; for i, s in ipairs(l) do out[i] = s.key end return table.concat(out, ",") end
	local all = { Set("two", "B", 6, 4, 5, 1), Set("one", "C", 5, 4, 5, 1), Set("oneBig", "D", 8, 7, 5, 1), Set("done", "E", 5, 5, 5, 1), Set("small", "F", 4, 3, 5, 1), Set("oneLow", "G", 5, 4, 2, 1), Set("none", "A", 5, 0, 5, 1) }
	check("closest: fewest left, then the larger share, then the lower level; no finished or small sets", Keys(C.Closest(all, 9)) == "oneBig,oneLow,one,two,none", Keys(C.Closest(all, 9)))
	check("closest: at most as many as asked, and none of nothing", Keys(C.Closest(all, 2)) == "oneBig,oneLow" and #C.Closest({}, 5) == 0)
end

-- WHAT: The page.
local before = 0; for _ in pairs(db) do before = before + 1 end
local f = Frame()
page.Build(f)
why = "Building sets"
page.Refresh(f)
check("sets not ready: says so, shows no card", f.message.text == "Building sets" and not f.whole.shown and not f.scroll.shown, f.message.text)
cat, why = { sets = { four, almost }, mode = "looks" }, nil
page.Refresh(f)
check("no cards: says how to get one and how many it takes", f.message.text:match("5 or more items") and f.message.text:match("You need 5 cards to play") and not f.whole.shown, f.message.text)
local row = f.near.rows[1]
check("and lists the closest set, without one too small", f.near.shown and row.shown and row.name.text == "Knitted" and row.left.text == "1 to go" and row.info.text:match("5 of 6$") and not f.near.rows[2].shown and not f.nearby.shown, row.info.text)
row.scripts.OnClick(row)
check("a click on it opens the set's page", shown == almost.key, shown)
cat = { sets = sets, mode = "looks" }
page.Refresh(f)
check("three small cards, the first shown whole", f.tiles[3].shown and not f.tiles[4].shown and f.whole.shown and f.whole.title.text == "The Newly Risen"
	and f.message.text == "", f.whole.title.text)
check("three cards: how many are missing, and the closest sets under them", f.summary.text:match("2 more needed to play$") and f.near.shown and f.scroll.shown and not f.nearby.shown, f.summary.text)
f.tiles[2].scripts.OnEnter(f.tiles[2])
check("pointing at a card shows it whole and marks it", f.whole.title.text == "The Young Ranger" and f.whole.painting.texture:match("tanned%-leather")
	and f.tiles[2].glow.shown and not f.tiles[1].glow.shown, f.whole.title.text)
page.Refresh(f)
local cost = f.whole.cost.text
local green, sum = 0, 0
for i = 1, 4 do
	if f.whole.stones[i].texture:match("stone%-raised%.png$") then green = green + 1 end
	sum = sum + f.whole.sides[i].text
end
check("cost and four numbers on the whole card, two marked for Gold", cost == 2 and f.tiles[2].cost.text == 2 and green == 2 and sum == 18, green .. " " .. sum)
check("the card pointed at stays after a redraw", f.whole.title.text == "The Young Ranger")
f.tiles[3].scripts.OnEnter(f.tiles[3])
check("a set without a person: its item's icon, no painting", f.whole.icon.shown and not f.whole.painting.shown and f.whole.icon.texture == "icon4001", f.whole.icon.texture)
f.tiles[2].scripts.OnClick(f.tiles[2])
check("a click opens the set's page", shown == ranger.key, shown)
grades[ranger.key] = { grade = 97, edition = "Masterwork" }
page.Refresh(f)
check("a better edition changes the metal by itself", f.tiles[2].metal.texture:match("tile%-masterwork"), f.tiles[2].metal.texture)
f.tiles[2].scripts.OnEnter(f.tiles[2])
sum = 0; for i = 1, 4 do sum = sum + f.whole.sides[i].text end
check("and its numbers, but not its cost", sum == 20 and f.whole.cost.text == cost, sum)

-- WHAT: The filter chips and the Sort button.
ns.ShowPage = function(id) pages = pages + 1; if id == "cards" then page.Refresh(f) end end
local function Chip(value) for _, b in ipairs(f.chips) do if b.value == value then return b end end end
f.scroll.scroll = 200
Chip("Leather").scripts.OnClick(Chip("Leather"))
check("a chip shows one armour type, from the top", pages == 1 and f.scroll.scroll == 0 and f.tiles[1].card.set == ranger and not f.tiles[2].shown
	and f.summary.text:match("^1 of 3") and Chip("Leather").selected and not Chip("all").selected, f.summary.text)
Chip("Mail").scripts.OnClick(Chip("Mail"))
check("no card of that type: says so and keeps the chips", f.message.text:match("^None of your cards") and not f.whole.shown and Chip("all").shown, f.message.text)
page.Refresh(f)
check("the choice is saved", db.setCards.armor == "Mail" and f.message.text:match("^None"))
Chip("all").scripts.OnClick(Chip("all"))
f.sort.scripts.OnClick(f.sort, "LeftButton")
check("Sort steps on: best edition first", db.setCards.sort == "edition" and f.tiles[1].card.set == ranger and f.sort.text == "Sort: Edition", f.sort.text)
f.sort.scripts.OnClick(f.sort, "RightButton")
check("and back with the right button", db.setCards.sort == "cost" and f.tiles[1].card.set == flax)
db.setCards = { armor = "Paper", sort = 7 }
page.Refresh(f)
check("an unknown saved choice becomes the first", db.setCards.armor == "all" and db.setCards.sort == "cost" and f.tiles[3].shown)
ranger.collected = 5
page.Refresh(f)
check("a set no longer finished loses its card", not f.tiles[3].shown and f.tiles[2].card.set == new)
ranger.collected = 6
-- WHAT: 25 cards: 7 rows, of which 5 are kept as frames.
local many = {}
for i = 1, 25 do many[i] = Set("stem:Many:1:" .. i, "Many " .. i, 5, 5, i, 1) end
cat = { sets = many, mode = "looks" }
page.Refresh(f)
check("nothing unfinished: no list and no button", not f.near.shown and not f.nearby.shown)
many[26] = almost
page.Refresh(f)
check("with cards enough the closest sets wait behind a button", not f.near.shown and f.nearby.shown and f.nearby.text == "Closest sets" and f.scroll.shown)
f.nearby.scripts.OnClick(f.nearby)
check("the button shows them in place of the cards", f.near.shown and f.near.rows[1].set == almost and not f.scroll.shown and not f.sort.shown and not f.chips[1].shown and f.whole.shown and f.nearby.text == "Your cards")
f.nearby.scripts.OnClick(f.nearby)
check("and brings the cards back", not f.near.shown and f.scroll.shown and f.sort.shown and f.chips[1].shown)
many[26] = nil
-- WHAT: Two sets and four character cards: six cards, yet two short of a hand.
ns.CardNpcs = { Won = function() local out = {}; for i = 1, 4 do out[i] = { char = "c" .. i, key = "npc:c" .. i, cost = 1, sides = { 1, 1, 1, 1 }, up = {}, trait = { "X", "Y" }, person = { role = "C" .. i, line = "L", art = "a" }, foe = { place = "P", zone = "Z" } } end return out end }
cat = { sets = { flax, new, almost }, mode = "looks" }
page.Refresh(f)
check("too few to play but two rows of cards: the button, so the list stays on the page", f.summary.text:match("2 more needed to play$") and not f.near.shown and f.nearby.shown, f.summary.text)
ns.CardNpcs, cat = nil, { sets = many, mode = "looks" }
page.Refresh(f)
f.scroll.scroll = 3 * 140 + 10
f.scroll.scripts.OnVerticalScroll(f.scroll)
check("scrolled: the tiles move to the rows in view", f.tiles[1].card.set == many[13] and f.tiles[13].card.set == many[25] and not f.tiles[14].shown)
local after = 0; for _ in pairs(db) do after = after + 1 end
local saved = 0; for _ in pairs(db.setCards) do saved = saved + 1 end
check("only the filter and the order are saved", after == before + 1 and saved == 2 and db.cards == nil)

-- WHAT: On Retail the file adds nothing.
local retailPage
local retail = Test.Namespace { RegisterPage = function(p) retailPage = p end }
retail.Game.IsRetail = function() return true end
assert(loadfile(ADDON_FILE))("CollectorsCodex", retail)
check("Retail: no Cards tab", retailPage == nil and retail.Cards == nil)
Test.Done()
