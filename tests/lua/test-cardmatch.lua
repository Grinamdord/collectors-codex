-- Tests for CardMatch.lua and CardOpponent.lua (#57): placing, flips, armour rules, marked tiles, the score, the log,
-- legal hands and moves, and many whole matches played by the computer.
-- Usage: node tests/lua/run.js test-cardmatch.lua addon/CollectorsCodex/CardMatch.lua
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check
local ns = Test.Namespace()
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "People.lua", "CardRules.lua" }) do
	ns.RegisterPage = ns.RegisterPage or function() end
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
assert(loadfile(ADDON_DIR .. "CardOpponent.lua"))("CollectorsCodex", ns)
local M, O = ns.CardMatch, ns.CardOpponent
local CLOTH, LEATHER, MAIL, PLATE = 1, 2, 3, 4

-- WHAT: A card with four given numbers (one number: all sides). Without an armour type it has no rule.
local function Card(a, armor, b, c, d) return { sides = { a, b or a, c or a, d or a }, up = {}, cost = 1, armor = armor, set = { key = "k" .. a } } end
-- WHAT: A match with `cards` = { { tile, side, card } } already on the board and `mine` in the player's hand.
local function On(mine, cards, tiles)
	local m = M.New({ mine, Card(1), Card(1), Card(1), Card(1) }, { Card(1), Card(1), Card(1), Card(1), Card(1) }, tiles or {}, 1)
	for _, c in ipairs(cards) do m.board[c[1]] = { card = c[3], owner = c[2] } end
	return m
end
local function Owners(m, ...) local out = {}; for i, t in ipairs({ ... }) do out[i] = m.board[t].owner end; return table.concat(out) end

-- WHAT: Neighbours: the touching sides face each other.
local ok = true
for i = 1, 9 do
	for _, n in ipairs(M.NEAR[i]) do
		local back = false
		for _, k in ipairs(M.NEAR[n[1]]) do if k[1] == i and k[2] == n[3] and k[3] == n[2] then back = true end end
		if not back then ok = false end
	end
end
check("neighbours touch both ways", ok and #M.NEAR[1] == 2 and #M.NEAR[2] == 3 and #M.NEAR[5] == 4)

-- WHAT: Placing and flipping.
local m = On(Card(5), { { 2, 2, Card(4) }, { 4, 2, Card(5) }, { 6, 2, Card(6) }, { 8, 1, Card(1) } })
local e = M.Place(m, 1, 1, 5)
check("flips lower neighbours only, not equal or higher ones", Owners(m, 2, 4, 6, 8, 5) == "12211" and #e.flips == 1 and e.flips[1] == 2, Owners(m, 2, 4, 6, 8, 5))
check("the turn passes, the card leaves the hand", m.turn == 2 and #m.hands[1] == 4 and m.placed == 1)
check("not allowed: wrong side, taken tile, no such card, no such tile", M.Place(m, 1, 1, 1) == nil and M.Place(m, 2, 1, 5) == nil
	and M.Place(m, 2, 6, 1) == nil and M.Place(m, 2, 1, 10) == nil and #m.log == 1 and #m.hands[2] == 5)
m = On(Card(1, nil, 9, 1, 1), { { 2, 2, Card(9, nil, 9, 9, 1) }, { 4, 2, Card(8, nil, 8, 8, 8) } })
M.Place(m, 1, 1, 1)
check("compares the two touching sides", Owners(m, 2, 4) == "12")

-- WHAT: The armour rules.
m = On(Card(5, LEATHER), { { 2, 2, Card(5) }, { 4, 2, Card(6) } })
M.Place(m, 1, 1, 1)
check("Cunning: leather wins equal numbers when placed", Owners(m, 2, 4) == "12")
m = On(Card(3), { { 2, 1, Card(5, LEATHER) } })
m.turn = 2; m.hands[2][1] = Card(5); M.Place(m, 2, 1, 1)
check("Cunning works only when placed, not in defence", Owners(m, 2) == "1")
m = On(Card(5, CLOTH), { { 2, 2, Card(4, nil, 7, 4, 4) }, { 3, 2, Card(6) }, { 5, 2, Card(4) } })
e = M.Place(m, 1, 1, 1)
check("Chain: a card flipped by cloth flips on", Owners(m, 2, 3, 5) == "112" and #e.flips == 1 and #e.chain == 1 and e.chain[1] == 3, Owners(m, 2, 3, 5))
m = On(Card(5), { { 2, 2, Card(4, nil, 7, 4, 4) }, { 3, 2, Card(6) } })
M.Place(m, 1, 1, 1)
check("no chain without cloth", Owners(m, 2, 3) == "12")
m = On(Card(4, MAIL), { { 2, 2, Card(4) }, { 4, 1, Card(1) } })
M.Place(m, 1, 1, 1)
check("Linked: mail is stronger beside a card of its side", Owners(m, 2) == "1" and M.Value(m, 1, 1) == 5)
m = On(Card(4, MAIL), { { 2, 2, Card(4) }, { 4, 2, Card(9) } })
M.Place(m, 1, 1, 1)
check("Linked: not beside an enemy", Owners(m, 2) == "2" and M.Value(m, 1, 1) == 4)
m = On(Card(5), { { 2, 2, Card(1, PLATE) } })
e = M.Place(m, 1, 1, 1)
check("Sturdy: plate holds the first time", Owners(m, 2) == "2" and #e.held == 1 and #e.flips == 0)
m.turn = 1; m.hands[1][1] = Card(5); M.Place(m, 1, 1, 3)
check("and flips the second time", Owners(m, 2) == "1")

-- WHAT: Order. A cloth card flips tiles 2 and 4; both strike the plate card on 5 in one step: it holds once.
m = On(Card(5, CLOTH), { { 2, 2, Card(4) }, { 4, 2, Card(4) }, { 5, 2, Card(1, PLATE) } })
e = M.Place(m, 1, 1, 1)
check("two hits in one step: plate holds", Owners(m, 2, 4, 5) == "112" and #e.held == 1, Owners(m, 2, 4, 5))
-- WHAT: Two linked enemies: each keeps the other's +1 while both are compared.
m = On(Card(5), { { 2, 2, Card(4, MAIL) }, { 4, 2, Card(4, MAIL) }, { 1, 2, Card(4, MAIL) } })
M.Place(m, 1, 1, 5)
check("numbers from before any flip count", Owners(m, 2, 4) == "22" and M.Value(m, 2, 1) == 5, Owners(m, 2, 4))

-- WHAT: Marked tiles.
m = On(Card(4, LEATHER), { { 2, 2, Card(4, nil, 4, 4, 4) } }, { [1] = LEATHER, [2] = CLOTH, [3] = LEATHER })
local a, b = M.Effects(m, Card(4, LEATHER), 1, 1)
check("own tile +1, other tile -1, unmarked 0", a == 1 and b == 0 and M.Effects(m, Card(4, CLOTH), 1, 1) == -1 and M.Effects(m, Card(4, CLOTH), 5, 1) == 0)
check("a card on another marked tile is lowered", M.Value(m, 2, 1) == 3)
local why = M.Reasons(m, Card(4, MAIL), 1, 2)
check("the reasons: lowered by the tile, raised by Linked", #why == 2 and why[1]:match("^%-1.*Leather tile") and why[2]:match("^%+1.*Linked"), table.concat(why, " "))
check("no reasons where nothing changes", #M.Reasons(m, Card(4, CLOTH), 9, 1) == 0)
local fine = true
for armor = 1, 4 do
	for _ = 1, 50 do
		local own, other, n = 0, 0, 0
		for _, t in pairs(M.Tiles(armor, math.random)) do n = n + 1; if t == armor then own = own + 1 elseif t >= 1 and t <= 4 then other = other + 1 end end
		if n ~= 3 or own ~= 2 or other ~= 1 then fine = false end
	end
end
check("three marked tiles: two of the type, one other", fine)

-- WHAT: A preview tells what would happen and changes nothing.
m = On(Card(5), { { 2, 2, Card(4) }, { 4, 2, Card(1, PLATE) } })
local after
e, after = M.Preview(m, 1, 1, 1)
check("preview: the result, but the match stays as it was", #e.flips == 1 and #e.held == 1 and after.board[2].owner == 1 and m.board[2].owner == 2
	and not m.board[4].held and not m.board[1] and #m.hands[1] == 5 and m.turn == 1 and #m.log == 0)

-- WHAT: The log and the end.
check("log lines", M.LogText({ flips = { 1 }, chain = { 2 }, held = { 3 } }, "You", "X") == "You placed X: 2 flipped (1 by chain), 1 held"
	and M.LogText({ flips = {}, chain = {}, held = {} }, "He", "X") == "He placed X")
local function Full(owned, first)
	m = M.New({ Card(1), Card(1), Card(1), Card(1), Card(1) }, { Card(1), Card(1), Card(1), Card(1), Card(1) }, {}, first)
	for i = 1, 8 do m.board[i] = { card = Card(1), owner = i <= owned and 1 or 2 } end
	m.placed = 8
	-- WHAT: Whoever starts places five cards, so the other side has one left.
	for _ = 1, 4 do table.remove(m.hands[first]); table.remove(m.hands[3 - first]) end
	M.Place(m, first, 1, 9)
	return m.over, M.Score(m, 1), M.Score(m, 2)
end
local over, s1, s2 = Full(4, 1)
check("4 + the ninth against 4 + the one in hand: a draw", over == 0 and s1 == 5 and s2 == 5, s1 .. "-" .. s2)
check("one more wins, one fewer loses", Full(5, 1) == 1 and Full(3, 1) == 2 and Full(5, 2) == 1)
check("nothing can be placed after the end", M.Place(m, m.turn, 1, 9) == nil)

-- WHAT: Hands.
local pool = {}
for i = 1, 20 do pool[i] = ns.CardRules.Of("stem:Pool " .. i, i * 3, i % 4 + 1, "Bronze"); pool[i].set = { key = "p" .. i } end
local function Legal(hand, budget)
	local cost, seen = 0, {}
	for _, c in ipairs(hand or {}) do cost = cost + c.cost; if seen[c] then return false end; seen[c] = true end
	return hand ~= nil and #hand == 5 and cost <= budget
end
local legal = true
for budget = 8, 30 do for _ = 1, 20 do if not Legal(O.Hand(pool, budget, 3, math.random), budget) then legal = false end end end
check("a hand is always five different cards within the budget", legal)
check("the only possible hand is found", Legal(O.Hand(pool, 7, 1, math.random), 7), "budget 7")
check("no hand: too few cards, or all too dear", O.Hand({ pool[1], pool[2] }, 15, 3, math.random) == nil and O.Hand(pool, 4, 3, math.random) == nil)

-- WHAT: The opponent's cards: painted people of his type, in Bronze, finished or not.
local function Set(key, name, armor, n, have) local s = { key = key, name = name, armor = armor, total = n, collected = have, minLevel = 5, maxLevel = 5, pieces = {} }; for i = 1, n do s.pieces[i] = { id = i, rl = 5 } end; return s end
local sets = { Set("stem:Flax:1:5", "Flax", 1, 5, 0), Set("stem:Nobody:1:5", "Nobody", 1, 5, 5), Set("stem:Rough Leather:2:10", "Rough Leather", 2, 5, 5) }
local theirs = O.Cards(sets, O.PESTLE)
check("his cards: his armour type, with a person, not collected by the player", #theirs == 1 and theirs[1].set == sets[1] and theirs[1].edition == "Bronze" and not ns.People.GivesCard(sets[1]))

-- WHAT: Whole matches, computer against computer.
local clean, wins = true, { [0] = 0, 0, 0 }
for g = 1, 60 do
	local g1, g2 = O.Hand(pool, 15, 3, math.random), O.Hand(pool, 15, 3, math.random)
	m = M.New(g1, g2, M.Tiles(g % 4 + 1, math.random), g % 2 + 1)
	for turn = 1, 9 do
		if m.over then clean = false end
		if M.Score(m, 1) + M.Score(m, 2) ~= 10 then clean = false end
		if not M.Place(m, m.turn, O.Move(m, m.turn, math.random)) then clean = false end
	end
	if not m.over or #m.log ~= 9 or #m.hands[1] + #m.hands[2] ~= 1 then clean = false else wins[m.over] = wins[m.over] + 1 end
end
check("60 matches: nine legal moves each, always ten cards in all, then a result", clean)
check("both sides can win", wins[1] > 0 and wins[2] > 0, wins[1] .. "-" .. wins[2])
check("no move when it isn't his turn or the match is over", O.Move(m, m.turn, math.random) == nil and O.Move(On(Card(1), {}), 2, math.random) == nil)
m = On(Card(5), { { 2, 1, Card(1) }, { 4, 1, Card(1) }, { 6, 1, Card(9) } })
m.turn = 2; m.hands[2] = { Card(5) }
local _, tile = O.Move(m, 2, function() return 0 end)
check("without luck he takes the move that flips the most", tile == 1 or tile == 5, tile)
Test.Done()
