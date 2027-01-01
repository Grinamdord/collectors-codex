-- Collector's Codex: the computer player of the card game (PRD-004 #57, #59, #62, #63).
-- WHAT: Picks a legal hand and chooses moves, as an easy opponent or a hard one. No game calls.
-- WHY:  Kept apart from the rules and from the list of opponents (CardNpcs.lua), so each can change alone.
local _, ns = ...
local Opponent = {}
ns.CardOpponent = Opponent

-- WHAT: The points a player's hand may cost.
Opponent.BUDGET = 15

-- WHAT: The opponents; CardNpcs.lua adds them and says what an entry holds.
Opponent.LIST = {}
-- WHAT: Everybody with a character card: the opponents, and the enemies that drop theirs (#64). CardNpcs.lua adds these too.
-- WHY:  An enemy can't be played against, but its card can be in a hand or a saved match.
Opponent.OWNERS = {}

-- WHAT: The partner for practice matches: an easy one with sets of every armour type, no `card` and no `budget` (their hand may
--       cost what the player's does). CardNpcs.lua sets `zone` before each match.
-- WHY:  A match anywhere without finding or targeting anybody. Not in LIST, so they are never found, counted or won from.
Opponent.PRACTICE = { id = "practice", name = "Practice partner", practice = true, tries = 3, hard = false }

-- WHAT: The opponent with that id, or nil. WHY: A saved match names its opponent by id, a practice match too.
function Opponent.Find(id)
	if id == Opponent.PRACTICE.id then return Opponent.PRACTICE end
	for _, foe in ipairs(Opponent.LIST) do if foe.id == id then return foe end end
end

-- WHAT: The opponent's own character card, or nil when they have none; and the character card with that card key, or nil.
-- WHY:  Made new each time from their entry, like a set's card, so saved data holds only who was beaten.
function Opponent.Own(foe)
	if not foe.card then return nil end
	local card = ns.CardRules.Character(foe.id, foe.card)
	card.foe, card.person = foe, { role = foe.name, line = foe.card.line, art = foe.card.art }
	return card
end
function Opponent.CardOf(key)
	local id = key:match("^npc:(.+)$")
	for _, foe in ipairs(Opponent.OWNERS) do if foe.id == id then return Opponent.Own(foe) end end
end

-- WHAT: The board (one of CardMatch.ZONES) an opponent plays on: their entry's `board`, else the zone they live in; nil for
--       an unknown zone. WHY: A city has no board of its own and borrows the one outside its gates.
function Opponent.Zone(foe)
	for _, z in ipairs(ns.CardMatch.ZONES) do if z.name == (foe.board or foe.zone) then return z end end
end

-- WHAT: The cards an opponent may use: every set of its armour type (of any, when it names none), in Bronze, collected or not.
-- WHY:  The opponent needs cards the player may not have. They are made for the match only, so they never become the
--       player's.
function Opponent.Cards(sets, foe)
	local out = {}
	for _, s in ipairs(sets) do
		-- WHAT: The person is looked up last. WHY: It takes a hash, and most sets are of another armour type.
		local person = s.armor and s.armor == (foe.armor or s.armor) and ns.People.BigEnough(s) and ns.People.Of(s)
		if person then
			local card = ns.CardRules.Of(s.key, ns.Album.SetLevel(s), s.armor, "Bronze")
			card.set, card.person, card.edition = s, person, "Bronze"
			out[#out + 1] = card
		end
	end
	return out
end

-- WHAT: A card's worth for a hand: its four numbers added up, and with a zone what it can gain there: 4 for a low or high cost
--       where that gives +1 on every side, 3 for the armour type of two of the marked tiles. An ability counts 4.
-- WHY:  A suggested hand should suit the zone. 3 and not 4, because the card must first get to such a tile. An ability
--       isn't in the four numbers, but is worth about one more on every side.
local function Worth(card, zone)
	local worth = card.sides[1] + card.sides[2] + card.sides[3] + card.sides[4]
	worth = worth + 4 * ns.CardMatch.CostBonus(zone, card)
	if zone and zone.armor == card.armor then worth = worth + 3 end
	if card.ability then worth = worth + 4 end
	return worth
end

-- WHAT: A hand of five different cards costing at most `budget`: the best of `tries` random ones, or nil when even the
--       five cheapest cost too much or there are fewer than five. `random(n)` gives 1 to n; `zone` (if any) counts in the worth.
--       At most one is a character card; `own`, if given, is that one and always in the hand.
-- WHY:  Few tries give a weaker and more varied hand, many a strong one. Each card leaves one point for every card still
--       to come, and a try that gets stuck is dropped.
function Opponent.Hand(cards, budget, tries, random, zone, own)
	local size = ns.CardMatch.HAND
	-- WHAT: What is left for the other cards. WHY: An opponent's own card costs points like any other (PRD-004).
	if own then budget = budget - own.cost end
	local best, most
	for _ = 1, tries do
		local pile, hand, left, worth, char = {}, { own }, budget, 0, own ~= nil
		for i, c in ipairs(cards) do pile[i] = c end
		while #pile > 0 and #hand < size do
			local c = table.remove(pile, random(#pile))
			if c.cost <= left - (size - 1 - #hand) and not (char and c.char) then
				hand[#hand + 1], left, worth = c, left - c.cost, worth + Worth(c, zone)
				char = char or c.char ~= nil
			end
		end
		if #hand == size and (not most or worth > most) then best, most = hand, worth end
	end
	if best then return best end
	-- WHAT: The five cheapest. WHY: The only hand left to try when every random one got stuck.
	local pile, hand, cost, char = {}, { own }, 0, own ~= nil
	for i, c in ipairs(cards) do pile[i] = c end
	table.sort(pile, function(a, b)
		if a.cost ~= b.cost then return a.cost < b.cost end
		return a.key < b.key
	end)
	for _, c in ipairs(pile) do
		if #hand < size and not (char and c.char) then hand[#hand + 1], cost, char = c, cost + c.cost, char or c.char ~= nil end
	end
	return #hand == size and cost <= budget and hand or nil
end

-- WHAT: How far luck can lift a weaker move, in cards. WHY: An easy opponent must miss things. In trial matches a player who
--       thinks one answer ahead wins about 9 in 10 and one who only counts flips about half; at 2.5 the latter lost more
--       than they won.
local WAVER = 5

-- WHAT: An easy move: the card and tile that flip the most right now, with luck mixed in.
local function EasyMove(m, side, random)
	local index, tile, best
	for i = 1, #m.hands[side] do
		for t = 1, 9 do
			if not m.board[t] then
				local event = ns.CardMatch.Preview(m, side, i, t)
				local value = #event.flips + #event.chain + random() * WAVER
				if not best or value > best then index, tile, best = i, t, value end
			end
		end
	end
	return index, tile
end

-- WHAT: With this many empty tiles or fewer a hard opponent plays every line to the end of the board. More than any value
--       in cards, WIN is what a won match is worth.
-- WHY:  Before that he looks at his move and the answer to it; a third step would take too long.
local ENDGAME, WIN = 5, 100

-- WHAT: How good match `m` is for `side`: its cards minus the other side's, plus or minus WIN when it is over. A 5-5 that
--       leads to sudden death is worth 0.
local function Value(m, side)
	local value = ns.CardMatch.Score(m, side) - ns.CardMatch.Score(m, 3 - side)
	if m.over == side then return value + WIN elseif m.over == 3 - side then return value - WIN end
	return value
end

-- WHAT: The value of `m` for `side`, whose turn it is, when both sides play their best for `depth` more cards. Values outside
--       `low` to `high` don't matter to the caller, so a line that leaves that range is cut short. `pause` runs for every
--       card tried.
-- WHY:  Cutting changes no result, only the time.
local function Search(m, side, depth, low, high, pause)
	if depth == 0 or m.over or m.tie then return Value(m, side) end
	for i = 1, #m.hands[side] do
		for t = 1, 9 do
			if not m.board[t] then
				if pause then pause() end
				local _, after = ns.CardMatch.Preview(m, side, i, t)
				local value = -Search(after, 3 - side, depth - 1, -high, -low, pause)
				if value > low then low = value end
				if low >= high then return low end
			end
		end
	end
	return low
end

-- WHAT: A hard move: the card and tile that leave `side` best off after the other side's best answers. Luck only chooses
--       between equally good moves. WHY: So he never throws a win away, but doesn't play the same match every time.
local function HardMove(m, side, random, pause)
	local empty = 9 - m.placed
	local depth = empty <= ENDGAME and empty - 1 or 1
	local index, tile, best, luck
	for i = 1, #m.hands[side] do
		for t = 1, 9 do
			if not m.board[t] then
				if pause then pause() end
				local _, after = ns.CardMatch.Preview(m, side, i, t)
				-- WHAT: A move worse than the best so far may be cut short; an equally good one gets its exact value.
				local value = -Search(after, 3 - side, depth, -2 * WIN, best and 1 - best or 2 * WIN, pause)
				local chance = random()
				if not best or value > best or (value == best and chance > luck) then index, tile, best, luck = i, t, value, chance end
			end
		end
	end
	return index, tile
end

-- WHAT: A move for `side`: the hand index and the tile, or nil when it isn't that side's turn. `random()` gives 0 to 1.
--       `hard`: looks at replies too. `pause`, if given, is called all through a hard search.
-- WHY:  `pause` lets the match page spread the search over frames (ADR-024) while this file makes no game calls. It
--       only waits, so the move is the same with or without it.
function Opponent.Move(m, side, random, hard, pause)
	if m.over or m.tie or m.turn ~= side then return nil end
	if hard then return HardMove(m, side, random, pause) end
	return EasyMove(m, side, random)
end
