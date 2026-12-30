-- Tests for SetCatalogue.lua: grouping into game and named sets, the minimum size, counting modes, recount.
-- Usage: node tests/lua/run.js test-setcatalogue.lua addon/CollectorsCodex/SetCatalogue.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

local ns = Test.Namespace {}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local C = ns.SetCatalogue

-- WHAT: Builds an armour item record in GAH's saved shape. `sc` 1-4 = cloth..plate; k 0 = look not collected.
local function armour(n, e, sc, il, opt)
	opt = opt or {}
	return { n = n, e = e, c = opt.c or 4, sc = sc, il = il, rl = opt.rl or il, q = 2, ap = opt.ap, k = opt.k or 0, set = opt.set }
end
-- WHAT: Finds a built set by name. WHY: Tests read clearer by name than by position.
local function find(cat, name) for _, s in ipairs(cat.sets) do if s.name == name then return s end end end
local nextAp = 1000
-- WHAT: A fresh appearance number. WHY: Each piece has its own look unless a test shares one on purpose.
local function ap() nextAp = nextAp + 1; return nextAp end

-- WHAT: The pure helpers.
check("stem drops the last word", C.StemOf("Disciple's Gloves") == "Disciple's" and C.StemOf("Gloves") == nil)
check("common first words", C.CommonWords({ "The Postmaster's Tunic", "The Postmaster's Seal" }) == "The Postmaster's")
check("common last words without 'of'", C.CommonTail({ "Coif of The Five Thunders", "Kilt of The Five Thunders" }) == "The Five Thunders")
local lvl, guessed = C.PieceLevel({ rl = 0, il = 63 })
check("level guessed from item level when none is required", lvl == 58 and guessed == true)
lvl, guessed = C.PieceLevel({ rl = 20, il = 63 })
check("required level used when there is one", lvl == 20 and guessed == false)
lvl = C.PieceLevel({ rl = 0, il = 120 })
check("Forever: a guessed level stops at 60", lvl == 60)
-- WHAT: On Retail the cap is the game's max level (PRD-003 #41). WHY: Retail pieces go past 60.
function GetBuildInfo() return "12.1.7" end
function GetMaxLevelForPlayerExpansion() return 90 end
lvl = C.PieceLevel({ rl = 0, il = 120 })
check("Retail: a guessed level stops at the max level, 90", lvl == 90)
lvl = C.PieceLevel({ rl = 0, il = 70 })
check("Retail: a guessed level under the max isn't cut to 60", lvl == 65)
lvl, guessed = C.PieceLevel({ rl = 80, il = 300 })
check("Retail: a level-80 piece stays at 80", lvl == 80 and guessed == false)
GetBuildInfo, GetMaxLevelForPlayerExpansion = nil, nil

-- WHAT: A fixture with one example of each rule.
local items = {
	-- Named family, 4 cloth body slots, plus a matching cloak (an extra) and a staff (a weapon, left out).
	[101] = armour("Disciple's Gloves", "HAND", 1, 10, { ap = ap(), k = 2 }),
	[102] = armour("Disciple's Boots", "FEET", 1, 11, { ap = ap() }),
	[103] = armour("Disciple's Robe", "ROBE", 1, 12, { ap = ap() }),
	[104] = armour("Disciple's Belt", "WAIST", 1, 10, { ap = ap() }),
	[105] = armour("Disciple's Cloak", "CLOAK", 1, 11, { ap = ap() }),
	[106] = armour("Disciple's Staff", "2HWEAPON", 10, 11, { c = 2, ap = ap() }),
	-- Named family of only 3 pieces: below the minimum of 4 this build uses.
	[201] = armour("Rugged Gloves", "HAND", 2, 20, { ap = ap() }),
	[202] = armour("Rugged Boots", "FEET", 2, 20, { ap = ap() }),
	[203] = armour("Rugged Pants", "LEGS", 2, 21, { ap = ap() }),
	-- 4 pieces but only 2 slots: never a set.
	[301] = armour("Twin Gloves", "HAND", 1, 30, { ap = ap() }), [302] = armour("Twin Handwraps", "HAND", 1, 30, { ap = ap() }),
	[303] = armour("Twin Boots", "FEET", 1, 30, { ap = ap() }), [304] = armour("Twin Shoes", "FEET", 1, 30, { ap = ap() }),
	-- One name, two armour types (mail and plate), 4 slots each.
	[401] = armour("Brigade Gauntlets", "HAND", 3, 40, { ap = ap() }), [402] = armour("Brigade Boots", "FEET", 3, 40, { ap = ap() }),
	[403] = armour("Brigade Helm", "HEAD", 3, 40, { ap = ap() }), [404] = armour("Brigade Belt", "WAIST", 3, 40, { ap = ap() }),
	[411] = armour("Brigade Gauntlets", "HAND", 4, 40, { ap = ap() }), [412] = armour("Brigade Boots", "FEET", 4, 40, { ap = ap() }),
	[413] = armour("Brigade Helm", "HEAD", 4, 40, { ap = ap() }), [414] = armour("Brigade Belt", "WAIST", 4, 40, { ap = ap() }),
	-- One name, one armour type, two far-apart item levels: two sets.
	[501] = armour("Crusader's Gloves", "HAND", 3, 15, { ap = ap() }), [502] = armour("Crusader's Boots", "FEET", 3, 16, { ap = ap() }),
	[503] = armour("Crusader's Helm", "HEAD", 3, 17, { ap = ap() }), [504] = armour("Crusader's Belt", "WAIST", 3, 15, { ap = ap() }),
	[511] = armour("Crusader's Gloves", "HAND", 3, 50, { ap = ap() }), [512] = armour("Crusader's Boots", "FEET", 3, 51, { ap = ap() }),
	[513] = armour("Crusader's Helm", "HEAD", 3, 52, { ap = ap() }), [514] = armour("Crusader's Belt", "WAIST", 3, 50, { ap = ap() }),
	-- A game set of only 2 pieces, named "<piece> of <set>".
	[601] = armour("Coif of The Five Thunders", "HEAD", 3, 30, { ap = ap(), set = 99 }),
	[602] = armour("Kilt of The Five Thunders", "LEGS", 3, 30, { ap = ap(), set = 99 }),
	-- A game set holding two looks per slot (3 slots): two styles.
	[701] = armour("Soulforge Crown", "HEAD", 4, 63, { ap = 1, set = 200, rl = 0 }),
	[702] = armour("Soulforge Greathelm", "HEAD", 4, 63, { ap = 2, set = 200, rl = 0 }),
	[703] = armour("Soulforge Breastplate", "CHEST", 4, 63, { ap = 3, set = 200, rl = 0 }),
	[704] = armour("Soulforge Chestguard", "CHEST", 4, 63, { ap = 4, set = 200, rl = 0 }),
	[705] = armour("Soulforge Legplates", "LEGS", 4, 63, { ap = 5, set = 200, rl = 0 }),
	[706] = armour("Soulforge Leggings", "LEGS", 4, 63, { ap = 6, set = 200, rl = 0 }),
	-- Shared and duplicated looks: a named leather set whose boots share a look with a collected item outside any set,
	-- and whose gloves exist twice with one look.
	[801] = armour("Scout's Gloves", "HAND", 2, 25, { ap = 900 }), [802] = armour("Scout's Mitts", "HAND", 2, 25, { ap = 900 }),
	[803] = armour("Scout's Boots", "FEET", 2, 25, { ap = 901 }), [804] = armour("Scout's Vest", "CHEST", 2, 25, { ap = 902 }),
	[805] = armour("Scout's Cap", "HEAD", 2, 25, { ap = 903 }),
	[899] = armour("Old Boots", "FEET", 2, 5, { ap = 901, k = 2 }),
	-- Unnamed records are ignored.
	[999] = { e = "HAND", c = 4, sc = 1 },
}

local cat = C.Build(items, { mode = "looks", minPieces = 4 })

-- WHAT: Named sets.
local dis = find(cat, "Disciple's")
check("named family grouped, cloak joins, weapon left out", dis and #dis.pieces == 5 and dis.armor == 1, dis and #dis.pieces)
check("named set key matches GAH's", dis and dis.key == "stem:Disciple's:1:10")
check("owned of total counted", dis and dis.total == 5 and dis.collected == 1)
check("level range from required levels", dis and dis.minLevel == 10 and dis.maxLevel == 12)
check("3-piece named set left out at a minimum of 4", find(cat, "Rugged") == nil)
check("pieces in only 2 slots never make a set", find(cat, "Twin") == nil)
check("one name, two armour types: two sets named by type",
	find(cat, "Brigade (Mail)") and find(cat, "Brigade (Plate)") and find(cat, "Brigade (Mail)").armor == 3)
check("far-apart item levels: two sets labelled by item level",
	find(cat, "Crusader's (item level 15\226\128\14717)") and find(cat, "Crusader's (item level 50\226\128\14752)"))

-- WHAT: Game sets.
local five = find(cat, "The Five Thunders")
check("2-piece game set kept whatever the minimum", five and five.bonus == true and #five.pieces == 2 and five.key == "set:99")
local s1, s2 = find(cat, "Soulforge (style 1 of 2)"), find(cat, "Soulforge (style 2 of 2)")
check("several looks per slot split into styles", s1 and s2 and #s1.pieces == 3 and #s2.pieces == 3 and s1.key == "set:200:1")
check("style 1 takes the lowest look of each slot", s1 and s1.pieces[1].ap == 1 and s2 and s2.pieces[1].ap == 2)
check("level estimated when no level is required", s1 and s1.minLevel == 58 and s1.levelGuessed == true)

-- WHAT: Counting modes.
local scout = find(cat, "Scout's")
check("looks: a duplicate look counts once", scout and scout.total == 4, scout and scout.total)
check("looks: a look owned through another item counts", scout and scout.collected == 1, scout and scout.collected)
local catItems = C.Build(items, { mode = "items", minPieces = 4 })
local scoutI = find(catItems, "Scout's")
check("items: every item counts", scoutI and scoutI.total == 5, scoutI and scoutI.total)
check("items: a look owned through another item doesn't", scoutI and scoutI.collected == 0)
check("GAH's data is not changed", items[803].k == 0 and items[101].id == nil)

-- WHAT: Minimum size.
local cat3 = C.Build(items, { mode = "looks", minPieces = 3 })
check("minimum 3 keeps the 3-piece set", find(cat3, "Rugged") ~= nil and #cat3.sets == #cat.sets + 1)
check("default minimum is 3 (#16)", C.DEFAULT_MIN == 3 and C.Build(items, {}).minPieces == 3 and #C.Build(items, {}).sets == #cat3.sets)

-- WHAT: Order.
local sorted = true
for i = 2, #cat.sets do if cat.sets[i - 1].name:lower() > cat.sets[i].name:lower() then sorted = false end end
check("sets sorted by name", sorted)

-- WHAT: Recount: the live check upgrades pieces; each item is asked once; collected looks spread to shared pieces.
local asked = {}
C.Recount(cat, function(id) asked[#asked + 1] = id; return id == 102 or id == 801 end)
dis = find(cat, "Disciple's")
check("recount adds a newly collected piece", dis.collected == 2)
check("recount doesn't ask about pieces already collected", (function() for _, id in ipairs(asked) do if id == 101 then return false end end return true end)())
local seen, dup = {}, false
for _, id in ipairs(asked) do if seen[id] then dup = true end; seen[id] = true end
check("recount asks each item once", not dup)
scout = find(cat, "Scout's")
check("recount: newly collected gloves add to the look already owned through another item", scout.collected == 2, scout.collected)

-- ---------------------------------------------------------------------------------------------
-- The merge with transmog sets (#42)
-- ---------------------------------------------------------------------------------------------
do
	local Cat = ns.SetCatalogue
	-- WHAT: A set of one piece per look; `ids` gives the item numbers (default: the look's own number).
	local function mk(key, setID, looks, ids, k)
		local pieces = {}
		for i, ap in ipairs(looks) do
			pieces[i] = { id = ids and ids[i] or ap, n = "P" .. ap, e = "HEAD", c = 4, sc = 1, il = 20, rl = 15, ap = ap, k = k or 0 }
		end
		return { key = key, setID = setID, name = key, pieces = pieces, total = #looks, collected = 0 }
	end
	local ring = { key = "set:9", name = "set:9", pieces = { { id = 90, n = "Ring", e = "FINGER", c = 4, sc = 0 } } }
	local function scan(...) return { sets = { ... }, have = {}, mode = "looks", minPieces = 3 } end
	local function keys(cat) local t = {}; for i, s in ipairs(cat.sets) do t[i] = s.key end; return table.concat(t, ",") end
	local full, partly = mk("set:1", 1, { 1, 2 }), mk("set:2", 2, { 2, 3, 9 })
	local a, b = mk("tmog:5", 5, { 1, 2, 3 }), mk("tmog:6", 6, { 1, 2, 4 })

	local cat = scan(full, partly, ring)
	check("merge: no transmog sets leaves the catalogue as it is", Cat.Merge(cat, {}) == cat and Cat.Merge(cat, nil) == cat)
	local m = Cat.Merge(cat, { a, b })
	check("merge: covered set removed, partly overlapping and look-less ones stay", keys(m) == "set:2,set:9,tmog:5,tmog:6", keys(m))
	local m2 = Cat.Merge(scan(ring, partly, full), { b, a })
	check("merge: input order doesn't change the result", keys(m2) == keys(m) and m.replaced["set:1"].key == "tmog:5"
		and m2.replaced["set:1"].key == "tmog:5" and m.replaced["set:2"] == nil)
	check("merge: the inputs aren't changed", #cat.sets == 3 and a.quality == nil and cat.replaced == nil)

	-- WHAT: Two covered sets with other items for the same looks. WHY: The collected item (the graded one) must win,
	--       then the lowest number, whichever set comes first.
	local x, y = mk("set:3", 3, { 1, 2 }, { 301, 302 }, 0), mk("set:4", 4, { 1, 2 }, { 401, 299 }, 0)
	y.pieces[1].k = 2
	local function ids(c)
		local t = {}
		for _, p in ipairs(c.sets[1].pieces) do t[#t + 1] = p.ap .. "=" .. p.id end
		table.sort(t)
		return table.concat(t, ",")
	end
	local one, two = ids(Cat.Merge(scan(x, y), { a })), ids(Cat.Merge(scan(y, x), { a }))
	check("merge: a replaced set's own item stands for its look", one == "1=401,2=299,3=3", one)
	check("merge: the same items in either order", one == two, two)
	local owned = mk("tmog:7", 7, { 1, 2 })
	owned.armor = 4
	local c = Cat.Merge({ sets = {}, have = { [1] = true }, mode = "looks", minPieces = 3 }, { owned }).sets[1]
	check("merge: a look owned through another item counts; the class's armour wins", c.collected == 1 and c.armor == 4)
end

-- WHAT: Sets with nothing to collect are dropped after the merge (#46). WHY: Retail's scan has whole families of armour
--       with no look; they showed as "0 / 0" tiles that can't be finished (incident-008).
do
	local items = {}
	for i, e in ipairs({ "ROBE", "WAIST", "HAND" }) do
		items[i] = { n = "Mind-Seeker P" .. i, q = 4, e = e, c = 4, sc = 1, il = 10, rl = 1, k = 0 }
		items[10 + i] = { n = "Seen P" .. i, q = 4, e = e, c = 4, sc = 1, il = 10, rl = 1, ap = i == 1 and 5 or nil, k = 0 }
	end
	items[20] = { n = "Band of Kings", q = 4, e = "FINGER", c = 4, sc = 0, il = 10, rl = 1, set = 9 }
	local cat = C.Build(items, { mode = "looks", minPieces = 3 })
	check("build still lists look-less sets, as GAH's sets.js does", #cat.sets == 3, #cat.sets)
	local paused = 0
	local out = C.DropEmpty(cat, function() paused = paused + 1 end)
	check("look-less named and game sets are dropped; one piece with a look is enough", #out.sets == 1
		and out.sets[1].name == "Seen" and out.sets[1].total == 1, #out.sets)
	check("it pauses once a set and keeps the rest of the catalogue", paused == 3 and out.have == cat.have and out.mode == "looks")
end

-- WHAT: A set's expansion (PRD-003 #43): the most common among its pieces, the newer on a tie, nil when none is known.
do
	local function exps(...)
		local pieces = {}
		for i, e in ipairs({ ... }) do pieces[i] = { id = i, exp = e or nil } end
		return { pieces = pieces }
	end
	local e, known = C.ExpansionOf(exps(2, 1, 1))
	check("expansion: the most common one", e == 1 and known)
	check("expansion: the newer on a tie, in any order", C.ExpansionOf(exps(4, 7)) == 7 and C.ExpansionOf(exps(7, 4)) == 7)
	e, known = C.ExpansionOf(exps(false, 3, false))
	check("expansion: unknown pieces don't outvote a known one", e == 3 and not known)
	check("expansion: nil when none is known", (C.ExpansionOf(exps(false, false))) == nil)

	-- WHAT: Items the game loads later. WHY: A set starts under "Other" and must move once its items are known.
	local info, calls = { [1] = 2 }, 0
	local function ask(id) calls = calls + 1; return info[id] end
	local fill = { sets = {
		{ key = "set:1", pieces = { { id = 1 }, { id = 2 }, { id = 3 } } },
		{ key = "stem:X:1:10", pieces = { { id = 3 }, { id = 2 } } },
		{ key = "tmog:9", expansion = 6, pieces = { { id = 1 } } },
		{ key = "tmog:10", pieces = { { id = 1 } } },
	} }
	C.FillExpansions(fill, ask)
	check("fill: known pieces decide; none known stays unknown", fill.sets[1].expansion == 2 and fill.sets[2].expansion == nil)
	check("fill: transmog sets keep the game's answer, also when it's none", fill.sets[3].expansion == 6 and fill.sets[4].expansion == nil)
	check("fill: each item asked once", calls == 3, calls)
	info[2], info[3] = 8, 8
	C.FillExpansions(fill, ask)
	check("fill: items loaded since are picked up", fill.sets[1].expansion == 8 and fill.sets[2].expansion == 8 and calls == 5, calls)
	C.FillExpansions(fill, ask)
	check("fill: complete sets aren't asked again", calls == 5, calls)
end

Test.Done()
