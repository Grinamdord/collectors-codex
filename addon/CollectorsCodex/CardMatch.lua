-- Collector's Codex: the rules of a card match (PRD-004 #57).
-- WHAT: The board, placing a card, flips, the armour rules, marked tiles, the score and a log. Works on plain tables: no
--       game calls, no frames, nothing saved.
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

-- ---------------------------------------------------------------------------------------------
-- Starting
-- ---------------------------------------------------------------------------------------------

-- WHAT: Three marked tiles, { [tile] = armour type }: two of `armor` and one of another type. `random(n)` gives 1 to n.
-- WHY:  The random numbers are passed in so that a test can fix them.
function Match.Tiles(armor, random)
	local free, tiles = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }, {}
	local other = random(3)
	if other >= armor then other = other + 1 end
	for _, a in ipairs({ armor, armor, other }) do tiles[table.remove(free, random(#free))] = a end
	return tiles
end

-- WHAT: A new match. `mine` and `theirs` are hands of five cards (from CardRules.Of), `first` is the side to start.
--       Side 1 is the player, side 2 the opponent. A placed card is { card, owner, held }.
function Match.New(mine, theirs, tiles, first)
	local m = { board = {}, tiles = tiles or {}, hands = { {}, {} }, turn = first, first = first, placed = 0, log = {} }
	for i = 1, Match.HAND do m.hands[1][i], m.hands[2][i] = mine[i], theirs[i] end
	return m
end

-- WHAT: A copy that can be played on without touching the match. WHY: Previews and the opponent try moves this way.
function Match.Copy(m)
	local c = { board = {}, tiles = m.tiles, hands = { {}, {} }, turn = m.turn, first = m.first, placed = m.placed, over = m.over, log = {} }
	for i = 1, 9 do
		local b = m.board[i]
		if b then c.board[i] = { card = b.card, owner = b.owner, held = b.held } end
	end
	for side = 1, 2 do for i, card in ipairs(m.hands[side]) do c.hands[side][i] = card end end
	return c
end

-- ---------------------------------------------------------------------------------------------
-- Numbers on the board
-- ---------------------------------------------------------------------------------------------

-- WHAT: What every side of `card` gains on `tile` for `side`: from the marked tile (+1, -1 or 0) and from Linked (+1 or
--       0). WHY: Two numbers, so the page can say where each comes from.
function Match.Effects(m, card, tile, side)
	local mark, linked = m.tiles[tile], 0
	local fromTile = not mark and 0 or mark == card.armor and 1 or -1
	if card.armor == MAIL then
		for _, n in ipairs(Match.NEAR[tile]) do
			local b = m.board[n[1]]
			if b and b.owner == side then linked = 1 end
		end
	end
	return fromTile, linked
end

-- WHAT: The number on side `s` of the card lying on `tile`, with everything that changes it now.
function Match.Value(m, tile, s)
	local b = m.board[tile]
	local fromTile, linked = Match.Effects(m, b.card, tile, b.owner)
	return b.card.sides[s] + fromTile + linked
end

-- WHAT: Why a card's numbers differ from the printed ones on `tile`: a list of lines, empty when they don't.
function Match.Reasons(m, card, tile, side)
	local fromTile, linked = Match.Effects(m, card, tile, side)
	local out, mark = {}, ns.SetCatalogue.ARMOR[m.tiles[tile] or 0]
	if fromTile > 0 then out[#out + 1] = "+1 on every side: it lies on a " .. mark .. " tile." end
	if fromTile < 0 then out[#out + 1] = "-1 on every side: it lies on a " .. mark .. " tile." end
	if linked > 0 then out[#out + 1] = "+1 on every side: Linked, next to a card on its side." end
	return out
end

-- ---------------------------------------------------------------------------------------------
-- Placing
-- ---------------------------------------------------------------------------------------------

-- WHAT: One step of flips: every card on the tiles `from` compares its touching sides with its enemy neighbours, and wins
--       with a higher number (`equal`: an equal one wins too). Returns the flipped tiles, and those that held.
-- WHY:  All comparisons are made before any card is flipped, so the order never matters. A plate card holds once a match,
--       also when two cards hit it in the same step.
local function Step(m, from, equal, side)
	local hit, flips, held = {}, {}, {}
	for _, tile in ipairs(from) do
		for _, n in ipairs(Match.NEAR[tile]) do
			local b = m.board[n[1]]
			if b and b.owner ~= side then
				local mine, theirs = Match.Value(m, tile, n[2]), Match.Value(m, n[1], n[3])
				if mine > theirs or (equal and mine == theirs) then hit[n[1]] = true end
			end
		end
	end
	for tile = 1, 9 do
		local b = hit[tile] and m.board[tile]
		if b and b.card.armor == PLATE and not b.held then
			b.held = true
			held[#held + 1] = tile
		elseif b then
			b.owner = side
			flips[#flips + 1] = tile
		end
	end
	return flips, held
end

-- WHAT: The side's cards: those it owns on the board and those in its hand. WHY: The one left in hand counts too.
function Match.Score(m, side)
	local n = #m.hands[side]
	for i = 1, 9 do if m.board[i] and m.board[i].owner == side then n = n + 1 end end
	return n
end

-- WHAT: Places card number `index` of the hand of `side` on `tile`. Returns what happened, { side, card, tile, flips,
--       chain, held }, which is also added to the log; or nil when the move isn't allowed. After the ninth card `over` is
--       the winning side, or 0 for a draw.
function Match.Place(m, side, index, tile)
	local card = m.hands[side][index]
	if m.over or m.turn ~= side or not card or m.board[tile] or not Match.NEAR[tile] then return nil end
	table.remove(m.hands[side], index)
	m.board[tile] = { card = card, owner = side }
	-- WHAT: Cunning: leather wins equal numbers, but only for the card just placed.
	local flips, held = Step(m, { tile }, card.armor == LEATHER, side)
	local chain = {}
	if card.armor == CLOTH and #flips > 0 then
		-- WHAT: Chain: the flipped cards strike once more, with a higher number only.
		local more
		chain, more = Step(m, flips, false, side)
		for _, t in ipairs(more) do held[#held + 1] = t end
	end
	m.placed, m.turn = m.placed + 1, 3 - side
	if m.placed == 9 then
		local mine, theirs = Match.Score(m, 1), Match.Score(m, 2)
		m.over = mine > theirs and 1 or theirs > mine and 2 or 0
	end
	local event = { side = side, card = card, tile = tile, flips = flips, chain = chain, held = held }
	m.log[#m.log + 1] = event
	return event
end

-- WHAT: What placing that card there would do, and the match as it would then be. Nothing changes.
function Match.Preview(m, side, index, tile)
	local copy = Match.Copy(m)
	return Match.Place(copy, side, index, tile), copy
end

-- WHAT: One log line: "You placed The Pig Herder: 2 flipped (1 by chain), 1 held". `who` places it, `name` is the card's.
function Match.LogText(event, who, name)
	local parts, n = {}, #event.flips + #event.chain
	if n > 0 then parts[1] = n .. " flipped" .. (#event.chain > 0 and " (" .. #event.chain .. " by chain)" or "") end
	if #event.held > 0 then parts[#parts + 1] = #event.held .. " held" end
	return who .. " placed " .. name .. (#parts > 0 and ": " .. table.concat(parts, ", ") or "")
end
