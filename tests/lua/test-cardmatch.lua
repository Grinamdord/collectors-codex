-- Tests for CardMatch.lua and CardOpponent.lua (#57 to #59, #61, #63): placing, flips, armour rules, marked tiles, zone rules, the score,
-- sudden death, the log,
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
assert(loadfile(ADDON_DIR .. "CardNpcs.lua"))("CollectorsCodex", ns)
local M, O = ns.CardMatch, ns.CardOpponent
local CLOTH, LEATHER, MAIL, PLATE = 1, 2, 3, 4

-- WHAT: A card with four given numbers (one number: all sides). Without an armour type it has no rule.
local function Card(a, armor, b, c, d) return { sides = { a, b or a, c or a, d or a }, up = {}, cost = 1, armor = armor, key = "k" .. a } end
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
check("the reasons: lowered by the tile, raised by Linked", #why == 2 and why[1] == "-1 for the Leather tile" and why[2] == "+1 for Linked", table.concat(why, " "))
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

-- WHAT: The zone rules, each beside the same board without it.
local Z = {}
for _, z in ipairs(M.ZONES) do Z[z.name] = z end
-- WHAT: The board of On() in a zone.
local function In(zone, ...) local x = On(...); x.zone = Z[zone]; return x end
local known = true
for _, z in ipairs(M.ZONES) do if not ns.Zones.Range(z.name) or z.text == "" or not ns.SetCatalogue.ARMOR[z.armor] then known = false end end
check("nineteen zones, all known to the zone list, each with a text and an armour type", #M.ZONES == 19 and known)
-- WHAT: The zones' order. WHY: A saved match names its zone by number, so a new one may only be added at the end.
local order = {}; for i, z in ipairs(M.ZONES) do order[i] = z.name end
check("the zones keep their numbers", table.concat(order, ",") == "Elwynn Forest,Westfall,The Barrens,Winterspring,Stranglethorn Vale,Burning Steppes,Durotar,Dun Morogh,Tirisfal Glades,Duskwood,Hillsbrad Foothills,Dustwallow Marsh,Desolace,Feralas,Tanaris,The Hinterlands,Teldrassil,Western Plaguelands,Eastern Plaguelands", table.concat(order, ","))
local function Plain(zone) local x = In(zone, Card(4), { { 2, 2, Card(4) }, { 3, 2, Card(3) } }); M.Place(x, 1, 1, 1); return Owners(x, 2, 3) end
check("Elwynn Forest and Durotar: nothing changes", Plain("Elwynn Forest") == "22" and Z["Elwynn Forest"].rule == nil and Plain("Durotar") == "22")
check("Dun Morogh raises corners, in Tirisfal Glades equal numbers win", Plain("Dun Morogh") == "12" and M.TileBonus({ zone = Z["Dun Morogh"] }, 1) == 1 and M.TileBonus({ zone = Z["Dun Morogh"] }, 5) == 0
	and Plain("Tirisfal Glades") == "12" and M.TileBonus({ zone = Z["Tirisfal Glades"] }, 1) == 0)
local dear = Card(4); dear.cost = 3
m = In("Westfall", Card(4), { { 2, 2, dear }, { 4, 2, Card(4) } })
M.Place(m, 1, 1, 1)
check("Westfall: cards of cost 1 or 2 get +1, dearer ones don't", Owners(m, 2, 4) == "12" and M.Value(m, 1, 1) == 5 and M.Value(m, 2, 1) == 4, Owners(m, 2, 4))
local two = Card(4); two.cost = 2
check("Westfall: cost 2 counts as low, and the reason says so", select(3, M.Effects(m, two, 5, 1)) == 1 and M.Reasons(m, two, 5, 1)[1] == "+1 for its low cost")
m = In("The Barrens", Card(4), { { 2, 2, Card(4) } })
M.Place(m, 1, 1, 1)
local at = {}; for i = 1, 9 do at[i] = M.TileBonus(m, i) end
check("The Barrens: +1 on the four corners only", Owners(m, 2) == "1" and table.concat(at) == "101000101" and M.Reasons(m, Card(4), 9, 1)[1] == "+1 for the corner", table.concat(at))
m = In("Burning Steppes", Card(4), { { 2, 2, Card(5) }, { 4, 2, Card(6) } })
M.Place(m, 1, 1, 5)
for i = 1, 9 do at[i] = M.TileBonus(m, i) end
check("Burning Steppes: +2 in the centre only", Owners(m, 2, 4) == "12" and table.concat(at) == "000020000" and M.Reasons(m, Card(4), 5, 1)[1] == "+2 for the centre", table.concat(at))
m = In("Winterspring", Card(5), { { 2, 2, Card(5) }, { 4, 2, Card(6) } })
M.Place(m, 1, 1, 1)
check("Winterspring: a placed card wins equal numbers", Owners(m, 2, 4) == "12")
m = In("Winterspring", Card(5, CLOTH), { { 2, 2, Card(4, nil, 7, 4, 4) }, { 3, 2, Card(7) } })
M.Place(m, 1, 1, 1)
check("Winterspring: but not in a chain", Owners(m, 2, 3) == "12")
m = In("Stranglethorn Vale", Card(5), { { 2, 2, Card(4, nil, 7, 4, 4) }, { 3, 2, Card(6, nil, 9, 9, 6) }, { 6, 2, Card(1) } })
e = M.Place(m, 1, 1, 1)
check("Stranglethorn Vale: any flip chains, once", Owners(m, 2, 3, 6) == "112" and #e.chain == 1, Owners(m, 2, 3, 6))
m = In("The Barrens", Card(4, MAIL), { { 2, 1, Card(1) } }, { [1] = MAIL })
M.Place(m, 1, 1, 1)
check("tile, Linked and zone add up", M.Value(m, 1, 1) == 7 and #M.Reasons(m, m.board[1].card, 1, 1) == 3)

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
check("4 + the ninth against 4 + the one in hand: 5-5, sudden death waits", over == nil and m.tie and s1 == 5 and s2 == 5, s1 .. "-" .. s2)
check("nobody can move until it starts", M.Place(m, m.turn, 1, 9) == nil and O.Move(m, m.turn, math.random) == nil)
-- WHAT: What each side owns before the replay must be what it holds after it.
local own, left = m.board[1].card, m.hands[2][1]
m.board[1].held, m.tiles = true, { [5] = CLOTH }
check("sudden death: an empty board, five cards each, the other side starts", M.Replay(m) and next(m.board) == nil and #m.hands[1] == 5 and #m.hands[2] == 5
	and m.turn == 2 and m.placed == 0 and not m.tie and m.replays == 1 and m.tiles[5] == CLOTH)
local function Holds(hand, card) for _, c in ipairs(hand) do if c == card then return true end end return false end
check("each side plays the cards it owned, on the board and in hand", Holds(m.hands[1], own) and Holds(m.hands[2], left))
check("the log tells it, and it can't be started twice", M.LogText(m.log[#m.log], "You", "X") == "5-5: sudden death 1 of 2" and M.Replay(m) == nil)
-- WHAT: The end after both replays, by what the hands cost.
local function Last(mine, theirs)
	m = M.New({ Card(1), Card(1), Card(1), Card(1), Card(1) }, { Card(1), Card(1), Card(1), Card(1), Card(1) }, {}, 1)
	for _ = 1, 2 do m.tie = true; for i = 1, 9 do m.board[i] = { card = Card(1), owner = i <= 5 and 1 or 2 } end; m.hands = { {}, { Card(1) } }; M.Replay(m) end
	m.cost, m.turn = { mine, theirs }, 1
	for i = 1, 8 do m.board[i] = { card = Card(1), owner = i <= 4 and 1 or 2 } end
	m.placed, m.hands = 8, { { Card(1) }, { Card(1) } }
	M.Place(m, 1, 1, 9)
	return m.over, m.cheap
end
local o1, c1 = Last(9, 15); local o2, c2 = Last(15, 5); local o3, c3 = Last(7, 7)
check("still 5-5 after two: the cheaper hand wins, equal ones draw", o1 == 1 and c1 and o2 == 2 and c2 and o3 == 0 and not c3 and not m.tie, tostring(o1) .. tostring(o2) .. tostring(o3))
check("a new match knows what both hands cost", (function() local x = M.New({ dear, two, two, two, two }, { two, Card(1), Card(1), Card(1), Card(1) }, {}, 1); return x.cost[1] == 11 and x.cost[2] == 6 end)())
check("one more wins, one fewer loses", Full(5, 1) == 1 and Full(3, 1) == 2 and Full(5, 2) == 1)
check("nothing can be placed after the end", M.Place(m, m.turn, 1, 9) == nil)

-- WHAT: Hands.
local pool = {}
for i = 1, 20 do pool[i] = ns.CardRules.Of("stem:Pool " .. i, i * 3, i % 4 + 1, "Bronze") end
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

-- WHAT: Character cards in hands (#63).
local function Char(id, sides, cost) return ns.CardRules.Character(id, { cost = cost or 1, sides = sides or { 4, 4, 4, 4 }, ability = "candlelight" }) end
local bob, eve = Char("bob"), Char("eve")
local function Chars(hand) local n = 0; for _, c in ipairs(hand) do if c.char then n = n + 1 end end return n end
check("a hand may hold one character card, not two", M.CheckHand({ bob, pool[1], pool[2], pool[3], pool[4] }, 15) == true
	and select(2, M.CheckHand({ bob, eve, pool[1], pool[2], pool[3] }, 15)) == "A hand has room for one character card.")
check("missing cards: character cards count as one", M.Missing({}) == 5 and M.Missing({ bob, eve }) == 4 and M.Missing({ pool[1], pool[2], pool[3], pool[4], eve, bob }) == 0)
local some, withOne = { bob, eve }, 0
for i = 1, 6 do some[#some + 1] = pool[i] end
legal = true
for budget = 5, 15 do for _ = 1, 30 do
	local hand = O.Hand(some, budget, 2, math.random)
	if hand then withOne = withOne + Chars(hand); if not M.CheckHand(hand, budget) then legal = false end end
end end
check("a worked-out hand never has two, but does use one", legal and withOne > 0, withOne)
check("four sets and two character cards: one hand, with one of them", Chars(O.Hand({ bob, eve, pool[1], pool[2], pool[3], pool[4] }, 15, 1, math.random)) == 1)
check("three sets and two character cards: no hand", O.Hand({ bob, eve, pool[1], pool[2], pool[3] }, 15, 20, math.random) == nil)
legal = true
for budget = 6, 12 do for _ = 1, 30 do
	local hand = O.Hand(some, budget, 1, math.random, nil, bob)
	if not hand or hand[1] ~= bob or Chars(hand) ~= 1 or not M.CheckHand(hand, budget) then legal = false end
end end
check("an opponent's own card is always in the hand and paid for", legal)
check("also when it takes all but the least", (function() local h = O.Hand(some, 8, 1, math.random, nil, Char("dear", nil, 3)); return h and M.HandCost(h) == 8 end)())

-- WHAT: The ability Candlelight, and marked tiles.
m = On(Card(5), { { 2, 1, bob }, { 4, 2, Card(5) }, { 3, 1, Card(2) }, { 1, 1, Card(3) } })
check("Candlelight: your cards next to it get +1 on every side", M.Value(m, 1, 1) == 4 and M.Value(m, 3, 4) == 3 and M.Reasons(m, m.board[1].card, 1, 1)[1] == "+1 for Candlelight")
check("not enemies, not cards further off, not itself", M.Value(m, 4, 1) == 5 and M.Plus(m, Card(1), 9, 1) == 0 and M.Plus(m, Card(1), 5, 2) == 0 and M.Value(m, 2, 1) == 4)
m.board[2].owner = 2
check("flipped, it helps its new owner", M.Value(m, 1, 1) == 3 and M.Plus(m, Card(1), 5, 2) == 1)
m = On(Card(5), { { 2, 1, bob }, { 4, 1, eve }, { 5, 2, Card(6) } })
M.Place(m, 1, 1, 1)
check("two of them add up", M.Value(m, 1, 2) == 7 and M.Reasons(m, m.board[1].card, 1, 1)[1] == "+2 for Candlelight")
m = On(Card(5), { { 1, 1, bob }, { 3, 2, Card(5) }, { 6, 2, Card(6) } })
M.Place(m, 1, 1, 2)
check("the +1 wins a comparison that would be equal", Owners(m, 3) == "1")
-- WHAT: The ability Rampage (#64): equal numbers win when placed, and the flipped cards strike once more.
local wild = ns.CardRules.Character("wild", { cost = 1, sides = { 5, 5, 5, 5 }, ability = "rampage" })
m = On(wild, { { 2, 2, Card(5) }, { 3, 2, Card(4) } })
local e = M.Place(m, 1, 1, 1)
check("Rampage: an equal number wins, and the flip chains", Owners(m, 2, 3) == "11" and #e.flips == 1 and #e.chain == 1, Owners(m, 2, 3))
m = On(wild, { { 2, 2, Card(5) }, { 3, 2, Card(5) } })
M.Place(m, 1, 1, 1)
check("in the chain an equal number doesn't win", Owners(m, 2, 3) == "12", Owners(m, 2, 3))
m = On(wild, { { 2, 2, Card(6) } })
M.Place(m, 1, 1, 1)
check("a higher number still holds", Owners(m, 2) == "2")
m = On(Card(5), { { 2, 1, wild }, { 4, 2, Card(5) } })
M.Place(m, 1, 1, 1)
check("lying on the board it does nothing for others", Owners(m, 4) == "2")
m = On(bob, {}, { [1] = CLOTH, [2] = PLATE })
check("marked tiles don't change a character card", M.Effects(m, bob, 1, 1) == 0 and M.Effects(m, bob, 2, 1) == 0 and #M.Reasons(m, bob, 1, 1) == 0 and M.Effects(m, Card(4), 2, 1) == -1)
m.zone = M.ZONES[2]
check("a zone's rule does", M.Plus(m, bob, 1, 1) == 1)
m = On(Card(5), { { 2, 2, bob } })
M.Place(m, 1, 1, 1)
check("it flips like any card", Owners(m, 2) == "1")

-- WHAT: The abilities of #65.
local function With(ability) return ns.CardRules.Character(ability, { cost = 1, sides = { 4, 4, 4, 4 }, ability = ability }) end
local r = With("rivals")
m = On(Card(1), { { 5, 1, r }, { 2, 2, Card(1) }, { 4, 2, Card(1) }, { 6, 1, Card(1) }, { 9, 2, Card(1) } })
check("Bitter Rivals: +1 for each enemy next to it, not for friends or cards further off", M.Value(m, 5, 1) == 6 and M.Reasons(m, r, 5, 1)[1] == "+2 for Bitter Rivals", M.Value(m, 5, 1))
m.board[5].owner = 2
check("flipped, it counts its new owner's enemies", M.Value(m, 5, 1) == 5, M.Value(m, 5, 1))
local c = With("change")
m = On(c, { { 2, 2, Card(6) }, { 4, 2, Card(7) } })
e = M.Preview(m, 1, 1, 5)
check("Spare Change: +1 for each empty tile next to it", #e.flips == 0 and M.Plus(m, c, 5, 1) == 2 and M.Plus(m, c, 1, 1) == 0 and M.Plus(m, c, 8, 1) == 3 and M.Reasons(m, c, 5, 1)[1] == "+2 for Spare Change")
m = On(c, { { 2, 2, Card(5) } })
M.Place(m, 1, 1, 5)
local before = M.Value(m, 5, 1)
m.board[4] = { card = Card(1), owner = 1 }
check("it wins with it, and loses it as the tiles fill, whoever fills them", Owners(m, 2) == "1" and before == 7 and M.Value(m, 5, 1) == 6)
local s = With("seasoning")
m = On(s, {}, { [1] = CLOTH, [2] = PLATE })
check("Seasoning: +2 on a marked tile of any type, nothing elsewhere", M.Plus(m, s, 1, 1) == 2 and M.Plus(m, s, 2, 1) == 2 and M.Plus(m, s, 5, 1) == 0 and M.Reasons(m, s, 1, 1)[1] == "+2 for Seasoning")
local late = With("closing")
m = On(late, { { 2, 2, Card(5) }, { 3, 2, Card(1) }, { 6, 2, Card(1) }, { 7, 2, Card(1) } })
M.Place(m, 1, 1, 1)
check("Closing Time: nothing with five cards on the board", Owners(m, 2) == "2" and M.Plus(m, late, 1, 1) == 0)
m = On(late, { { 2, 2, Card(5) }, { 3, 2, Card(1) }, { 6, 2, Card(1) }, { 7, 2, Card(1) }, { 9, 2, Card(1) } })
M.Place(m, 1, 1, 1)
check("+2 with six, the card itself being the sixth", Owners(m, 2) == "1" and M.Reasons(m, late, 1, 1)[1] == "+2 for Closing Time", Owners(m, 2))
local x = With("hex")
m = On(Card(5), { { 2, 2, x }, { 3, 1, Card(3) }, { 4, 2, Card(5) }, { 9, 1, Card(3) } })
check("Hex: enemies next to it get -1, not friends, itself or cards further off", M.Value(m, 3, 4) == 2 and M.Value(m, 9, 1) == 3 and M.Value(m, 2, 1) == 4 and M.Plus(m, Card(1), 1, 2) == 0 and M.Reasons(m, Card(3), 3, 1)[1] == "-1 for Hex")
M.Place(m, 1, 1, 1)
check("so an equal number doesn't win beside it, and 5 against 4 is a tie too", Owners(m, 2, 4) == "22", Owners(m, 2, 4))
m.board[2].owner = 1
check("flipped, it hexes the other side", M.Plus(m, Card(1), 1, 2) == -1 and M.Plus(m, Card(1), 1, 1) == 0)
local up = With("getsup")
m = On(Card(5), { { 2, 2, up } })
e = M.Place(m, 1, 1, 1)
m.hands[2][1] = Card(1); M.Place(m, 2, 1, 9)
m.hands[1][1] = Card(5); local again = M.Place(m, 1, 1, 3)
check("Gets Back Up: holds the first flip, not the second", #e.held == 1 and #e.flips == 0 and #again.flips == 1 and Owners(m, 2) == "1")

-- WHAT: The boards and abilities of #67.
m = On(Card(5), {}); m.zone = Z["Duskwood"]
local edges = {}; for i = 1, 9 do edges[i] = M.TileBonus(m, i) end
check("Duskwood: +1 on the four tiles between the corners only", table.concat(edges) == "010101010" and M.Reasons(m, Card(4), 2, 1)[1] == "+1 for the edge", table.concat(edges))
m.zone = Z["Hillsbrad Foothills"]
check("Hillsbrad: cards of cost 1 or 2 get +1", M.Plus(m, With("curse"), 5, 1) == 1 and M.Plus(m, ns.CardRules.Character("dear", { cost = 3, sides = { 4, 4, 4, 4 }, ability = "curse" }), 5, 1) == 0)
local function Dear(ability, n) return ns.CardRules.Character("dear", { cost = 3, sides = { n, n, n, n }, ability = ability }) end
-- WHAT: Sees Through It: the enemy beside a Candlelight card is 5 on the board and 4 in print.
m = On(With("seesthrough"), { { 2, 2, Card(3) }, { 3, 2, bob } })
e = M.Place(m, 1, 1, 1)
check("Sees Through It: a raised number counts as printed", #e.flips == 1 and Owners(m, 2, 3) == "12", Owners(m, 2, 3))
m = On(Card(4), { { 2, 2, Card(3) }, { 3, 2, bob } })
M.Place(m, 1, 1, 1)
check("another card meets the raised number", Owners(m, 2) == "2")
m = On(Card(5), { { 2, 1, With("seesthrough") }, { 4, 2, Card(4) }, { 7, 2, bob } })
M.Place(m, 1, 1, 1)
check("lying on the board it helps no other card", Owners(m, 4) == "2")
local v = With("vengeance")
m = On(v, { { 2, 2, Card(5) }, { 9, 2, Card(1) } })
M.Place(m, 1, 1, 1)
check("Vengeance: +2 while the enemy has more cards, gone once they don't", Owners(m, 2) == "1" and M.Plus(m, v, 1, 1) == 0, M.Plus(m, v, 1, 1))
m = On(v, { { 2, 2, Card(5) } })
M.Place(m, 1, 1, 1)
check("nothing when both have as many", Owners(m, 2) == "2" and M.Plus(m, v, 1, 1) == 0)
m.board[9] = { card = Card(1), owner = 2 }
check("it comes back, and the reason says so", M.Plus(m, v, 1, 1) == 2 and M.Reasons(m, v, 1, 1)[1] == "+2 for Vengeance")
local bro, alone = With("brotherhood"), With("bristles")
m = On(Card(1), { { 2, 1, Card(1) }, { 4, 1, Card(1) }, { 6, 2, Card(1) }, { 9, 1, Card(1) } })
check("Brotherhood: +1 for each of your cards next to it, not enemies or those further off", M.Plus(m, bro, 5, 1) == 2 and M.Plus(m, bro, 5, 2) == 1 and M.Reasons(m, bro, 5, 1)[1] == "+2 for Brotherhood")
check("Bristles: +2 only with no friend next to it", M.Plus(m, alone, 5, 1) == 0 and M.Plus(m, alone, 7, 2) == 2 and M.Plus(m, alone, 3, 1) == 0)
local king = With("mountain")
m = On(king, { { 2, 2, Card(6) } })
check("Under the Mountain: +3 in the centre only", M.Plus(m, king, 5, 1) == 3 and M.Plus(m, king, 1, 1) == 0 and #M.Place(m, 1, 1, 5).flips == 1)
m.zone = Z["Burning Steppes"]
check("it adds to a zone's centre", M.Plus(m, king, 5, 1) == 5)
local old = With("endurance")
m = On(Card(5), { { 2, 2, old } })
e = M.Place(m, 1, 1, 1)
check("Endurance: holds the first flip, then +1", #e.held == 1 and Owners(m, 2) == "2" and M.Value(m, 2, 1) == 5 and M.Reasons(m, old, 2, 2)[1] == "+1 for Endurance")
m.hands[2][1] = Card(1); M.Place(m, 2, 1, 9)
m.hands[1][1] = Card(5); M.Place(m, 1, 1, 3)
check("so 5 no longer flips it", Owners(m, 2) == "2")
m.hands[2][1] = Card(1); M.Place(m, 2, 1, 7)
m.hands[1][1] = Card(6); M.Place(m, 1, 1, 5)
check("but 6 does, as it holds only once", Owners(m, 2) == "1" and M.Plus(m, old, 2, 1) == 1)
check("in hand, or not hit yet, it has no +1", M.Plus(On(old, {}), old, 1, 1) == 0)
local parts, dead = With("parts"), With("restless")
m = On(Card(1), { { 1, 1, Card(1, CLOTH) }, { 2, 2, Card(1, CLOTH) }, { 3, 2, Card(1, PLATE) }, { 4, 1, bob } })
check("Spare Parts: each armour type once, whoever owns it, no character cards", M.Plus(m, parts, 9, 1) == 2 and M.Reasons(m, parts, 9, 1)[1] == "+2 for Spare Parts", M.Plus(m, parts, 9, 1))
m.board[9] = { card = dead, owner = 1 }
check("Restless Dead: +1 for every two cards, rounded down", M.Plus(m, dead, 9, 1) == 2)
m.board[8] = { card = Card(1), owner = 1 }
check("and it grows as the board fills", M.Plus(m, dead, 9, 1) == 3)
local brew = With("brew")
m = On(Dear("curse", 5), { { 2, 2, brew }, { 4, 2, Card(4) } })
check("Bitter Brew: enemies of cost 2 or more next to it get -2, cheaper ones don't", M.Plus(m, Dear("curse", 5), 1, 1) == -2 and M.Plus(m, two, 1, 1) == -2 and M.Plus(m, Dear("curse", 5), 1, 2) == 0 and M.Plus(m, Dear("curse", 5), 9, 1) == 0
	and M.Plus(m, With("curse"), 1, 1) == 0 and M.Reasons(m, Dear("curse", 5), 1, 1)[1] == "-2 for Bitter Brew")
local wolf = With("curse")
m = On(wolf, { { 2, 2, Card(3) }, { 3, 2, Card(3) } })
e = M.Place(m, 1, 1, 1)
check("Worgen Curse: its flips chain, and equal numbers win in the chain", Owners(m, 2, 3) == "11" and #e.chain == 1, Owners(m, 2, 3))
m = On(wolf, { { 2, 2, Card(4) } })
M.Place(m, 1, 1, 1)
check("placing it, an equal number doesn't win", Owners(m, 2) == "2")

-- WHAT: The boards and abilities of #68.
m = On(Card(5), {}, { [1] = CLOTH, [2] = PLATE }); m.zone = Z["Desolace"]
check("Desolace: marked tiles count double, but not for character cards", M.Plus(m, Card(4, CLOTH), 1, 1) == 2 and M.Plus(m, Card(4, CLOTH), 2, 1) == -2 and M.Plus(m, Card(4, CLOTH), 5, 1) == 0 and M.Plus(m, With("curse"), 1, 1) == 0 and M.MarkWorth(m) == 2
	and M.Reasons(m, Card(4, CLOTH), 1, 1)[1] == "+2 for the Cloth tile" and M.Reasons(m, Card(4, CLOTH), 2, 1)[1] == "-2 for the Plate tile", M.Reasons(m, Card(4, CLOTH), 1, 1)[1])
local function Cost(cost, n) local x = Card(n); x.cost = cost; return x end
-- WHAT: The bonus for a card's cost at each cost from 1 to 6, as one text.
local function Bonus(zone) local out = ""; for cost = 1, 6 do out = out .. M.CostBonus(zone, { cost = cost }) end return out end
check("the cost bonus: low, high, another rule, no zone", Bonus(Z["Westfall"]) == "110000" and Bonus(Z["Tanaris"]) == "000111" and Bonus(Z["The Barrens"]) == "000000" and Bonus(nil) == "000000")
m.zone, m.tiles = Z["Tanaris"], {}
check("Tanaris: cards of cost 4 or more get +1", M.Plus(m, Cost(4, 4), 5, 1) == 1 and M.Plus(m, Cost(3, 4), 5, 1) == 0 and M.Reasons(m, Cost(5, 4), 5, 1)[1] == "+1 for its high cost" and M.MarkWorth(m) == 1)
check("the other new zones play like older ones", Z["Dustwallow Marsh"].rule == "equal" and Z["Feralas"].rule == "chain" and Z["The Hinterlands"].rule == "edge")
m = On(With("blizzard"), { { 3, 2, Card(4) }, { 9, 2, Card(4) }, { 7, 1, Card(4) } })
M.Place(m, 1, 1, 1)
check("Blizzard: every enemy card gets -1, also far away; its own side doesn't", M.Value(m, 3, 1) == 3 and M.Value(m, 9, 1) == 3 and M.Value(m, 7, 1) == 4 and M.Value(m, 1, 1) == 4 and M.Reasons(m, Card(4), 9, 2)[1] == "-1 for Blizzard")
check("a copy of the match knows it too", M.Value(M.Copy(m), 9, 1) == 3)
m = On(With("blizzard"), { { 2, 2, Card(4) } })
M.Place(m, 1, 1, 1)
check("it counts from the moment it is placed", Owners(m, 2) == "1")
m = On(With("tax"), { { 2, 2, Card(5) }, { 3, 2, Card(5) }, { 7, 1, Card(5) } }, { [2] = CLOTH, [7] = CLOTH })
M.Place(m, 1, 1, 9)
check("Dock Tax: enemy cards on marked tiles get -2, nobody else", M.Plus(m, Card(5, CLOTH), 2, 2) == -1 and M.Plus(m, Card(5), 3, 2) == 0 and M.Plus(m, Card(5, CLOTH), 7, 1) == 1 and M.Reasons(m, Card(5, CLOTH), 2, 2)[2] == "-2 for Dock Tax")
local bear, hunter = With("misha"), With("biggame")
m = On(Card(1), { { 2, 1, Card(1) }, { 4, 1, Card(1) }, { 8, 2, Cost(3, 1) }, { 6, 2, Cost(2, 1) } })
check("Misha: +3 with exactly one friend next to it", M.Plus(m, bear, 1, 1) == 0 and M.Plus(m, bear, 3, 1) == 3 and M.Plus(m, bear, 9, 1) == 0)
check("Big Game Hunter: +2 beside an enemy of cost 3 or more, once", M.Plus(m, hunter, 7, 1) == 2 and M.Plus(m, hunter, 3, 1) == 0 and M.Plus(m, hunter, 7, 2) == 0)
m = On(With("ambush"), { { 2, 2, Card(5) }, { 4, 2, Card(6) } })
M.Place(m, 1, 1, 1)
check("Ambush: +2 when placed, gone afterwards", Owners(m, 2, 4) == "12" and M.Value(m, 1, 1) == 4)
-- WHAT: Arise!: a card of each side, flipped by the other, next to her.
m = On(With("arise"), { { 2, 2, Card(9) }, { 4, 2, Card(9) }, { 6, 2, Card(9) } })
m.board[2].from, m.board[4].from, m.board[6].from = 1, 2, 1
e = M.Place(m, 1, 1, 5)
check("Arise!: your own cards next to it come back, whatever their numbers", Owners(m, 2, 4, 6) == "121" and #e.flips == 2 and #e.chain == 0, Owners(m, 2, 4, 6))
m = On(Card(5), { { 2, 2, Card(3) } })
M.Place(m, 1, 1, 1)
check("a placed card remembers its side, also in a copy", m.board[1].from == 1 and M.Copy(m).board[1].from == 1)
m = On(With("stormhammer"), { { 2, 2, Card(3, PLATE) }, { 3, 2, Card(2, PLATE) } })
e = M.Place(m, 1, 1, 1)
check("Stormhammer: plate doesn't hold, in the chain neither", Owners(m, 2, 3) == "11" and #e.held == 0 and #e.chain == 1, Owners(m, 2, 3))
local loa = With("voodoo")
m = On(Card(5), { { 2, 2, Card(3) }, { 5, 2, loa }, { 4, 2, Card(3) }, { 7, 2, Card(3) } })
e = M.Place(m, 1, 1, 1)
check("Big Bad Voodoo: friends next to it hold once", Owners(m, 2, 4) == "22" and #e.held == 2)
m.hands[2][1] = Card(1); M.Place(m, 2, 1, 9)
m.hands[1][1] = Card(5); M.Place(m, 1, 1, 3)
check("not a second time", Owners(m, 2) == "1")
m = On(Card(5), { { 2, 2, loa } })
M.Place(m, 1, 1, 1)
check("nor itself", Owners(m, 2) == "1")
m = On(Card(5), { { 2, 2, Card(3) }, { 6, 2, Card(3) }, { 5, 2, loa } })
m.hands[1][1] = Card(5, LEATHER); M.Place(m, 1, 1, 3)
check("nor does it cover cards once it has changed sides", (function() m.board[5].owner = 1; m.board[2].held, m.turn = nil, 1; m.hands[1][1] = Card(5); M.Place(m, 1, 1, 1); return Owners(m, 2) end)() == "1")
local bow, jar = With("longbow"), With("souls")
m = On(Card(1), {})
check("Longbow: +2 on corners only", M.Plus(m, bow, 1, 1) == 2 and M.Plus(m, bow, 9, 1) == 2 and M.Plus(m, bow, 2, 1) == 0 and M.Plus(m, bow, 5, 1) == 0)
m = On(Card(5), { { 2, 2, Card(3) }, { 4, 2, Card(3) } })
m.board[2].from, m.board[4].from = 2, 2
M.Place(m, 1, 1, 1)
check("Jar of Souls: +1 for each card that lies on the other side than it was placed", M.Plus(m, jar, 9, 1) == 2 and M.Plus(m, jar, 9, 2) == 2)
m = On(ns.CardRules.Character("marin", { cost = 1, sides = { 7, 1, 1, 1 }, ability = "elixir" }), { { 2, 2, Card(6) }, { 4, 2, Card(7) } })
M.Place(m, 1, 1, 1)
check("Noggenfogger Elixir: the highest number on every side when placed, then as printed", Owners(m, 2, 4) == "12" and M.Value(m, 1, 2) == 1)
local ape, priest = With("jungle"), With("blood")
m = On(Card(1), { { 9, 2, Cost(1, 1) } })
check("King of the Jungle: +2 until a dearer card lies on the board", M.Plus(m, ape, 1, 1) == 2 and (function() m.board[8] = { card = Cost(2, 1), owner = 1 }; return M.Plus(m, ape, 1, 1) end)() == 0)
m = On(Card(1), { { 5, 1, priest }, { 2, 1, Card(4) }, { 4, 1, Card(4) }, { 6, 2, Card(4) } })
check("Blood Ritual: +2 for each friend next to it, who get -1; enemies don't", M.Value(m, 5, 1) == 8 and M.Value(m, 2, 1) == 3 and M.Value(m, 6, 1) == 4 and M.Reasons(m, Card(4), 2, 1)[1] == "-1 for Blood Ritual")
local sand = With("sandfury")
m = On(Card(1), { { 1, 2, Card(1) }, { 2, 2, Card(1) }, { 3, 2, Card(1) }, { 4, 1, Card(1) } })
check("Sandfury: +1 for every two enemy cards, rounded down", M.Plus(m, sand, 9, 1) == 1 and M.Plus(m, sand, 9, 2) == 0)

-- WHAT: The boards and abilities of #69.
m = On(Card(5), {}); m.zone = Z["Western Plaguelands"]
local rows = {}; for i = 1, 9 do rows[i] = M.TileBonus(m, i) end
check("Western Plaguelands: +1 on the middle row only", table.concat(rows) == "000111000" and M.Reasons(m, Card(4), 4, 1)[1] == "+1 for the middle row", table.concat(rows))
check("Teldrassil plays like the Barrens", Z["Teldrassil"].rule == "corner")
m = On(Card(5), { { 2, 2, Card(3) } }); m.zone, m.board[2].from = Z["Eastern Plaguelands"], 2
check("Eastern Plaguelands: a card where it was placed gets nothing", M.Plus(m, m.board[2].card, 2, 2) == 0)
M.Place(m, 1, 1, 1)
check("and +1 once it changed sides", Owners(m, 2) == "1" and M.Plus(m, m.board[2].card, 2, 1) == 1 and M.Plus(m, m.board[1].card, 1, 1) == 0 and M.Reasons(m, m.board[2].card, 2, 1)[1] == "+1 for having changed sides")

-- WHAT: Abilities that reach further: the card with one is placed on `tile`, the others lie there already.
local function Reach(ability, tile, cards, tiles) local x = On(With(ability), cards, tiles); M.Place(x, 1, 1, tile); return x end
local function Gain(x, tile) return M.Plus(x, x.board[tile].card, tile, x.board[tile].owner) end
m = Reach("guard", 1, { { 3, 1, Card(4) }, { 7, 1, Card(4) }, { 5, 1, Card(4) }, { 2, 2, Card(9) } })
check("Highlord's Guard: +1 in its row and column, not for itself, enemies or the rest", Gain(m, 3) == 1 and Gain(m, 7) == 1 and Gain(m, 5) == 0 and Gain(m, 2) == 0 and Gain(m, 1) == 0 and M.Reasons(m, Card(4), 3, 1)[1] == "+1 for Highlord's Guard")
m = Reach("elune", 1, { { 9, 1, Card(4) }, { 5, 1, Card(4) }, { 6, 1, Card(4) }, { 3, 2, Card(9) } })
check("Elune's Light: +2 for your other cards on corners", Gain(m, 9) == 2 and Gain(m, 5) == 0 and Gain(m, 6) == 0 and Gain(m, 3) == 0 and Gain(m, 1) == 0)
m = Reach("gadgets", 1, { { 9, 1, With("curse") }, { 5, 1, Card(4) }, { 3, 2, Card(9, CLOTH) } }, { [1] = CLOTH, [3] = CLOTH, [9] = MAIL })
check("Gadgets: +2 for your other cards on marked tiles, character cards too", Gain(m, 9) == 2 and Gain(m, 5) == 0 and Gain(m, 3) == 1 and Gain(m, 1) == 0)
m = Reach("redemption", 1, { { 9, 1, Card(4) }, { 5, 1, Card(4) }, { 3, 2, Card(9) } })
m.board[9].from, m.board[5].from, m.board[3].from = 2, 1, 1
check("Redemption: +2 for your cards that the enemy placed", Gain(m, 9) == 2 and Gain(m, 5) == 0 and Gain(m, 3) == 0 and M.Reasons(m, Card(4), 9, 1)[1] == "+2 for Redemption")
m = Reach("livingfire", 1, { { 3, 2, Card(9) }, { 7, 2, Card(9) }, { 5, 2, Card(9) }, { 4, 1, Card(4) } })
check("Living Fire: -1 for enemies in its row and column", Gain(m, 3) == -1 and Gain(m, 7) == -1 and Gain(m, 5) == 0 and Gain(m, 4) == 0 and M.Reasons(m, Card(9), 3, 2)[1] == "-1 for Living Fire")
m = Reach("order", 1, { { 9, 2, Cost(5, 9) }, { 3, 2, Cost(6, 9) }, { 5, 2, Cost(4, 9) }, { 7, 1, Cost(6, 9) } })
check("Emperor's Order: -2 for enemies of cost 5 or 6", Gain(m, 9) == -2 and Gain(m, 3) == -2 and Gain(m, 5) == 0 and Gain(m, 7) == 0)
m = Reach("portal", 5, { { 9, 2, Card(9) }, { 6, 2, Card(9) }, { 7, 1, Card(9) } })
check("Shadow Portal: -2 for enemies on corners", Gain(m, 9) == -2 and Gain(m, 6) == 0 and Gain(m, 7) == 0 and Gain(M.Copy(m), 9) == -2)
m = On(Card(1), { { 5, 1, With("roots") }, { 2, 1, Card(4) }, { 4, 1, Card(4) }, { 6, 2, Card(4) }, { 9, 1, Card(4) } })
check("Poisoned Roots: +2 for your cards next to it, -1 for itself for each", Gain(m, 2) == 2 and Gain(m, 9) == 0 and Gain(m, 6) == 0 and Gain(m, 5) == -2 and M.Reasons(m, m.board[5].card, 5, 1)[1] == "-2 for Poisoned Roots")
m.board[5].card = With("poison")
check("Poison: -2 for every card next to it, its own side's too", Gain(m, 2) == -2 and Gain(m, 6) == -2 and Gain(m, 9) == 0 and Gain(m, 5) == 0)
m.board[5].card = With("tyrant")
check("Tyrant King: +1 for each card next to it, whoever owns it", Gain(m, 5) == 3)
m.board[5].card = With("cleave")
check("Cleave: nothing beside one enemy", Gain(m, 5) == 0)
m.board[4].owner = 2
check("+3 beside two", Gain(m, 5) == 3 and M.Reasons(m, m.board[5].card, 5, 1)[1] == "+3 for Cleave")
m = On(With("summoner"), { { 1, 1, Card(4) }, { 9, 1, Cost(4, 4) }, { 3, 2, Card(4) } })
check("Summoner: +1 for each of your cards of cost 3 or less, wherever it lies", M.Plus(m, With("summoner"), 5, 1) == 1)
for _, i in ipairs({ 2, 4, 6, 7 }) do m.board[i] = { card = Card(1), owner = 1 } end
check("up to +3", M.Plus(m, With("summoner"), 5, 1) == 3)

-- WHAT: Abilities of the moment: what a placed card's own strike does.
m = On(With("lightning"), { { 2, 2, Card(4) }, { 3, 2, Card(3) } })
e = M.Place(m, 1, 1, 1)
check("Chain Lightning: +1 when placed, its flips chain, and afterwards it has no +1", Owners(m, 2, 3) == "11" and #e.chain == 1 and Gain(m, 1) == 0, Owners(m, 2, 3))
m = On(With("deadaim"), { { 2, 2, Card(4, PLATE) }, { 4, 2, Card(5) } })
e = M.Place(m, 1, 1, 1)
check("Dead Aim: equal numbers win and plate can't hold; a higher number still can", Owners(m, 2, 4) == "12" and #e.held == 0)
m = On(With("forsaken"), { { 2, 2, Card(3) } })
M.Place(m, 1, 1, 1)
check("Forsaken: what it flipped gets +2", Owners(m, 2) == "1" and Gain(m, 2) == 2 and Gain(M.Copy(m), 2) == 2 and M.Reasons(m, Card(3), 2, 1)[1] == "+2 for Forsaken")
m.hands[2][1] = Card(6); M.Place(m, 2, 1, 3)
check("until it is flipped back", Owners(m, 2) == "2" and Gain(m, 2) == 0)
m = On(With("devourer"), { { 2, 2, Card(1) }, { 4, 2, Card(1) }, { 6, 2, Card(1) }, { 8, 2, Card(1) } })
M.Place(m, 1, 1, 5)
check("Devourer: +1 for each card it flipped, up to +3, kept in a copy", Gain(m, 5) == 3 and Gain(M.Copy(m), 5) == 3)
-- WHAT: Two that change with every card placed after them, whoever places it.
for _, w in ipairs({ { "yeti", "0,1,2,3,3", "Wind-Up Yeti: grows by 1 with each card after it, up to +3" }, { "firewater", "3,2,1,0,0", "Firewater: +3 that fades by 1 with each card after it" } }) do
	m = On(With(w[1]), {})
	M.Place(m, 1, 1, 1)
	local seen = { Gain(m, 1) }
	for i, t in ipairs({ 9, 3, 7, 6 }) do M.Place(m, i % 2 == 1 and 2 or 1, 1, t); seen[i + 1] = Gain(m, 1) end
	check(w[3], table.concat(seen, ",") == w[2], table.concat(seen, ","))
end
check("Firewater is there before it is placed, the yeti's gain isn't", M.Plus(On(Card(1), {}), With("firewater"), 1, 1) == 3 and M.Plus(On(Card(1), {}), With("yeti"), 1, 1) == 0)

-- WHAT: Turn Back Time: side 2 flips two cards at once, then side 1 takes back the dearer one.
local function Lost(mine)
	local x = On(mine, { { 2, 1, Card(1) }, { 4, 1, Cost(3, 1) }, { 9, 2, Card(1) } })
	x.turn, x.hands[2][1] = 2, Card(5)
	M.Place(x, 2, 1, 1)
	return x
end
m = Lost(With("turnback"))
local taken = Owners(m, 2, 4)
e = M.Place(M.Copy(m), 1, 1, 8)
check("Turn Back Time: the last card the enemy flipped comes back, the dearest of several, also in a copy", taken == "22" and #e.flips == 2 and e.flips[2] == 4, #e.flips)
M.Place(m, 1, 1, 8)
check("and only that one", Owners(m, 2, 4) == "21")
m = On(With("turnback"), { { 9, 2, Card(1) } })
check("nothing lost yet: it places like any card", #M.Place(m, 1, 1, 1).flips == 0)

-- WHAT: Whispers at Court: abilities next to it stop, each kind of them, and start again when it is gone.
m = Reach("whispers", 5, { { 2, 2, With("hex") }, { 3, 1, Card(4) }, { 4, 2, With("rivals") }, { 9, 2, With("blizzard") }, { 6, 2, With("endurance") } })
m.wide, m.board[6].held = true, true
check("Whispers at Court: neighbours, whole-board reach and own gains", Gain(m, 3) == -1 and Gain(m, 4) == 0 and Gain(m, 6) == 0 and Gain(m, 5) == -1, Gain(m, 3) .. " " .. Gain(m, 5))
m.board[5].owner = 2
check("on your side it silences nobody of yours", Gain(m, 3) == -2 and Gain(m, 6) == 1)
m = Reach("whispers", 5, { { 2, 2, With("getsup") }, { 7, 1, With("whispers") } })
m.board[2].owner = 2
m.turn, m.hands[1][1] = 1, Card(9)
check("a silenced card shrugs off nothing", #M.Place(m, 1, 1, 1).held == 0 and Owners(m, 2) == "1")
m = Reach("whispers", 5, { { 2, 1, Card(1) }, { 3, 2, Card(1) } })
m.hands[2][1] = With("ambush"); m.turn = 2
M.Place(m, 2, 1, 4)
check("a card placed next to it can't use its ability", Owners(m, 5) == "1")
m = Reach("whispers", 5, { { 2, 2, With("whispers") }, { 1, 1, With("closing") } })
check("two of them don't silence each other", m.board[2].owner == 2 and M.Plus(On(Card(1), {}), With("longbow"), 1, 1) == 2 and (function() m.board[1].card = With("longbow"); return Gain(m, 1) end)() == 0)

-- WHAT: The opponent's cards: every set of his type, in Bronze, finished or not.
local function Set(key, name, armor, n, have) local s = { key = key, name = name, armor = armor, total = n, collected = have, minLevel = 5, maxLevel = 5, pieces = {} }; for i = 1, n do s.pieces[i] = { id = i, rl = 5 } end; return s end
local sets = { Set("stem:Flax:1:5", "Flax", 1, 5, 0), Set("stem:Small:1:5", "Small", 1, 4, 4), Set("stem:Other:1:5", "Other", 1, 5, 5), Set("stem:Rough Leather:2:10", "Rough Leather", 2, 5, 5) }
local theirs = O.Cards(sets, O.Find("pestle"))
check("his cards: his armour type, five or more items, each with a person, collected or not", #theirs == 2 and theirs[2].person.shared and theirs[1].set == sets[1] and theirs[1].edition == "Bronze" and not ns.People.GivesCard(sets[1]))

-- WHAT: Whole matches, computer against computer, three in each zone, with sudden death when it comes to that.
local clean, wins, replays = true, { [0] = 0, 0, 0 }, 0
for g = 1, 3 * #M.ZONES do
	local g1, g2 = O.Hand(pool, 15, 3, math.random), O.Hand(pool, 15, 3, math.random)
	local zone = M.ZONES[g % #M.ZONES + 1]
	m = M.New(g1, g2, M.Tiles(zone.armor, math.random), g % 2 + 1, zone)
	for turn = 1, 27 do
		if m.tie then M.Replay(m); replays = replays + 1 end
		if m.over then break end
		if M.Score(m, 1) + M.Score(m, 2) ~= 10 then clean = false end
		if not M.Place(m, m.turn, O.Move(m, m.turn, math.random)) then clean = false end
	end
	if not m.over or #m.log ~= 9 + 10 * m.replays or m.replays > 2 or #m.hands[1] + #m.hands[2] ~= 1 then clean = false else wins[m.over] = wins[m.over] + 1 end
end
check("three matches in every zone: nine legal moves on each board, always ten cards in all, then a result", clean)
check("both sides can win, and sudden death happens", wins[1] > 0 and wins[2] > 0 and replays > 0, wins[1] .. "-" .. wins[2] .. ", " .. replays .. " replays")
check("no move when it isn't his turn or the match is over", O.Move(m, m.turn, math.random) == nil and O.Move(On(Card(1), {}), 2, math.random) == nil)
m = On(Card(5), { { 2, 1, Card(1) }, { 4, 1, Card(1) }, { 6, 1, Card(9) } })
m.turn = 2; m.hands[2] = { Card(5) }
local _, tile = O.Move(m, 2, function() return 0 end)
check("without luck he takes the move that flips the most", tile == 1 or tile == 5, tile)

-- WHAT: The hard opponent (#59).
-- WHAT: The value of a match for `side` with best play to the end, tried out in full. WHY: The addon's search cuts lines
--       short; this one doesn't, so it shows whether cutting changed anything.
local function Truth(x, side)
	if x.over or x.tie then return M.Score(x, side) - M.Score(x, 3 - side) + (x.over == side and 100 or x.over == 3 - side and -100 or 0) end
	local best
	for i = 1, #x.hands[side] do for t = 1, 9 do if not x.board[t] then
		local _, after = M.Preview(x, side, i, t)
		local v = -Truth(after, 3 - side)
		if not best or v > best then best = v end
	end end end
	return best
end
-- WHAT: A random match in zone `z`, played by easy moves until `empty` tiles are left.
local function Until(empty, z)
	local zone = M.ZONES[z]
	local x = M.New(O.Hand(pool, 15, 3, math.random), O.Hand(pool, 15, 3, math.random), M.Tiles(zone.armor, math.random), math.random(2), zone)
	while x.placed < 9 - empty do M.Place(x, x.turn, O.Move(x, x.turn, math.random)) end
	return x
end
local exact, winsThere, lostWins = true, 0, 0
-- WHAT: Two matches in every zone, with one to four empty tiles.
for g = 1, 2 * #M.ZONES do
	local x = Until(g % 4 + 1, g % #M.ZONES + 1)
	local side, value = x.turn, Truth(x, x.turn)
	local i, t = O.Move(x, side, math.random, true)
	local _, after = M.Preview(x, side, i, t)
	if -Truth(after, 3 - side) ~= value then exact = false end
	if value > 50 then
		winsThere = winsThere + 1
		-- WHAT: Played on against easy answers. WHY: A win that is there must also arrive.
		while not x.over and not x.tie do M.Place(x, x.turn, O.Move(x, x.turn, math.random, x.turn == side)) end
		if x.over ~= side then lostWins = lostWins + 1 end
	end
end
check("near the end a hard opponent always finds the best move", exact)
check("and takes every win that is there", winsThere > 0 and lostWins == 0, lostWins .. " of " .. winsThere .. " lost")
m = M.New({ Card(1), Card(1), Card(1), Card(1), Card(1) }, { Card(1), Card(1), Card(1), Card(1), Card(1) }, {}, 2)
for i = 1, 8 do m.board[i] = { card = Card(3), owner = i <= 5 and 1 or 2 } end
m.board[6].owner, m.placed, m.hands = 1, 8, { {}, { Card(1), Card(5) } }
m.board[8].owner = 1
check("the winning card for the last tile, whatever the luck", O.Move(m, 2, function() return 0 end, true) == 2 and O.Move(m, 2, math.random, true) == 2)

-- WHAT: The same luck twice: a fixed row of numbers. WHY: Both searches must differ in nothing but the pauses.
local function Luck(seed) return function() seed = (seed * 137 + 59) % 1009; return seed / 1009 end end
local same, pauses = true, 0
-- WHAT: One zone for each rule, by its number, and the empty tiles there. WHY: The full search slows with empty tiles, so only
--       some start early.
local RULED = { { 1, 9 }, { 2, 8 }, { 3, 7 }, { 4, 5 }, { 5, 4 }, { 6, 2 }, { 10, 5 }, { 13, 7 }, { 15, 4 }, { 18, 5 }, { 19, 4 } }
local ruled, rules = {}, 0
for _, r in ipairs(RULED) do ruled[M.ZONES[r[1]].rule or "none"] = true end
for _, z in ipairs(M.ZONES) do if not ruled[z.rule or "none"] then rules = rules + 1 end end
check("the paused searches below cover every zone rule", rules == 0, rules .. " zones left out")
for g, r in ipairs(RULED) do
	local x = Until(r[2], r[1])
	local log = #x.log
	local i1, t1 = O.Move(x, x.turn, Luck(g), true)
	local co = coroutine.create(function() return O.Move(x, x.turn, Luck(g), true, coroutine.yield) end)
	local _, i2, t2
	repeat _, i2, t2 = coroutine.resume(co); pauses = pauses + 1 until coroutine.status(co) == "dead"
	if not i1 or i1 ~= i2 or t1 ~= t2 or #x.log ~= log or x.board[t1] then same = false end
end
check("a search paused at every step gives the same move as an unbroken one", same and pauses > 1000, pauses .. " pauses")
check("a hard one doesn't move out of turn either", O.Move(m, 1, math.random, true) == nil)

-- WHAT: Hands of every opponent in the list, and of each armour type that has painted people, from sets nobody finished.
local painted = {}
for key in pairs(ns.People.LIST) do
	local armor, level = key:match(":(%d):(%d+)$")
	local s = Set(key, key, tonumber(armor), 5, 0)
	s.minLevel, s.maxLevel = tonumber(level), tonumber(level)
	for _, p in ipairs(s.pieces) do p.rl = tonumber(level) end
	painted[#painted + 1] = s
end
local foes = { { armor = 1, budget = 6, tries = 5 }, { armor = 2, budget = 6, tries = 5 }, { armor = 3, budget = 5, tries = 40 } }
for _, foe in ipairs(O.LIST) do foes[#foes + 1] = foe end
local fine = true
for _, foe in ipairs(foes) do for _ = 1, 20 do
	local hand = O.Hand(O.Cards(painted, foe), foe.budget, foe.tries, math.random, nil, O.Own(foe))
	if not hand or not M.CheckHand(hand, foe.budget) then fine = false break end
	for _, c in ipairs(hand) do if c.char ~= (foe.card and c == hand[1] and foe.id or nil) or (not c.char and (c.armor ~= foe.armor or ns.People.GivesCard(c.set))) then fine = false end end
end end
check("every opponent's hand: legal, within his budget, his armour type, his own card if he has one, and no card for the player", fine)

-- WHAT: Giving up.
m = On(Card(5), {})
check("giving up: the other side wins, once", M.GiveUp(m, 1) == true and m.over == 2 and m.gaveUp and M.GiveUp(m, 2) == nil and m.over == 2 and M.Place(m, 1, 1, 1) == nil)

-- WHAT: Saving and loading (#61). Cards by key: ten of them, with numbers that differ.
local known = {}
for i = 1, 10 do known["s" .. i] = Card(i % 7 + 1, i % 4 + 1, i % 5 + 2, i % 3 + 3, i % 6 + 1); known["s" .. i].key = "s" .. i end
-- WHAT: One of them is a character card. WHY: It has no set, and must come back like the others.
known.s3.char, known.s3.armor, known.s3.ability = "three", nil, "candlelight"
local function CardOf(key) return known[key] end
known.c2 = Card(2); known.c2.key, known.c2.char = "c2", "two"
local function Five(from) local h = {}; for i = 1, 5 do h[i] = known["s" .. (from + i)] end return h end
-- WHAT: Everything that makes up a match's state, as text.
local function State(x)
	local t = { x.turn, x.first, x.placed, x.replays, tostring(x.tie), x.cost[1], x.cost[2], x.zone.name, #x.log }
	for i = 1, 9 do local b = x.board[i]; t[#t + 1] = (b and b.card.key .. b.owner .. tostring(b.held) or "-") .. (x.tiles[i] or "") end
	for side = 1, 2 do for _, c in ipairs(x.hands[side]) do t[#t + 1] = c.key end end
	return table.concat(t, " ")
end
-- WHAT: A copy holding only what the game can write to disk; anything else is an error.
local function Disk(x)
	if type(x) ~= "table" then assert(type(x) ~= "function" and type(x) ~= "userdata"); return x end
	assert(getmetatable(x) == nil)
	local c = {}; for k, v in pairs(x) do c[k] = Disk(v) end
	return c
end
local same, points, ties, sudden = true, 0, 0, 0
for n = 1, 60 do
	local zone = M.ZONES[n % #M.ZONES + 1]
	m = M.New(Five(0), Five(5), M.Tiles(zone.armor, math.random), n % 2 + 1, zone)
	while not m.over do
		local back = M.Load(Disk(M.Save(m)), CardOf)
		points = points + 1
		if not back or State(back) ~= State(m) then same = false end
		if m.tie then
			ties = ties + 1; M.Replay(m)
			back = M.Load(Disk(M.Save(m)), CardOf)
			sudden = sudden + 1
			if not back or State(back) ~= State(m) then same = false end
		end
		M.Place(m, m.turn, math.random(#m.hands[m.turn]), (function() local t repeat t = math.random(9) until not m.board[t]; return t end)())
	end
end
check("saved and loaded at every point of 60 matches, also at 5-5 and in sudden death, it is the same match", same and points > 500 and ties > 0 and sudden > 0, points .. " points, " .. ties .. " ties")

-- WHAT: Damaged saves. Each change breaks one thing.
m = M.New(Five(0), Five(5), { [1] = 1, [5] = 1, [9] = 2 }, 1, M.ZONES[2])
M.Place(m, 1, 1, 5); M.Place(m, 2, 2, 1)
check("the undamaged one loads", M.Load(Disk(M.Save(m)), CardOf) ~= nil)
local bad = {
	{ "no zone", function(d) d.zone = nil end }, { "unknown zone", function(d) d.zone = 99 end }, { "zone as text", function(d) d.zone = "2" end },
	{ "first side 3", function(d) d.first = 3 end }, { "no tiles", function(d) d.tiles = nil end }, { "tile 10", function(d) d.tiles[10] = 1 end },
	{ "tile named", function(d) d.tiles.x = 1 end }, { "armour 7", function(d) d.tiles[1] = 7 end }, { "no hands", function(d) d.hands = 5 end },
	{ "one hand", function(d) d.hands[2] = nil end }, { "four cards", function(d) d.hands[1][5] = nil end }, { "a card twice", function(d) d.hands[1][5] = d.hands[1][1] end },
	{ "two character cards", function(d) d.hands[1][5].key = "c2" end },
	{ "unknown card", function(d) d.hands[1][3].key = "gone" end }, { "card as text", function(d) d.hands[1][3] = "s3" end },
	{ "no moves", function(d) d.moves = nil end }, { "move as number", function(d) d.moves[2] = 4 end }, { "half a move", function(d) d.moves[2] = { 1 } end },
	{ "taken tile", function(d) d.moves[2][2] = 5 end }, { "card not in hand", function(d) d.moves[3] = { 5, 2 } end }, { "half tile", function(d) d.moves[2][2] = 1.5 end },
	{ "not a number", function(d) d.moves[2][2] = 0 / 0 end }, { "sudden death too early", function(d) d.replays = 1 end }, { "no replays", function(d) d.replays = nil end },
}
for _, x in ipairs(bad) do
	local d = Disk(M.Save(m)); x[2](d)
	local fine, got = pcall(M.Load, d, CardOf)
	check("damaged save, " .. x[1] .. ": nothing loaded, no error", fine and got == nil, got)
end
check("a save that isn't a table", M.Load("x", CardOf) == nil and M.Load(nil, CardOf) == nil)
Test.Done()
