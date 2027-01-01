-- Collector's Codex: the rules of a card match (PRD-004 #57, #58, #61, #63).
-- WHAT: The board, placing a card, flips, the armour rules, abilities, marked tiles, zone rules, the score, sudden death, giving up and
--       a log; and a match as a plain table to save, and back. No game calls, no frames; the match page does the saving.
-- WHY:  The match page, the opponent and the tests all play by this one copy of the rules.
local _, ns = ...
local Match = {}
ns.CardMatch = Match

-- WHAT: Cards in a hand, and the armour types by number (as in SetCatalogue).
Match.HAND = 5
local CLOTH, LEATHER, MAIL, PLATE = 1, 2, 3, 4

-- WHAT: For each of the nine tiles (1 to 9, row by row) its neighbours: { tile, my side, their side }, with the sides as
--       in CardRules: 1 top, 2 right, 3 bottom, 4 left. WHY: Worked out once; the opponent asks it for every move it tries.
Match.NEAR = {}
for i = 1, 9 do
	local near, col = {}, (i - 1) % 3
	if i > 3 then near[#near + 1] = { i - 3, 1, 3 } end
	if col < 2 then near[#near + 1] = { i + 1, 2, 4 } end
	if i < 7 then near[#near + 1] = { i + 3, 3, 1 } end
	if col > 0 then near[#near + 1] = { i - 1, 4, 2 } end
	Match.NEAR[i] = near
end

-- WHAT: The boards: a real zone, the armour type of two of its marked tiles, its rule and the rule's text.
--       New ones go at the end: a saved match names its zone by number.
-- WHY:  One rule each makes every place play differently. The match page and the rules page print these texts, so what the
--       player reads is what is played. `short` names what raises a number, for the hover.
Match.ZONES = {
	{ name = "Elwynn Forest", armor = CLOTH, text = "No special rule." },
	{ name = "Westfall", armor = LEATHER, rule = "low", text = "Cards that cost 1 or 2 get +1 on every side.", short = "its low cost" },
	{ name = "The Barrens", armor = MAIL, rule = "corner", text = "Corner tiles give +1 on every side.", short = "the corner" },
	{ name = "Winterspring", armor = CLOTH, rule = "equal", text = "A card also wins against equal numbers when placed." },
	{ name = "Stranglethorn Vale", armor = LEATHER, rule = "chain", text = "Every flip chains, not only from cloth cards." },
	{ name = "Burning Steppes", armor = PLATE, rule = "centre", text = "The centre tile gives +2 on every side.", short = "the centre" },
	{ name = "Durotar", armor = LEATHER, text = "No special rule." },
	{ name = "Dun Morogh", armor = MAIL, rule = "corner", text = "Corner tiles give +1 on every side.", short = "the corner" },
	{ name = "Tirisfal Glades", armor = CLOTH, rule = "equal", text = "A card also wins against equal numbers when placed." },
	{ name = "Duskwood", armor = CLOTH, rule = "edge", text = "The four tiles between the corners give +1 on every side.", short = "the edge" },
	{ name = "Hillsbrad Foothills", armor = LEATHER, rule = "low", text = "Cards that cost 1 or 2 get +1 on every side.", short = "its low cost" },
	{ name = "Dustwallow Marsh", armor = MAIL, rule = "equal", text = "A card also wins against equal numbers when placed." },
	{ name = "Desolace", armor = MAIL, rule = "marks", text = "Marked tiles count double: +2 for their armour type, others -2." },
	{ name = "Feralas", armor = LEATHER, rule = "chain", text = "Every flip chains, not only from cloth cards." },
	{ name = "Tanaris", armor = PLATE, rule = "high", text = "Cards that cost 4 or more get +1 on every side.", short = "its high cost" },
	{ name = "The Hinterlands", armor = PLATE, rule = "edge", text = "The four tiles between the corners give +1 on every side.", short = "the edge" },
	{ name = "Teldrassil", armor = LEATHER, rule = "corner", text = "Corner tiles give +1 on every side.", short = "the corner" },
	{ name = "Western Plaguelands", armor = CLOTH, rule = "row", text = "The middle row gives +1 on every side.", short = "the middle row" },
	{ name = "Eastern Plaguelands", armor = PLATE, rule = "risen", text = "A card that has changed sides gets +1 on every side.", short = "having changed sides" },
}

-- WHAT: How many times a 5-5 is played on. WHY: PRD-004: two, so a match always ends.
Match.REPLAYS = 2

-- ---------------------------------------------------------------------------------------------
-- Starting
-- ---------------------------------------------------------------------------------------------

-- WHAT: What the cards of a hand cost together.
function Match.HandCost(hand)
	local cost = 0
	for _, c in ipairs(hand) do cost = cost + c.cost end
	return cost
end

-- WHAT: How many more cards are needed to fill a hand from `cards`; 0 or less when there are enough.
-- WHY:  Of the character cards only one counts, as a hand can't hold two.
function Match.Missing(cards)
	local sets, char = 0, 0
	for _, c in ipairs(cards) do if c.char then char = 1 else sets = sets + 1 end end
	return Match.HAND - sets - char
end

-- WHAT: Whether a hand may be played: true, or nil and the reason. It needs five different cards within the budget, and at
--       most one of them a character card.
-- WHY:  The hand page greys out its button by this, and starting a match asks again, so no other way in can skip it.
function Match.CheckHand(hand, budget)
	if #hand ~= Match.HAND then return nil, "A hand is " .. Match.HAND .. " cards; this one has " .. #hand .. "." end
	local seen, char = {}, false
	for _, c in ipairs(hand) do
		if seen[c.key] then return nil, "The same card is in this hand twice." end
		if c.char and char then return nil, "A hand has room for one character card." end
		seen[c.key], char = true, char or c.char ~= nil
	end
	local cost = Match.HandCost(hand)
	if cost > budget then return nil, "This hand costs " .. cost .. " points; " .. budget .. " is the most." end
	return true
end

-- WHAT: Three marked tiles, { [tile] = armour type }: two of `armor` and one of another type. `random(n)` gives 1 to n.
-- WHY:  The random numbers are passed in so that a test can fix them.
function Match.Tiles(armor, random)
	local free, tiles = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }, {}
	local other = random(3)
	if other >= armor then other = other + 1 end
	for _, a in ipairs({ armor, armor, other }) do tiles[table.remove(free, random(#free))] = a end
	return tiles
end

-- WHAT: A new match. `mine` and `theirs` are hands of five cards (from CardRules.Of), `first` is the side to start, `zone`
--       one of ZONES (none: no zone rule). Side 1 is the player, side 2 the opponent. A placed card is { card, owner, held, from, at, gift, ate },
--       where `from` is the side that placed it, `at` how many cards lay on the board then (itself too), `gift` that Forsaken
--       flipped it, and `ate` how many cards Devourer flipped.
-- WHY:  `cost` keeps what each hand cost at the start: it settles a match that stays level, when cards have changed sides.
--       `start` keeps the hands and the first side as they were, for Match.Save.
function Match.New(mine, theirs, tiles, first, zone)
	local m = { board = {}, tiles = tiles or {}, zone = zone, hands = { {}, {} }, cost = { Match.HandCost(mine), Match.HandCost(theirs) }, turn = first, first = first, placed = 0, replays = 0, lost = {}, log = {}, start = { {}, {}, first = first } }
	for i = 1, Match.HAND do
		m.hands[1][i], m.hands[2][i] = mine[i], theirs[i]
		m.start[1][i], m.start[2][i] = mine[i], theirs[i]
	end
	return m
end

-- WHAT: A copy that can be played on without touching the match. WHY: Previews and the opponent try moves this way.
function Match.Copy(m)
	local c = { board = {}, tiles = m.tiles, zone = m.zone, hands = { {}, {} }, cost = m.cost, turn = m.turn, first = m.first,
		placed = m.placed, replays = m.replays, wide = m.wide, hush = m.hush, lost = { m.lost[1], m.lost[2] }, tie = m.tie, over = m.over, cheap = m.cheap, log = {} }
	for i = 1, 9 do
		local b = m.board[i]
		if b then c.board[i] = { card = b.card, owner = b.owner, from = b.from, held = b.held, at = b.at, gift = b.gift, ate = b.ate } end
	end
	for side = 1, 2 do for i, card in ipairs(m.hands[side]) do c.hands[side][i] = card end end
	return c
end

-- ---------------------------------------------------------------------------------------------
-- Numbers on the board
-- ---------------------------------------------------------------------------------------------

-- WHAT: How much a marked tile adds or takes: 1, or 2 in Desolace. WHY: The page prints it on the tile too.
function Match.MarkWorth(m) return m.zone and m.zone.rule == "marks" and 2 or 1 end

-- WHAT: What the match's zone rule adds on `tile` whatever lies there: +1 on a corner, between two corners or in the middle row, or +2 in the centre, else 0.
-- WHY:  Apart from the card, so the page can mark the empty tile too.
function Match.TileBonus(m, tile)
	local rule = m.zone and m.zone.rule
	-- WHAT: The corners are 1, 3, 7 and 9: the odd tiles without the centre.
	if rule == "corner" and tile ~= 5 and tile % 2 == 1 then return 1 end
	-- WHAT: The tiles between them are the even ones.
	if rule == "edge" and tile % 2 == 0 then return 1 end
	if rule == "row" and tile >= 4 and tile <= 6 then return 1 end
	if rule == "centre" and tile == 5 then return 2 end
	return 0
end

-- WHAT: What `zone` adds to every side of `card` for its cost: 1 for a low cost (1 or 2) or a high one (4 or more) where that
--       is the rule, else 0. No zone: 0.
-- WHY:  The match counts it and a suggested hand is chosen by it (CardOpponent.lua), so both must use the same rule (#73).
function Match.CostBonus(zone, card)
	local rule = zone and zone.rule
	return (rule == "low" and card.cost <= 2 or rule == "high" and card.cost >= 4) and 1 or 0
end

-- WHAT: How many cards lie on the board, and how many of them `side` owns. WHY: Not `placed`, which counts a card only after its flips.
local function Count(m, side)
	local n, own = 0, 0
	for i = 1, 9 do
		local b = m.board[i]
		if b then
			n = n + 1
			if b.owner == side then own = own + 1 end
		end
	end
	return n, own
end

-- WHAT: How many different armour types lie on the board, whoever owns them. WHY: For Spare Parts. Character cards have none.
local function Types(m)
	local seen, n = {}, 0
	for i = 1, 9 do
		local armor = m.board[i] and m.board[i].card.armor
		if armor and not seen[armor] then seen[armor], n = true, n + 1 end
	end
	return n
end

-- WHAT: How many cards were placed after the one on `tile`, 0 for an empty tile. WHY: For Wind-Up Yeti and Firewater. A card being
--       placed counts at once, as it already lies there when the numbers are compared.
local function After(m, tile) return m.board[tile] and Count(m) - (m.board[tile].at or Count(m)) or 0 end

-- WHAT: Whether an enemy's Whispers at Court lies next to `tile`, for a card of `side`, and the ability that the card on `tile` has now: nil when it was silenced.
-- WHY:  Every ability is asked for through these, so a silenced one does nothing anywhere. Whispers itself can't be silenced, or
--       two of them side by side would have no answer. `hush` is set once such a card was placed, as this runs for every number.
local function Silenced(m, tile, side)
	if not m.hush then return false end
	for _, n in ipairs(Match.NEAR[tile]) do
		local b = m.board[n[1]]
		if b and b.owner ~= side and b.card.ability == "whispers" then return true end
	end
	return false
end
local function Active(m, tile)
	local b = m.board[tile]
	if b.card.ability ~= "whispers" and Silenced(m, tile, b.owner) then return nil end
	return b.card.ability
end

-- WHAT: The abilities that depend on the whole board or on the card itself: what each adds, from the match, the tile, the
--       side, `friends` and `foes`, the numbers of that side's and of enemy cards next to it, and the card.
-- WHY:  A table, so a new ability is one entry. Those that look at each neighbour are in Match.Effects.
local BOARD = {
	seasoning = function(m, tile) return m.tiles[tile] and 2 or 0 end,
	closing = function(m) return Count(m) >= 6 and 2 or 0 end,
	vengeance = function(m, _, side) local n, own = Count(m, side); return n - own > own and 2 or 0 end,
	brotherhood = function(_, _, _, friends) return friends end,
	bristles = function(_, _, _, friends) return friends == 0 and 2 or 0 end,
	mountain = function(_, tile) return tile == 5 and 3 or 0 end,
	endurance = function(m, tile) return m.board[tile] and m.board[tile].held and 1 or 0 end,
	parts = Types,
	restless = function(m) return math.floor(Count(m) / 2) end,
	misha = function(_, _, _, friends) return friends == 1 and 3 or 0 end,
	longbow = function(_, tile) return tile ~= 5 and tile % 2 == 1 and 2 or 0 end,
	souls = function(m)
		local n = 0
		for i = 1, 9 do local b = m.board[i]; if b and b.from and b.from ~= b.owner then n = n + 1 end end
		return n
	end,
	jungle = function(m, _, _, _, card)
		for i = 1, 9 do if m.board[i] and m.board[i].card.cost > card.cost then return 0 end end
		return 2
	end,
	blood = function(_, _, _, friends) return friends * 2 end,
	sandfury = function(m, _, side) local n, own = Count(m, side); return math.floor((n - own) / 2) end,
	roots = function(_, _, _, friends) return -friends end,
	cleave = function(_, _, _, _, _, foes) return foes >= 2 and 3 or 0 end,
	tyrant = function(_, _, _, friends, _, foes) return friends + foes end,
	yeti = function(m, tile) return math.min(3, After(m, tile)) end,
	firewater = function(m, tile) return math.max(0, 3 - After(m, tile)) end,
	devourer = function(m, tile) return m.board[tile] and m.board[tile].ate or 0 end,
	summoner = function(m, _, side)
		local n = 0
		for i = 1, 9 do local b = m.board[i]; if b and b.owner == side and b.card.cost <= 3 then n = n + 1 end end
		return math.min(3, n)
	end,
}

-- WHAT: The abilities that reach cards further away. WHY: Looking at all nine tiles for every number would slow a hard
--       opponent's search, so `m.wide` turns it on only once such a card has been placed.
local WIDE = { blizzard = true, tax = true, guard = true, elune = true, gadgets = true, redemption = true, livingfire = true, order = true, portal = true }

-- WHAT: Whether two tiles share a row or a column.
local function InLine(a, b) return (a - 1) % 3 == (b - 1) % 3 or math.floor((a - 1) / 3) == math.floor((b - 1) / 3) end

-- WHAT: What every side of `card` gains on `tile` for `side`: from the marked tile (+1, -1 or 0), from Linked (+1 or 0),
--       from the zone's rule (0 to 2), from other cards' abilities that
--       raise it (Candlelight, Highlord's Guard, Elune's Light, Gadgets, Poisoned Roots, Redemption, Forsaken), from its own
--       ability (Bitter Rivals, Spare Change, Big Game Hunter and those in BOARD; only Poisoned Roots takes), and from other cards' abilities that
--       lower it (Hex, Bitter Brew, Blood Ritual, Blizzard, Dock Tax, Poison, Living Fire, Emperor's Order, Shadow Portal). `parts`, if given, gets what each of those gave or took, by ability.
-- WHY:  Six numbers, so the page can say where each comes from. Marked tiles are about armour, so they leave a character
--       card alone. Candlelight works for whoever owns that card now.
function Match.Effects(m, card, tile, side, parts)
	local mark, linked, lit, own, lowered, friends, foes = m.tiles[tile], 0, 0, 0, 0, 0, 0
	local function Lower(ability, by)
		lowered = lowered - by
		if parts then parts[ability] = (parts[ability] or 0) - by end
	end
	local function Raise(name, by)
		lit = lit + by
		if parts then parts[name] = (parts[name] or 0) + by end
	end
	local ability = not Silenced(m, tile, side) and card.ability or nil
	local placed = m.board[tile]
	local fromTile = (not mark or card.char) and 0 or (mark == card.armor and 1 or -1) * Match.MarkWorth(m)
	for _, n in ipairs(Match.NEAR[tile]) do
		local b = m.board[n[1]]
		local other = b and Active(m, n[1])
		if other == "poison" then Lower("poison", 2) end
		if b and b.owner == side then
			friends = friends + 1
			if card.armor == MAIL then linked = 1 end
			if other == "candlelight" then Raise("candlelight", 1) end
			if other == "roots" then Raise("roots", 2) end
			if other == "blood" then Lower("blood", 1) end
		elseif b then
			foes = foes + 1
			if ability == "rivals" then own = own + 1 end
			if ability == "biggame" and b.card.cost >= 3 then own = 2 end
			if other == "hex" then Lower("hex", 1) end
			if other == "brew" and card.cost >= 2 then Lower("brew", 2) end
		elseif ability == "change" then
			own = own + 1
		end
	end
	if BOARD[ability] then own = BOARD[ability](m, tile, side, friends, card, foes) end
	if placed and placed.gift then Raise("forsaken", 2) end
	-- WHAT: Whether the card lying here was placed by the other side.
	local turned = placed and placed.from and placed.from ~= side
	if m.wide then
		local corner = tile ~= 5 and tile % 2 == 1
		for i = 1, 9 do
			local b = m.board[i]
			local far = b and i ~= tile and WIDE[b.card.ability] and Active(m, i)
			if far and b.owner == side then
				if far == "guard" and InLine(i, tile) then Raise("guard", 1) end
				if far == "elune" and corner then Raise("elune", 2) end
				if far == "gadgets" and mark then Raise("gadgets", 2) end
				if far == "redemption" and turned then Raise("redemption", 2) end
			elseif far then
				if far == "blizzard" then Lower("blizzard", 1) end
				if far == "tax" and mark then Lower("tax", 2) end
				if far == "livingfire" and InLine(i, tile) then Lower("livingfire", 1) end
				if far == "order" and card.cost >= 5 then Lower("order", 2) end
				if far == "portal" and corner then Lower("portal", 2) end
			end
		end
	end
	local zoned = Match.TileBonus(m, tile) + Match.CostBonus(m.zone, card)
	if turned and m.zone and m.zone.rule == "risen" then zoned = zoned + 1 end
	return fromTile, linked, zoned, lit, own, lowered
end

-- WHAT: All of that added up: what the board adds to every side of the card now.
function Match.Plus(m, card, tile, side)
	local fromTile, linked, zoned, lit, own, lowered = Match.Effects(m, card, tile, side)
	return fromTile + linked + zoned + lit + own + lowered
end

-- WHAT: The number on side `s` of the card lying on `tile`, with everything that changes it now.
function Match.Value(m, tile, s)
	local b = m.board[tile]
	return b.card.sides[s] + Match.Plus(m, b.card, tile, b.owner)
end

-- WHAT: The abilities that raise and those that lower other cards, in the order the reasons name them.
local RAISES = { "candlelight", "guard", "elune", "gadgets", "roots", "redemption", "forsaken" }
local LOWERS = { "hex", "brew", "blood", "blizzard", "tax", "poison", "livingfire", "order", "portal" }

-- WHAT: Why a card's numbers differ from the printed ones on `tile`: a list like "-1 for the Mail tile", empty when they
--       don't. WHY: Short parts, because up to four can apply at once and the page has room for two lines.
function Match.Reasons(m, card, tile, side)
	local parts = {}
	local fromTile, linked, zoned, _, own = Match.Effects(m, card, tile, side, parts)
	local out, mark = {}, ns.SetCatalogue.ARMOR[m.tiles[tile] or 0]
	if fromTile ~= 0 then out[#out + 1] = (fromTile > 0 and "+" or "") .. fromTile .. " for the " .. mark .. " tile" end
	if linked > 0 then out[#out + 1] = "+1 for Linked" end
	if zoned > 0 then out[#out + 1] = "+" .. zoned .. " for " .. m.zone.short end
	for _, ability in ipairs(RAISES) do
		if parts[ability] then out[#out + 1] = "+" .. parts[ability] .. " for " .. ns.CardRules.ABILITIES[ability][1] end
	end
	if own ~= 0 then out[#out + 1] = (own > 0 and "+" or "") .. own .. " for " .. card.trait[1] end
	for _, ability in ipairs(LOWERS) do
		if parts[ability] then out[#out + 1] = parts[ability] .. " for " .. ns.CardRules.ABILITIES[ability][1] end
	end
	return out
end

-- ---------------------------------------------------------------------------------------------
-- Placing
-- ---------------------------------------------------------------------------------------------

-- WHAT: The abilities that hold the first flip, as plate does.
local HOLDS = { getsup = true, endurance = true }

-- WHAT: What an ability changes for the card just placed: `equal` (an equal number wins), `printed` (the enemy's numbers count
--       as printed), `sure` (nothing holds), `bonus` (added to its sides), `top` (its highest number counts on every side), and
--       `chain`, the same for its flipped cards, which then strike too. Nothing in it means no change.
-- WHY:  A table, so an ability of this kind is one entry.
local PLAIN = {}
local STRIKES = {
	rampage = { equal = true, chain = PLAIN },
	seesthrough = { printed = true },
	curse = { chain = { equal = true } },
	ambush = { bonus = 2 },
	stormhammer = { sure = true, chain = { sure = true } },
	elixir = { top = true },
	lightning = { bonus = 1, chain = PLAIN },
	deadaim = { equal = true, sure = true },
}

-- WHAT: Whether the card on `tile` shrugs off a flip now: it can, or a friendly Big Bad Voodoo lies next to it, and it hasn't yet.
local function Holds(m, tile)
	local b = m.board[tile]
	if b.held then return false end
	if b.card.armor == PLATE or HOLDS[Active(m, tile)] then return true end
	for _, n in ipairs(Match.NEAR[tile]) do
		local o = m.board[n[1]]
		if o and o.owner == b.owner and Active(m, n[1]) == "voodoo" then return true end
	end
	return false
end

-- WHAT: One step of flips: every card on the tiles `from` compares its touching sides with its enemy neighbours, and wins
--       with a higher number (`equal`: an equal one wins too). `strike` is what the placed card's ability changes, from STRIKES.
--       Returns the flipped tiles, and those that held.
-- WHY:  All comparisons are made before any card is flipped, so the order never matters. A plate card, one with Gets Back Up or Endurance, or one beside a friendly Big Bad Voodoo, holds once a match,
--       also when two cards hit it in the same step.
local function Step(m, from, equal, side, strike)
	local hit, flips, held = {}, {}, {}
	for _, tile in ipairs(from) do
		for _, n in ipairs(Match.NEAR[tile]) do
			local b = m.board[n[1]]
			if b and b.owner ~= side then
				local card = m.board[tile].card
				local sides = card.sides
				local mine = strike.top and math.max(sides[1], sides[2], sides[3], sides[4]) + Match.Plus(m, card, tile, side) or Match.Value(m, tile, n[2])
				mine = mine + (strike.bonus or 0)
				local theirs = strike.printed and b.card.sides[n[3]] or Match.Value(m, n[1], n[3])
				if mine > theirs or (equal and mine == theirs) then hit[n[1]] = true end
			end
		end
	end
	-- WHAT: First who holds, then the flips. WHY: A flipped Big Bad Voodoo still covers the cards hit in the same step.
	for tile = 1, 9 do
		if hit[tile] then
			local list = not strike.sure and Holds(m, tile) and held or flips
			list[#list + 1] = tile
		end
	end
	for _, tile in ipairs(held) do m.board[tile].held = true end
	-- WHAT: A flipped card loses Forsaken's gift. WHY: It lasts only while the card stays on that side.
	for _, tile in ipairs(flips) do m.board[tile].owner, m.board[tile].gift = side, nil end
	return flips, held
end

-- WHAT: The side's cards: those it owns on the board and those in its hand. WHY: The one left in hand counts too.
function Match.Score(m, side)
	local n = #m.hands[side]
	for i = 1, 9 do if m.board[i] and m.board[i].owner == side then n = n + 1 end end
	return n
end

-- WHAT: Ends a full board: the side with more cards wins. At 5-5 the match is a `tie` waiting for Replay, and after the last
--       replay the hand that cost less at the start wins (`cheap`), or nobody when both cost the same.
local function Finish(m)
	local mine, theirs = Match.Score(m, 1), Match.Score(m, 2)
	if mine ~= theirs then m.over = mine > theirs and 1 or 2; return end
	if m.replays < Match.REPLAYS then m.tie = true; return end
	m.over = m.cost[1] < m.cost[2] and 1 or m.cost[2] < m.cost[1] and 2 or 0
	m.cheap = m.over ~= 0
end

-- WHAT: Sudden death: the board is cleared, each side holds the five cards it owns, and the other side starts. The zone and
--       the marked tiles stay. Returns true, or nil when the match isn't waiting for it.
-- WHY:  At 5-5 each side always owns five, so both have a full hand again. A plate card can hold once more on the new board.
function Match.Replay(m)
	if not m.tie then return nil end
	for i = 1, 9 do
		local b = m.board[i]
		table.insert(m.hands[b.owner], b.card)
	end
	m.first = 3 - m.first
	m.lost = {}
	m.board, m.placed, m.turn, m.tie, m.replays = {}, 0, m.first, nil, m.replays + 1
	m.log[#m.log + 1] = { sudden = m.replays }
	return true
end

-- WHAT: `side` gives up: the other side wins. Returns true, or nil when the match is over already.
function Match.GiveUp(m, side)
	if m.over then return nil end
	m.over, m.tie, m.gaveUp = 3 - side, nil, true
	return true
end

-- WHAT: Places card number `index` of the hand of `side` on `tile`. Returns what happened, { side, card, index, tile, flips,
--       chain, held }, which is also added to the log; or nil when the move isn't allowed. After the ninth card `over` is
--       the winning side or 0 for a draw, or `tie` is set (see Finish).
function Match.Place(m, side, index, tile)
	local card = m.hands[side][index]
	if m.over or m.tie or m.turn ~= side or not card or m.board[tile] or not Match.NEAR[tile] then return nil end
	table.remove(m.hands[side], index)
	m.board[tile] = { card = card, owner = side, from = side, at = Count(m) + 1 }
	m.wide = m.wide or WIDE[card.ability]
	m.hush = m.hush or card.ability == "whispers"
	local ability = Active(m, tile)
	-- WHAT: Arise!: the side's own cards next to it come back before the numbers are compared. They count as flips, but strike nobody.
	local back = {}
	if ability == "arise" then
		for _, n in ipairs(Match.NEAR[tile]) do
			local b = m.board[n[1]]
			if b and b.owner ~= side and b.from == side then b.owner, b.gift = side, nil; back[#back + 1] = n[1] end
		end
	end
	-- WHAT: Turn Back Time: the last card this side lost, if the enemy still has it, comes back the same way.
	local last = ability == "turnback" and m.lost[side]
	if last and m.board[last].owner ~= side then m.board[last].owner, m.board[last].gift = side, nil; back[1] = last end
	local rule = m.zone and m.zone.rule
	local strike = STRIKES[ability] or PLAIN
	-- WHAT: Cunning: leather wins equal numbers, and in Winterspring every card, but only the card just placed.
	local flips, held = Step(m, { tile }, card.armor == LEATHER or strike.equal or rule == "equal", side, strike)
	if ability == "forsaken" then for _, t in ipairs(flips) do m.board[t].gift = true end end
	if ability == "devourer" then m.board[tile].ate = math.min(3, #flips) end
	local chain = {}
	local follow = strike.chain or (card.armor == CLOTH or rule == "chain") and PLAIN
	if follow and #flips > 0 then
		-- WHAT: Chain (cloth, some abilities, and in Stranglethorn Vale every card): the flipped cards strike once more,
		--       with a higher number only unless the ability says otherwise.
		local more
		chain, more = Step(m, flips, follow.equal, side, follow)
		for _, t in ipairs(more) do held[#held + 1] = t end
	end
	-- WHAT: The last card the other side lost: of several flipped together, the one that costs most.
	local lost
	for _, t in ipairs(#chain > 0 and chain or flips) do
		if not lost or m.board[t].card.cost > m.board[lost].card.cost then lost = t end
	end
	if lost then m.lost[3 - side] = lost end
	for _, t in ipairs(back) do flips[#flips + 1] = t end
	m.placed, m.turn = m.placed + 1, 3 - side
	if m.placed == 9 then Finish(m) end
	local event = { side = side, card = card, index = index, tile = tile, flips = flips, chain = chain, held = held }
	m.log[#m.log + 1] = event
	return event
end

-- WHAT: What placing that card there would do, and the match as it would then be. Nothing changes.
function Match.Preview(m, side, index, tile)
	local copy = Match.Copy(m)
	return Match.Place(copy, side, index, tile), copy
end

-- ---------------------------------------------------------------------------------------------
-- Saving
-- ---------------------------------------------------------------------------------------------

-- WHAT: The match as a plain table: the zone's number, the marked tiles, the first side, both starting hands as
--       { key, edition, grade } and every move as { hand index, tile }.
-- WHY:  The start and the moves are enough to play the match again by the rules, so the board can't be saved wrong. A card is
--       kept as its key (ADR-029), with the edition it had, so its numbers don't change during a match.
function Match.Save(m)
	local out = { first = m.start.first, replays = m.replays, tiles = {}, hands = { {}, {} }, moves = {} }
	for i, z in ipairs(Match.ZONES) do if z == m.zone then out.zone = i end end
	for tile, armor in pairs(m.tiles) do out.tiles[tile] = armor end
	for side = 1, 2 do
		for i, c in ipairs(m.start[side]) do out.hands[side][i] = { key = c.key, edition = c.edition, grade = c.grade } end
	end
	for _, e in ipairs(m.log) do if e.tile then out.moves[#out.moves + 1] = { e.index, e.tile } end end
	return out
end

-- WHAT: True for a whole number from `low` to `high`. WHY: Saved data can hold anything, also text or nothing.
local function Whole(x, low, high) return type(x) == "number" and x >= low and x <= high and x % 1 == 0 end

-- WHAT: The saved hand as cards, or nil when it isn't five different known ones with at most one character card. `cardOf(key, edition, grade)` makes a card.
local function LoadHand(saved, cardOf)
	if type(saved) ~= "table" then return nil end
	local hand, seen, char = {}, {}, false
	for i = 1, Match.HAND do
		local s = saved[i]
		if type(s) ~= "table" or type(s.key) ~= "string" or seen[s.key] then return nil end
		seen[s.key] = true
		hand[i] = cardOf(s.key, s.edition, s.grade)
		if not hand[i] or (hand[i].char and char) then return nil end
		char = char or hand[i].char ~= nil
	end
	return hand
end

-- WHAT: The match a saved table describes, or nil when anything in it is wrong.
-- WHY:  The moves go through Match.Place, so a damaged save shows as a move that isn't allowed. A finished match is never
--       saved, so one that ends here is damaged too.
function Match.Load(data, cardOf)
	if type(data) ~= "table" or type(data.tiles) ~= "table" or type(data.hands) ~= "table" or type(data.moves) ~= "table" then return nil end
	if not Whole(data.first, 1, 2) or not Whole(data.zone, 1, #Match.ZONES) then return nil end
	local tiles = {}
	for tile, armor in pairs(data.tiles) do
		if not Whole(tile, 1, 9) or not Whole(armor, CLOTH, PLATE) then return nil end
		tiles[tile] = armor
	end
	local mine, theirs = LoadHand(data.hands[1], cardOf), LoadHand(data.hands[2], cardOf)
	if not mine or not theirs then return nil end
	local m = Match.New(mine, theirs, tiles, data.first, Match.ZONES[data.zone])
	for _, move in ipairs(data.moves) do
		-- WHAT: A move after a 5-5 means that sudden death had begun.
		if m.tie then Match.Replay(m) end
		if type(move) ~= "table" or not Whole(move[1], 1, Match.HAND) or not Whole(move[2], 1, 9) or not Match.Place(m, m.turn, move[1], move[2]) then return nil end
	end
	-- WHAT: Sudden death that had begun without a move yet.
	if m.tie and data.replays == m.replays + 1 then Match.Replay(m) end
	if m.over or data.replays ~= m.replays then return nil end
	return m
end

-- WHAT: One log line: "You placed The Pig Herder: 2 flipped (1 by chain), 1 held", or that sudden death began. `who` places
--       it, `name` is the card's.
function Match.LogText(event, who, name)
	if event.sudden then return "5-5: sudden death " .. event.sudden .. " of " .. Match.REPLAYS end
	local parts, n = {}, #event.flips + #event.chain
	if n > 0 then parts[1] = n .. " flipped" .. (#event.chain > 0 and " (" .. #event.chain .. " by chain)" or "") end
	if #event.held > 0 then parts[#parts + 1] = #event.held .. " held" end
	return who .. " placed " .. name .. (#parts > 0 and ": " .. table.concat(parts, ", ") or "")
end
