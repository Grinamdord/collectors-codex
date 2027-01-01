-- Collector's Codex: the match page (PRD-004 #57 to #63).
-- WHAT: Both hands, the board, the zone and its rule, the score and the log at the left; at the right the
--       whole card pointed at, with its numbers now and why they differ. Holds no rules: it shows a match (CardMatch) and passes moves on. A page without a tab,
--       opened from the hand page (CardHand.lua).
-- WHY:  PRD-004: the match is played inside the Codex window. The match is saved after every move and the page closes when
--       combat starts, so neither a reload nor a mob costs the player a match.
local _, ns = ...

-- WHAT: Nothing here on Retail. WHY: No Cards tab there, so nothing could open this page.
if ns.Game.IsRetail() then return end

local Table = {}
ns.CardTable = Table

-- WHAT: Seconds before the opponent's card lands. WHY: An instant answer is hard to follow.
Table.WAIT = 1.2

-- WHAT: Milliseconds of thinking per frame. WHY: Half the set build's share (ADR-024): this runs in the middle of play, on
--       every turn, and has the whole WAIT to hide in.
Table.THINK_MS = 4

local MINE, THEIRS = { 0.2, 0.5, 1 }, { 0.95, 0.25, 0.2 }
local PALE, GOLD, RED, GREEN = { 1, 1, 1 }, { 1, 0.85, 0.2 }, { 1, 0.4, 0.35 }, { 0.77, 1, 0.85 }
local DARK = { 0.25, 0.23, 0.2 }
-- WHAT: The colours the hand page uses too.
Table.MINE, Table.GOLD, Table.DARK = MINE, GOLD, DARK

-- WHAT: The match on the page, the opponent, the hand card picked (its number), the tile pointed at, and whether the page is
--       asking if the player really gives up.
local match, foe, picked, over, asking

-- WHAT: The opponent's turn being worked on, { match, started, waited, index, tile }, or nil. Setting it to nil stops the
--       search and the card it would have placed: every step checks that its own turn is still this one.
local thinking

-- ---------------------------------------------------------------------------------------------
-- Starting a match (no frames)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The player's cards, as the Cards tab has them, and all sets. While the sets aren't ready both
--       are empty and the third value says why. WHY: The hand page chooses from the same cards.
function Table.MyCards()
	local cat, why = ns.Album.Data(true)
	if not cat then return {}, {}, why or "Your sets aren't ready yet." end
	return ns.Cards.Mine(cat), cat.sets
end

-- WHAT: The next match against `foe` before it starts: { foe, zone, tiles }. The zone is the opponent's own.
-- WHY:  The player sees the zone and its marked tiles before choosing a hand.
function Table.Setup(foe)
	local zone = ns.CardOpponent.Zone(foe)
	return { foe = foe, zone = zone, tiles = ns.CardMatch.Tiles(zone.armor, math.random) }
end

-- WHAT: The saved wins and losses against `foe`, { won, lost }, made when missing or damaged.
local function Record(foe)
	local s = ns.Cards.Settings()
	if type(s.results) ~= "table" then s.results = {} end
	local r = s.results[foe.id]
	if type(r) ~= "table" then r = {}; s.results[foe.id] = r end
	for _, k in ipairs({ "won", "lost" }) do if type(r[k]) ~= "number" then r[k] = 0 end end
	return r
end

-- WHAT: "3 won, 1 lost" against `foe`. WHY: PRD story 49: see who is still to be beaten.
function Table.RecordText(foe)
	if foe.practice then return "Practice: nothing is counted" end
	local r = Record(foe)
	return r.won .. " won, " .. r.lost .. " lost"
end

-- WHAT: Whether the player has ever beaten `foe` at cards. WHY: A famous opponent plays only after a win against another
--       (#65). Only reads, as asking about opponents nobody has met must not add them to the saved data.
function Table.Beaten(foe)
	local all = ns.Cards.Settings().results
	local r = type(all) == "table" and all[foe.id]
	return type(r) == "table" and type(r.won) == "number" and r.won > 0
end

-- WHAT: Saves the match as it stands. When it has just ended, the save is removed and the result counted; a draw is neither.
--       The first win gives the opponent's character card, kept as `prize` for the page to show.
-- WHY:  Called after every change, so a reload at any moment loses nothing. `counted` keeps one match from counting twice.
local function Keep()
	local s = ns.Cards.Settings()
	if not match.over then
		s.match = ns.CardMatch.Save(match)
		s.match.foe = foe.id
		return
	end
	s.match = nil
	if match.counted then return end
	match.counted = true
	-- WHAT: A practice match leaves nothing behind. WHY: It may never give a card or count as a win that opens a famous opponent.
	if foe.practice then return end
	local r, k = Record(foe), match.over == 1 and "won" or match.over == 2 and "lost"
	if k then r[k] = r[k] + 1 end
	-- WHAT: Lets go of the tile pointed at. WHY: Draw shows the prize only then, and the mouse may rest on the board.
	if match.over == 1 then match.prize = ns.CardNpcs.Win(foe); if match.prize then over = nil end end
end

-- WHAT: Brings back the saved match, once the sets are ready. One that can't be read is dropped with a line in the chat.
-- WHY:  The cards are made from the sets, so while those are being built the save must wait and not count as damaged. A card
--       of a set that isn't finished any more stays in the match it began in.
local function Restore()
	local s = ns.Cards.Settings()
	-- WHAT: Without CardNpcs.lua (a new file, not loaded by /reload) no opponent is known. WHY: The save must wait for a full
	--       restart then, and not be dropped as damaged.
	if match or s.match == nil or not ns.CardNpcs then return end
	local cat = ns.Album.Data(true)
	if not cat then return end
	local byKey = {}
	for _, set in ipairs(cat.sets) do byKey[set.key] = set end
	local found = type(s.match) == "table" and ns.CardOpponent.Find(s.match.foe)
	local m = found and ns.CardMatch.Load(s.match, function(key, edition, grade)
		local char = ns.CardOpponent.CardOf(key)
		if char then return char end
		if not byKey[key] or (edition ~= nil and not ns.CardRules.RAISED[edition]) then return nil end
		return ns.Cards.Of(byKey[key], edition, type(grade) == "number" and grade or nil)
	end)
	if not m then
		s.match = nil
		ns.Print("your saved card match couldn't be read and was dropped. It doesn't count as a loss.")
		return
	end
	-- WHAT: `fresh` makes the page start as for a new match, with a card shown whole.
	match, foe, Table.fresh = m, found, true
end

-- WHAT: Starts a match with the hand `mine` as `setup` says. Returns true, or nil and the reason there can't be one.
function Table.Start(mine, setup)
	local O = ns.CardOpponent
	local ok, why = ns.CardMatch.CheckHand(mine, O.BUDGET)
	if not ok then return nil, why end
	local _, sets, missing = Table.MyCards()
	if missing then return nil, missing end
	-- WHAT: No new match over one in progress. WHY: It would be a way out of losing.
	local going = Table.Current()
	if going and not going.over then return nil, "You have a match in progress. Continue it from the Cards tab." end
	-- WHAT: A practice partner's hand may cost what the player's does. WHY: So practice is as fair with five cheap cards as with a full 15 points.
	local theirs = O.Hand(O.Cards(sets, setup.foe), setup.foe.budget or ns.CardMatch.HandCost(mine), setup.foe.tries, math.random, nil, O.Own(setup.foe))
	if not theirs then return nil, setup.foe.name .. " has no cards: scan your items with Global Alt Helper" end
	foe, picked, over, thinking = setup.foe, nil, nil, nil
	match = ns.CardMatch.New(mine, theirs, setup.tiles, math.random(2), setup.zone)
	Keep()
	return true
end

-- WHAT: The match now, also a saved one, or nil. WHY: The Cards tab's button says "Continue" while one is going.
function Table.Current()
	Restore()
	return match
end

-- WHAT: What the page says about the match: whose turn, or the result.
function Table.Status()
	if asking then return foe.practice and "Giving up ends the practice" or "Giving up counts as a loss" end
	if match.gaveUp then return "You gave up" end
	if match.tie then return "5-5! Play on with the cards you own now" end
	if match.cheap then return match.over == 1 and "You win: still 5-5, and your hand cost less" or "You lose: still 5-5, and their hand cost less" end
	if match.over == 1 then return "You win!" end
	if match.over == 2 then return "You lose" end
	if match.over then return "A draw" end
	if match.turn == 2 then return foe.name .. " is thinking..." end
	return picked and "Now click a tile" or "Your turn: click one of your cards"
end

-- ---------------------------------------------------------------------------------------------
-- Drawing
-- ---------------------------------------------------------------------------------------------

-- WHAT: The sizes: board tiles, your hand, the opponent's hand, and the gaps. WHY: Together they fill the page's 512
--       height; your own cards are larger than the opponent's because you choose from them.
local TILE, HAND_SIZE, FOE_SIZE, GAP = 108, 88, 76, 4
local BOARD_Y = FOE_SIZE + 6
local HAND_Y = BOARD_Y + 3 * TILE + 2 * GAP + 6
local SIDE_X = 3 * TILE + 2 * GAP + 8

-- WHAT: Where the four numbers sit on a small card, as shares of its size: top, right, bottom, left.
local PLACES = { { 0.5, 0.14 }, { 0.86, 0.5 }, { 0.5, 0.86 }, { 0.14, 0.5 } }

-- WHAT: A square card: owner's colour as its edge, the painting, the armour badge and four numbers on stones. Also used
--       for an empty tile, which shows its mark. WHY: One widget for hands and board, so a card looks the same everywhere.
local function NewSquare(parent, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size, size)
	b.edge = b:CreateTexture(nil, "BACKGROUND")
	b.edge:SetAllPoints()
	b.painting = b:CreateTexture(nil, "BORDER")
	b.painting:SetPoint("TOPLEFT", 4, -4)
	b.painting:SetPoint("BOTTOMRIGHT", -4, 4)
	b.badge = b:CreateTexture(nil, "ARTWORK")
	b.stones, b.sides = {}, {}
	for i, at in ipairs(PLACES) do
		local stone = b:CreateTexture(nil, "ARTWORK", nil, 1)
		stone:SetSize(size * 0.29, size * 0.29)
		stone:SetPoint("CENTER", b, "TOPLEFT", at[1] * size, -at[2] * size)
		local number = b:CreateFontString(nil, "OVERLAY", size >= TILE and "GameFontHighlightLarge" or "GameFontHighlight")
		number:SetPoint("CENTER", b, "TOPLEFT", at[1] * size, -at[2] * size)
		b.stones[i], b.sides[i] = stone, number
	end
	b.mark = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.mark:SetPoint("CENTER", 0, -30)
	b.bonus = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.bonus:SetPoint("CENTER", 0, 38)
	b.bonus:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	-- WHAT: "new" in the corner of the card that landed last. WHY: Shows at a glance what the opponent did.
	b.new = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	b.new:SetPoint("TOPLEFT", 7, -7)
	b.new:SetText("new")
	b.new:Hide()
	b.size = size
	return b
end

-- WHAT: Colours a square's edge: its owner, or gold and white for picked, would flip and would hold.
local function Edge(b, c) b.edge:SetColorTexture(c[1], c[2], c[3], 1) end

-- WHAT: Shows or hides everything that belongs to a card on a square.
local function ShowNumbers(b, on)
	for i = 1, 4 do b.stones[i]:SetShown(on); b.sides[i]:SetShown(on) end
end

-- WHAT: Puts a card on a square. `plus` is what the board adds to every side now.
-- WHY:  Gold and red numbers are the board's doing; a green stone is the edition's, as on the whole card.
local function FillSquare(b, card, owner, plus)
	local art = ns.Cards.Art(card)
	b.card = card
	Edge(b, owner == 1 and MINE or THEIRS)
	if art.painting then
		b.painting:SetTexture(art.painting)
		-- WHAT: The middle square of a 3 to 2 painting, as on the Cards tab.
		b.painting:SetTexCoord(1 / 6, 5 / 6, 0, 1)
	else
		local p = ns.Album.MainPiece(card.set)
		b.painting:SetTexture(ns.Album.ItemIcon(p and p.id))
		b.painting:SetTexCoord(0, 1, 0, 1)
	end
	b.badge:SetTexture(art.badge)
	b.badge:ClearAllPoints()
	b.badge:SetPoint("TOPRIGHT", -5, -5)
	b.badge:SetSize(b.size * 0.2, b.size * 0.2)
	b.badge:Show()
	b.mark:SetText("")
	b.bonus:SetText("")
	ShowNumbers(b, true)
	for i = 1, 4 do
		b.stones[i]:SetTexture(card.up[i] and art.raised or art.stone)
		b.sides[i]:SetText(card.sides[i] + plus)
		local c = plus > 0 and GOLD or plus < 0 and RED or card.up[i] and GREEN or PALE
		b.sides[i]:SetTextColor(c[1], c[2], c[3])
	end
end

-- WHAT: An empty tile; a marked one shows its armour type's badge and what it does, and one with a zone bonus says so.
--       `worth` is what a marked tile adds or takes here.
local function EmptySquare(b, armor, bonus, worth)
	b.card = nil
	Edge(b, DARK)
	b.painting:SetTexCoord(0, 1, 0, 1)
	b.painting:SetColorTexture(0.1, 0.095, 0.09, 1)
	ShowNumbers(b, false)
	b.badge:SetShown(armor ~= nil)
	b.mark:SetText(armor and "+" .. worth .. ", others -" .. worth or "")
	b.bonus:SetText(bonus > 0 and "Any card +" .. bonus or "")
	if armor then
		b.badge:SetTexture(ns.Cards.Badge(armor))
		b.badge:ClearAllPoints()
		b.badge:SetPoint("CENTER", 0, 4)
		b.badge:SetSize(40, 40)
	end
end

-- WHAT: The text under the whole card for a card on `tile` of match `m`, or in a hand (no tile).
function Table.Explain(m, card, tile)
	if not tile then return "In hand: the printed numbers. The board can change them." end
	local M, owner = ns.CardMatch, m.board[tile].owner
	local now = {}
	for s = 1, 4 do now[s] = M.Value(m, tile, s) end
	local why = M.Reasons(m, card, tile, owner)
	return "On the board now: top " .. now[1] .. ", right " .. now[2] .. ", bottom " .. now[3] .. ", left " .. now[4] .. ".\n"
		.. (#why > 0 and "Every side: " .. table.concat(why, ", ") .. "." or "Nothing on the board changes its numbers.")
end

-- WHAT: Shows a card whole at the right, with the explanation under it.
local function ShowWhole(frame, card, text)
	ns.Cards.Fill(frame.whole, card)
	frame.explain:SetText(text)
end

-- WHAT: The small square card, for the hand page. WHY: One widget, so a card looks the same there.
Table.NewSquare, Table.FillSquare, Table.EmptySquare, Table.Edge = NewSquare, FillSquare, EmptySquare, Edge

-- WHAT: Draws the nine tiles. With a card picked and a tile pointed at, it draws the board as it would be then, with the
--       cards that would flip in gold and those that would hold in white. WHY: PRD story 27: see it before placing.
local function DrawBoard(frame)
	local M, shown, event = ns.CardMatch, match, nil
	if picked and over and not match.board[over] then
		local e, after = M.Preview(match, 1, picked, over)
		if e then shown, event = after, e end
	end
	local last = match.log[#match.log]
	for i = 1, 9 do
		local b, at = frame.board[i], shown.board[i]
		if at then
			FillSquare(b, at.card, at.owner, M.Plus(shown, at.card, i, at.owner))
		else
			EmptySquare(b, match.tiles[i], M.TileBonus(match, i), M.MarkWorth(match))
		end
		b.new:SetShown(not event and last ~= nil and last.tile == i)
	end
	if event then
		for _, list in ipairs({ event.flips, event.chain }) do for _, i in ipairs(list) do Edge(frame.board[i], GOLD) end end
		for _, i in ipairs(event.held) do Edge(frame.board[i], PALE) end
		local n = #event.flips + #event.chain
		local text = n == 0 and "Placed here, it flips nothing." or n == 1 and "Placed here, it flips 1 card." or "Placed here, it flips " .. n .. " cards."
		ShowWhole(frame, shown.board[over].card, text .. "\n" .. Table.Explain(shown, shown.board[over].card, over))
	end
end

-- WHAT: The newest log lines, newest first, "They" for the opponent. After the match the wins and losses come first.
-- WHY:  The column has room for about three, so the results take the place of one.
local LOG_LINES = 3
function Table.LogText()
	local out, lines = {}, LOG_LINES
	if match.over then out[1], lines = (foe.practice and "" or "Against them: ") .. Table.RecordText(foe), LOG_LINES - 1 end
	for i = #match.log, math.max(1, #match.log - lines + 1), -1 do
		local e = match.log[i]
		out[#out + 1] = ns.CardMatch.LogText(e, e.side == 1 and "You" or "They", e.card and ns.Cards.Title(e.card))
	end
	return table.concat(out, "\n\n")
end

-- WHAT: Redraws everything from the match. After a first win the card won is shown whole, unless a tile is pointed at.
local function Draw(frame)
	if not match then return end
	for side, squares in ipairs({ frame.mine, frame.theirs }) do
		for i, b in ipairs(squares) do
			local card = match.hands[side][i]
			b:SetShown(card ~= nil)
			if card then FillSquare(b, card, side, 0) end
			if card and side == 1 and picked == i then Edge(b, GOLD) end
		end
	end
	DrawBoard(frame)
	local M = ns.CardMatch
	frame.scoreMine:SetText("You " .. M.Score(match, 1))
	frame.scoreTheirs:SetText("Them " .. M.Score(match, 2))
	frame.status:SetText(Table.Status())
	frame.log:SetText(Table.LogText())
	frame.zone:SetText(match.zone.name)
	frame.zoneText:SetText(match.zone.text)
	frame.again:SetText(match.tie and "Play on" or "Play again")
	frame.again:SetShown(match.over ~= nil or match.tie == true)
	frame.giveUp:SetText(asking and "Really give up?" or "Give up")
	frame.giveUp:SetShown(not match.over and not match.tie)
	if match.prize and not over then
		ShowWhole(frame, match.prize, "You won " .. foe.name .. "'s card! It is with your cards now, ready for your next hand.")
	end
end

-- WHAT: True while turn `j` is the one being worked on and its match still waits for the opponent.
-- WHY:  A match replaced or finished in the meantime, or waiting at 5-5, is left alone.
local function StillHis(j)
	local m = j.match
	return thinking == j and match == m and not m.over and not m.tie and m.turn == 2
end

-- WHAT: Places the opponent's card, once the pause is over and the move is found. Called at the end of each; the
--       first call does nothing.
local function Land(frame, j)
	if not StillHis(j) or not j.waited or not j.index then return end
	thinking = nil
	ns.CardMatch.Place(j.match, 2, j.index, j.tile)
	if match.over or match.tie then asking = nil end
	Keep()
	Draw(frame)
end

-- WHAT: One frame's share of the search; books the next frame while there is more to do.
local function Think(frame, j)
	if not StillHis(j) then return end
	j.started = ns.Clock()
	local ok, index, tile = coroutine.resume(j.co)
	if not ok then
		-- WHAT: A bug in the search: forget this turn, and let ns.Safe print it. WHY: Opening the page again then retries.
		thinking = nil
		error(index, 0)
	end
	if coroutine.status(j.co) ~= "dead" then
		C_Timer.After(0, function() ns.Safe("card match", Think, frame, j) end)
		return
	end
	j.index, j.tile = index, tile
	Land(frame, j)
end

-- WHAT: The opponent's turn: starts the pause and the search side by side. Does nothing when it isn't his turn or he is
--       thinking about it already. WHY: Side by side, so most of the search is hidden in the pause.
local function Answer(frame)
	if match.over or match.tie or match.turn ~= 2 or (thinking and thinking.match == match) then return end
	local j = { match = match }
	thinking = j
	local pause = ns.PauseFor(j, Table.THINK_MS)
	j.co = coroutine.create(function() return ns.CardOpponent.Move(j.match, 2, math.random, foe.hard, pause) end)
	C_Timer.After(Table.WAIT, function()
		j.waited = true
		ns.Safe("card match", Land, frame, j)
	end)
	ns.Safe("card match", Think, frame, j)
end

-- ---------------------------------------------------------------------------------------------
-- Clicks
-- ---------------------------------------------------------------------------------------------

-- WHAT: Picks a hand card, or puts it back when it was picked already. Only on the player's turn.
local function Pick(frame, i)
	if match.over or match.tie or match.turn ~= 1 or not match.hands[1][i] then return end
	picked, asking = picked ~= i and i or nil, nil
	Draw(frame)
end

-- WHAT: Places the picked card, then lets the opponent answer. A click on a taken tile does nothing.
local function PlaceOn(frame, tile)
	if not picked or not ns.CardMatch.Place(match, 1, picked, tile) then return end
	picked, over, asking = nil, nil, nil
	Keep()
	Draw(frame)
	Answer(frame)
end

-- WHAT: Pointing at a tile: previews the picked card there, or shows the card that lies on it.
local function PointAt(frame, tile)
	over = tile
	Draw(frame)
	local at = match.board[tile]
	if at then ShowWhole(frame, at.card, Table.Explain(match, at.card, tile)) end
end

-- WHAT: Starts a match and shows it. Returns what Table.Start does.
function Table.Play(mine, setup)
	local ok, why = Table.Start(mine, setup)
	if not ok then return nil, why end
	Table.fresh = true
	ns.ShowPage("match")
	return true
end

-- WHAT: The button after a full board: at 5-5 it starts sudden death, otherwise it leads to the hand page for a new
--       match against the same opponent. WHY: Other tiles are marked then, which the player should see before choosing.
local function Again(frame)
	if not ns.CardMatch.Replay(match) then
		-- WHAT: More practice is set up anew. WHY: The player may be in another zone by now, and after a reload no zone is known.
		if foe.practice then ns.CardNpcs.Practice()
		elseif ns.Need(ns.CardHand, "card hand") then ns.CardHand.Open(foe) end
		return
	end
	picked, over = nil, nil
	Keep()
	Draw(frame)
	Answer(frame)
end

-- WHAT: The Give up button: the first click asks, the second one loses the match.
-- WHY:  Asked on the button itself, so one stray click can't cost a match and no other window is needed.
local function GiveUp(frame)
	if match.over or match.tie then return end
	if asking then
		picked, over, asking, thinking = nil, nil, nil, nil
		ns.CardMatch.GiveUp(match, 1)
		Keep()
	else
		asking = true
	end
	Draw(frame)
end

-- WHAT: Builds the page's widgets (once).
local function Build(frame)
	-- WHAT: `n` squares from (x, y), `cols` in a row. Pointing at one calls enter(i), a click calls click(i).
	local function Squares(n, cols, x, y, size, enter, click)
		local out = {}
		for i = 1, n do
			local b = NewSquare(frame, size)
			b:SetPoint("TOPLEFT", x + ((i - 1) % cols) * (size + GAP), -y - math.floor((i - 1) / cols) * (size + GAP))
			b:SetScript("OnEnter", function() if match then enter(i) end end)
			if click then b:SetScript("OnClick", function() if match then click(i) end end) end
			out[i] = b
		end
		return out
	end
	local function Hand(side) return function(i)
		local card = match.hands[side][i]
		if card then ShowWhole(frame, card, Table.Explain(match, card)) end
	end end
	local size = ns.CardMatch.HAND
	frame.theirs = Squares(size, size, 0, 0, FOE_SIZE, Hand(2))
	frame.board = Squares(9, 3, 0, BOARD_Y, TILE, function(i) PointAt(frame, i) end, function(i) PlaceOn(frame, i) end)
	frame.mine = Squares(size, size, 0, HAND_Y, HAND_SIZE, Hand(1), function(i) Pick(frame, i) end)
	-- WHAT: Leaving a tile ends its preview.
	for i, b in ipairs(frame.board) do
		b:SetScript("OnLeave", function() if match and over == i then over = nil; Draw(frame) end end)
	end

	-- WHAT: A text in the column beside the board, `y` below the page's top.
	local function Side(font, y, colour)
		local t = ns.UI.Line(frame, font, SIDE_X, y, 118)
		if colour then t:SetTextColor(colour[1], colour[2], colour[3]) end
		return t
	end
	frame.zone = Side("GameFontNormal", BOARD_Y + 2)
	frame.zoneText = Side("GameFontHighlightSmall", BOARD_Y + 18)
	frame.scoreTheirs = Side("GameFontNormalLarge", BOARD_Y + 72, THEIRS)
	frame.scoreMine = Side("GameFontNormalLarge", BOARD_Y + 94, MINE)
	frame.status = Side("GameFontNormal", BOARD_Y + 120)
	frame.log = Side("GameFontHighlightSmall", BOARD_Y + 170)
	-- WHAT: The buttons at the column's foot.
	local function Button(text, y, click, width, x)
		local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		b:SetSize(width or 118, 22)
		b:SetPoint("TOPLEFT", SIDE_X + (x or 0), -y)
		b:SetText(text)
		b:SetScript("OnClick", click)
		return b
	end
	frame.again = Button("Play again", HAND_Y - 58, function() Again(frame) end)
	-- WHAT: In the same place, because only one of the two is ever shown.
	frame.giveUp = Button("Give up", HAND_Y - 58, function() if match then GiveUp(frame) end end)
	-- WHAT: Leaving the page, or closing the window, takes the question back and stops the opponent's search.
	-- WHY:  A click much later must ask again, and nothing may think on during a fight. Refresh starts his turn anew.
	frame:SetScript("OnHide", function() asking, thinking = nil, nil end)
	frame.back = Button("Cards", HAND_Y - 32, function() ns.ShowPage("cards") end, 57)
	frame.rules = Button("Rules", HAND_Y - 32, function() if ns.Need(ns.CardHelp, "card rules") then ns.CardHelp.Open("match") end end, 57, 61)

	frame.whole = ns.Cards.New(frame, 330)
	frame.whole:SetPoint("TOPRIGHT", -4, 0)
	frame.explain = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.explain:SetPoint("TOP", frame.whole, "BOTTOM", 0, -3)
	frame.explain:SetWidth(326)
	frame.explain:SetJustifyH("LEFT")
end

-- WHAT: Shows the page, and the opponent moves if it's his turn. A new or restored match shows the first card of the hand.
--       With an empty hand (a restored 5-5) it shows the card on the first tile, as the board is full then.
local function Refresh(frame)
	if not match then return end
	Draw(frame)
	if Table.fresh then
		Table.fresh = nil
		local card = match.hands[1][1]
		if card then ShowWhole(frame, card, Table.Explain(match, card))
		else ShowWhole(frame, match.board[1].card, Table.Explain(match, match.board[1].card, 1)) end
	end
	Answer(frame)
end

-- WHAT: Closes the window when combat starts with the match on it. WHY: PRD story 33: the board mustn't cover a fight. Other
--       pages stay, as the player may want them. It isn't reopened: that is the player's choice, and nothing is lost.
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent", function()
	if ns.CurrentPage() == "match" then ns.CloseWindow() end
end)

ns.RegisterPage({ id = "match", title = "Match", noTab = true, Build = Build, Refresh = Refresh })
