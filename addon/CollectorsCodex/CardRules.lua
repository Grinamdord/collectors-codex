-- Collector's Codex: the card game's numbers (PRD-004 #54, #63).
-- WHAT: What a set's card is worth: its cost, its four side numbers, the sides its edition raises, and its armour rule; and
--       the same for a character card, with its ability. No game calls and nothing saved.
-- WHY:  The Cards tab shows these and the match (#57) plays with them, so both must get them from one place. The same
--       set, level, armour type and edition give the same numbers on every client.
local _, ns = ...
local Rules = {}
ns.CardRules = Rules

-- WHAT: The four sides added up, before the edition, by cost (1 to 6).
-- WHY:  Fixed per cost, so a dearer card is always worth more. Rounding each side by itself made cost 2 no better than
--       cost 1 (owner, 2026-12-30).
Rules.TOTALS = { 15, 16, 18, 19, 21, 23 }

-- WHAT: How each armour type (1 cloth, 2 leather, 3 mail, 4 plate) shares its total over top, right, bottom, left.
-- WHY:  One strong side, two strong sides or none makes where a card lies matter. Whole numbers keep the sums exact.
Rules.SHAPES = { { 2, 1, 1, 1 }, { 3, 5, 3, 5 }, { 1, 1, 1, 1 }, { 1, 1, 2, 1 } }
local EVEN = { 1, 1, 1, 1 } -- WHAT: For a set without one armour type (rings, weapons). WHY: No type, so no strong side.

-- WHAT: How many sides each edition raises by 1. WHY: Every better edition must show on the card and never cost more.
Rules.RAISED = { Bronze = 0, Silver = 1, Gold = 2, Masterwork = 4 }

-- WHAT: The highest side number before the edition is added; the edition may pass it.
Rules.MAX = 10

-- WHAT: Each armour type's rule: name and what it does in a match.
Rules.TRAITS = {
	{ "Chain", "Cards it flips then try to flip the cards next to them." },
	{ "Cunning", "When placed, it also wins against equal numbers." },
	{ "Linked", "+1 to every side while next to another of your cards." },
	{ "Sturdy", "Shrugs off the first flip." },
}

-- WHAT: The special abilities of character cards: name and what it does in a match, by the word an entry in CardNpcs.lua uses.
--       What each one does is in CardMatch.lua. WHY: One list, so an unknown ability fails a test and doesn't reach a match.
Rules.ABILITIES = {
	candlelight = { "Candlelight", "Your cards next to this one get +1 to every side." },
	rampage = { "Rampage", "When placed, it also wins against equal numbers, and its flips chain." },
	rivals = { "Bitter Rivals", "+1 to every side for each enemy card next to it." },
	change = { "Spare Change", "+1 to every side for each empty tile next to it." },
	seasoning = { "Seasoning", "+2 to every side on a marked tile of any type." },
	closing = { "Closing Time", "+2 to every side once six cards are on the board." },
	hex = { "Hex", "Enemy cards next to this one get -1 to every side." },
	getsup = { "Gets Back Up", "Shrugs off the first flip." },
	seesthrough = { "Sees Through It", "When placed, enemy cards count only their printed numbers." },
	vengeance = { "Vengeance", "+2 to every side while the enemy has more cards on the board." },
	brotherhood = { "Brotherhood", "+1 to every side for each of your cards next to it." },
	bristles = { "Bristles", "+2 to every side while none of your cards is next to it." },
	mountain = { "Under the Mountain", "+3 to every side on the centre tile." },
	endurance = { "Endurance", "Shrugs off the first flip, then gets +1 to every side." },
	parts = { "Spare Parts", "+1 to every side for each different armour type on the board." },
	brew = { "Bitter Brew", "Enemy cards next to this one that cost 2 or more get -2 to every side." },
	restless = { "Restless Dead", "+1 to every side for every two cards on the board." },
	curse = { "Worgen Curse", "Its flips chain, and in the chain equal numbers win too." },
	blizzard = { "Blizzard", "All enemy cards on the board get -1 to every side." },
	misha = { "Misha", "+3 to every side while exactly one of your cards is next to it." },
	biggame = { "Big Game Hunter", "+2 to every side while next to an enemy card that costs 3 or more." },
	tax = { "Dock Tax", "Enemy cards on marked tiles get -2 to every side." },
	ambush = { "Ambush", "+2 to every side when placed." },
	arise = { "Arise!", "When placed, cards next to it that you placed come back to your side." },
	stormhammer = { "Stormhammer", "Its flips chain, and no card shrugs them off." },
	voodoo = { "Big Bad Voodoo", "Your cards next to this one shrug off their first flip." },
	longbow = { "Longbow", "+2 to every side on a corner tile." },
	souls = { "Jar of Souls", "+1 to every side for each card on the board that has changed sides." },
	elixir = { "Noggenfogger Elixir", "When placed, its highest number counts on every side." },
	jungle = { "King of the Jungle", "+2 to every side while no card on the board costs more." },
	blood = { "Blood Ritual", "+2 to every side for each of your cards next to it, but those get -1." },
	sandfury = { "Sandfury", "+1 to every side for every two enemy cards on the board." },
	guard = { "Highlord's Guard", "Your other cards in its row and column get +1 to every side." },
	elune = { "Elune's Light", "Your other cards on corner tiles get +2 to every side." },
	lightning = { "Chain Lightning", "+1 to every side when placed, and its flips chain." },
	forsaken = { "Forsaken", "Cards it flips get +2 to every side while they stay yours." },
	gadgets = { "Gadgets", "Your other cards on marked tiles get +2 to every side." },
	roots = { "Poisoned Roots", "Your cards next to it get +2 to every side, but it gets -1 for each." },
	whispers = { "Whispers at Court", "Enemy cards next to this one lose their ability." },
	cleave = { "Cleave", "+3 to every side while next to two or more enemy cards." },
	deadaim = { "Dead Aim", "When placed, equal numbers win too, and no card shrugs off its flips." },
	poison = { "Poison", "All cards next to this one, yours too, get -2 to every side." },
	turnback = { "Turn Back Time", "When placed, the last card the enemy flipped comes back to you." },
	redemption = { "Redemption", "Your other cards that the enemy placed get +2 to every side." },
	yeti = { "Wind-Up Yeti", "+1 to every side for each card placed after it, up to +3." },
	tyrant = { "Tyrant King", "+1 to every side for each card next to it, yours or not." },
	firewater = { "Firewater", "+3 to every side when placed, 1 less for each card placed after it." },
	summoner = { "Summoner", "+1 to every side for each of your cards that costs 3 or less, up to +3." },
	livingfire = { "Living Fire", "Enemy cards in its row and column get -1 to every side." },
	devourer = { "Devourer", "+1 to every side for each card it flips when placed, up to +3." },
	order = { "Emperor's Order", "Enemy cards on the board that cost 5 or 6 get -2 to every side." },
	portal = { "Shadow Portal", "Enemy cards on corner tiles get -2 to every side." },
}

-- WHAT: A card's cost: 1 point per 10 levels of the set, rounded up, from 1 to 6.
function Rules.Cost(level)
	return math.max(1, math.min(#Rules.TOTALS, math.ceil((level or 1) / 10)))
end

-- WHAT: Shares `total` over four sides by `shape`, turned one step when `turn` is 1. Points left after rounding down go to
--       the sides that lost most, and on a tie to the first one counting from side `first` (0 to 3).
-- WHY:  The sides always add up to exactly `total`, which rounding each side can't promise.
local function Share(total, shape, turn, first)
	local sum, left, sides, lost = 0, total, {}, {}
	for i = 1, 4 do sum = sum + shape[i] end
	for i = 1, 4 do
		local part = total * shape[(i - 1 + turn) % 4 + 1]
		sides[i] = math.floor(part / sum)
		lost[i] = part % sum
		left = left - sides[i]
	end
	for _ = 1, left do
		local best
		for n = 0, 3 do
			local i = (first + n) % 4 + 1
			if not best or lost[i] > lost[best] then best = i end
		end
		sides[best] = sides[best] + 1
		lost[best] = -1 -- WHAT: Served. WHY: No side gets two of the left-over points.
	end
	return sides
end

-- WHAT: A set's four numbers before its edition: { top, right, bottom, left }, adding up to its cost's total.
-- WHY:  The hash of the set's key picks the turn and moves up to two points from one side to another, so two sets of one
--       cost and armour type differ, but neither is worth more.
function Rules.Base(key, cost, armor)
	local h = ns.Grades.Hash("card|" .. key)
	-- WHAT: The next small number (0 to n - 1) out of the hash. WHY: Every choice uses its own part of the hash.
	local function Next(n)
		local v = math.floor(h % n)
		h = math.floor(h / n)
		return v
	end
	local shape = Rules.SHAPES[armor] or EVEN
	local sides = Share(Rules.TOTALS[cost], shape, Next(2), Next(4))
	for _ = 1, 2 do
		-- WHAT: Both sides may be the same one: nothing moves then. A side never falls below 1 or passes MAX this way.
		local from, to = Next(4) + 1, Next(4) + 1
		if from ~= to and sides[from] > 1 and sides[to] < Rules.MAX then
			sides[from], sides[to] = sides[from] - 1, sides[to] + 1
		end
	end
	return sides
end

-- WHAT: The numbers with the edition added, and which sides it raised ({ [side] = true }). The strongest sides are raised
--       first; equal ones in the order top, right, bottom, left. No edition raises nothing.
function Rules.Raise(base, edition)
	local order, sides, up = { 1, 2, 3, 4 }, {}, {}
	table.sort(order, function(a, b)
		if base[a] ~= base[b] then return base[a] > base[b] end
		return a < b
	end)
	for i = 1, 4 do sides[i] = base[i] end
	for n = 1, Rules.RAISED[edition] or 0 do
		local i = order[n]
		sides[i], up[i] = sides[i] + 1, true
	end
	return sides, up
end

-- WHAT: Everything a set's card is worth: { key, cost, sides, up, trait, armor }. `trait` is nil without an armour type.
-- WHY:  `key` tells cards apart everywhere: the set's key here, "npc:<id>" for a character card, which has no set.
function Rules.Of(key, level, armor, edition)
	local cost = Rules.Cost(level)
	local sides, up = Rules.Raise(Rules.Base(key, cost, armor), edition)
	return { key = key, cost = cost, sides = sides, up = up, trait = Rules.TRAITS[armor], armor = armor }
end

-- WHAT: What the character card of the opponent `id` is worth, from the `card` part of its entry: { key, char, cost, sides,
--       up, trait, ability }. No side is raised and there is no `armor`.
-- WHY:  The numbers are written in the entry, because no set stands behind them. `trait` is the ability's text, so it
--       shows where a set card has its armour rule.
function Rules.Character(id, c)
	return { key = "npc:" .. id, char = id, cost = c.cost, sides = c.sides, up = {}, trait = Rules.ABILITIES[c.ability], ability = c.ability }
end
