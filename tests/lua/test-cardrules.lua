-- Tests for CardRules.lua (#54): a card's cost, its four numbers, what each edition raises, and the armour rules.
-- Usage: node tests/lua/run.js test-cardrules.lua addon/CollectorsCodex/CardRules.lua
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check
local ns = Test.Namespace()
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua" }) do assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns) end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local R = ns.CardRules

local function Sum(t) return t[1] + t[2] + t[3] + t[4] end

-- WHAT: Cost: 1 point per 10 levels, rounded up.
local costs = {}
for i, level in ipairs({ 1, 10, 11, 20, 21, 50, 51, 60 }) do costs[i] = R.Cost(level) end
check("cost by level", table.concat(costs, " ") == "1 1 2 2 3 5 6 6", table.concat(costs, " "))
check("no level or an odd one still has a cost", R.Cost(nil) == 1 and R.Cost(0) == 1 and R.Cost(70) == 6)

-- WHAT: Fixed values. WHY: Every client must get the same numbers; a change to the formula or the hash must be noticed.
local function Text(key, level, armor, edition) return table.concat(R.Of(key, level, armor, edition).sides, "-") end
check("fixed numbers: cloth, leather, mail, plate", Text("stem:Flax:1:5", 5, 1) == "2-2-3-8" and Text("stem:Tanned Leather:2:17", 17, 2) == "5-4-4-3"
	and Text("stem:Worn Mail:3:11", 11, 3) == "3-4-4-5" and Text("stem:Glory:4:60", 60, 4) == "3-10-6-4")
check("fixed numbers with an edition", Text("stem:Flax:1:5", 5, 1, "Gold") == "2-2-4-9", Text("stem:Flax:1:5", 5, 1, "Gold"))
-- WHAT: Many made-up sets of every cost and armour type.
local total, range, seen, dearer = true, true, {}, true
for cost = 1, 6 do
	if cost > 1 and R.TOTALS[cost] <= R.TOTALS[cost - 1] then dearer = false end
	for armor = 0, 4 do
		for n = 1, 60 do
			local b = R.Base("stem:Set " .. n .. ":" .. armor .. ":" .. cost, cost, armor)
			if Sum(b) ~= R.TOTALS[cost] then total = false end
			for i = 1, 4 do if b[i] < 1 or b[i] > R.MAX or b[i] % 1 ~= 0 then range = false end end
			seen[table.concat(b, "-")] = true
		end
	end
end
local kinds = 0; for _ in pairs(seen) do kinds = kinds + 1 end
check("the four numbers always add up to the cost's total", total)
check("a dearer card is always worth more", dearer)
check("every number is a whole one from 1 to 10", range)
check("sets differ", kinds > 100, kinds)

-- WHAT: The shape: over many cloth sets the top or left side is the strong one; leather has two strong sides.
local side = { 0, 0, 0, 0 }
for n = 1, 200 do local b = R.Base("stem:Cloth " .. n, 3, 1); for i = 1, 4 do side[i] = side[i] + b[i] end end
check("cloth is strong at the top or the left", math.min(side[1], side[4]) > math.max(side[2], side[3]) + 100, table.concat(side, " "))

-- WHAT: Editions raise exactly 0, 1, 2 and 4 sides by 1, the strongest first, and never the cost.
local right = true
for armor = 1, 4 do
	for n = 1, 40 do
		local key = "stem:Edition " .. n .. ":" .. armor
		local plain = R.Of(key, 35, armor)
		for edition, want in pairs({ Bronze = 0, Silver = 1, Gold = 2, Masterwork = 4 }) do
			local c, count, weakest, rest = R.Of(key, 35, armor, edition), 0, 99, 0
			for i = 1, 4 do
				if c.sides[i] - plain.sides[i] ~= (c.up[i] and 1 or 0) then right = false end
				if c.up[i] then count = count + 1; weakest = math.min(weakest, plain.sides[i]) else rest = math.max(rest, plain.sides[i]) end
			end
			if count ~= want or c.cost ~= plain.cost or weakest < rest then right = false end
		end
	end
end
check("editions raise 0, 1, 2 and 4 sides, strongest first, same cost", right)
local s, up = R.Raise({ 10, 4, 4, 5 }, "Gold")
check("the edition may pass 10", s[1] == 11 and s[4] == 6 and up[1] and up[4] and not up[2], table.concat(s, "-"))
s, up = R.Raise({ 4, 4, 4, 4 }, "Silver")
check("equal sides: the top first", s[1] == 5 and up[1] and not up[2])
check("not graded: nothing raised", Sum(R.Raise({ 4, 4, 4, 3 }, nil)) == 15)

-- WHAT: The armour rules.
check("each armour type has its rule", R.Of("a", 1, 1).trait[1] == "Chain" and R.Of("a", 1, 2).trait[1] == "Cunning"
	and R.Of("a", 1, 3).trait[1] == "Linked" and R.Of("a", 1, 4).trait[1] == "Sturdy")
-- WHAT: Character cards (#63).
local ch = R.Character("bob", { cost = 2, sides = { 4, 5, 6, 7 }, ability = "candlelight" })
check("a character card has the entry's numbers, no armour type, nothing raised, and its ability as its rule", ch.key == "npc:bob" and ch.char == "bob" and ch.cost == 2 and table.concat(ch.sides) == "4567"
	and ch.armor == nil and next(ch.up) == nil and ch.ability == "candlelight" and ch.trait[1] == "Candlelight" and ch.trait[2] == "Your cards next to this one get +1 to every side.")
check("a set's card carries its set's key", R.Of("a", 1, 1).key == "a")
check("no armour type: numbers but no rule", R.Of("a", 1, nil).trait == nil and Sum(R.Of("a", 1, nil).sides) == 15)
Test.Done()
