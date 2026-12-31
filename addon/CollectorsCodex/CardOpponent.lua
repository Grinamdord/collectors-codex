-- Collector's Codex: the computer player of the card game (PRD-004 #57).
-- WHAT: Picks a legal hand and chooses moves. No game calls. For now one easy opponent, William Pestle.
-- WHY:  Kept apart from the rules, so a harder way of thinking (#59) and more opponents (#62) change only this file.
local _, ns = ...
local Opponent = {}
ns.CardOpponent = Opponent

-- WHAT: The points a player's hand may cost.
Opponent.BUDGET = 15

-- WHAT: The first opponent: the id his results are saved under (never change it), name, points for a hand,
--       favourite armour type, and how many hands he tries before he takes the best. WHY: PRD-004: five points means five cards of level 1-10 sets, so a new player's cards can beat him.
Opponent.PESTLE = { id = "pestle", name = "William Pestle", budget = 5, armor = 1, tries = 1 }
Opponent.LIST = { Opponent.PESTLE }

-- WHAT: The opponent with that id, or nil. WHY: A saved match names its opponent by id.
function Opponent.Find(id)
	for _, foe in ipairs(Opponent.LIST) do if foe.id == id then return foe end end
end

-- WHAT: The cards an opponent may use: every set of its armour type that has a person, in Bronze, collected or not.
-- WHY:  The opponent needs cards the player may not have. They are made for the match only, so they never become the
--       player's. Sets without a person would be cards without a painting.
function Opponent.Cards(sets, foe)
	local out = {}
	for _, s in ipairs(sets) do
		local person = ns.People.Of(s)
		if person and s.armor == foe.armor and #s.pieces >= ns.People.MIN_ITEMS then
			local card = ns.CardRules.Of(s.key, ns.Album.SetLevel(s), s.armor, "Bronze")
			card.set, card.person, card.edition = s, person, "Bronze"
			out[#out + 1] = card
		end
	end
	return out
end

-- WHAT: A card's worth for a hand: its four numbers added up, and with a zone what it can gain there: 4 for a low cost
--       where that gives +1 on every side, 3 for the armour type of two of the marked tiles.
-- WHY:  A suggested hand should suit the zone. 3 and not 4, because the card must first get to such a tile.
local function Worth(card, zone)
	local worth = card.sides[1] + card.sides[2] + card.sides[3] + card.sides[4]
	if zone and zone.rule == "low" and card.cost <= 2 then worth = worth + 4 end
	if zone and zone.armor == card.armor then worth = worth + 3 end
	return worth
end

-- WHAT: A hand of five different cards costing at most `budget`: the best of `tries` random ones, or nil when even the
--       five cheapest cost too much or there are fewer than five. `random(n)` gives 1 to n; `zone` (if any) counts in the worth.
-- WHY:  Few tries give a weaker and more varied hand, many a strong one. Each card leaves one point for every card still
--       to come, and a try that gets stuck is dropped.
function Opponent.Hand(cards, budget, tries, random, zone)
	local size = ns.CardMatch.HAND
	local best, most
	for _ = 1, tries do
		local pile, hand, left, worth = {}, {}, budget, 0
		for i, c in ipairs(cards) do pile[i] = c end
		while #pile > 0 and #hand < size do
			local c = table.remove(pile, random(#pile))
			if c.cost <= left - (size - 1 - #hand) then
				hand[#hand + 1], left, worth = c, left - c.cost, worth + Worth(c, zone)
			end
		end
		if #hand == size and (not most or worth > most) then best, most = hand, worth end
	end
	if best then return best end
	-- WHAT: The five cheapest. WHY: The only hand left to try when every random one got stuck.
	local pile, hand, cost = {}, {}, 0
	for i, c in ipairs(cards) do pile[i] = c end
	table.sort(pile, function(a, b)
		if a.cost ~= b.cost then return a.cost < b.cost end
		return a.set.key < b.set.key
	end)
	for i = 1, math.min(size, #pile) do hand[i] = pile[i]; cost = cost + pile[i].cost end
	return #hand == size and cost <= budget and hand or nil
end

-- WHAT: How far luck can lift a weaker move, in cards. WHY: An easy opponent must miss things. In trial matches a player who
--       thinks one answer ahead wins about 9 in 10 and one who only counts flips about half; at 2.5 the latter lost more
--       than they won.
local WAVER = 5

-- WHAT: An easy move for `side`: the card and tile that flip the most right now, with luck mixed in. Returns the hand
--       index and the tile, or nil when it isn't that side's turn. `random()` gives 0 to 1.
function Opponent.Move(m, side, random)
	if m.over or m.tie or m.turn ~= side then return nil end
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
