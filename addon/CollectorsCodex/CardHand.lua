-- Collector's Codex: choosing a hand (PRD-004 #60, #62, #63).
-- WHAT: The page before a match: the opponent, the zone's rule and marked tiles, the player's cards, the five chosen ones and
--       the points left. A page without a tab, opened by asking an opponent, from the Cards tab and by "Play again".
-- WHY:  PRD-004 stories 20 to 23. The rules of a hand are in CardMatch.lua; this page shows them and says why a card can't
--       go in. Only the keys of the last hand are saved, never a card (ADR-029).
local _, ns = ...

-- WHAT: Nothing here on Retail. WHY: No card game there.
if ns.Game.IsRetail() then return end

local Hand = {}
ns.CardHand = Hand

-- WHAT: The next match (from CardTable.Setup) by opponent id and the one on the page, the opponent, the chosen cards'
--       keys, and the player's cards by now.
-- WHY:  A match is set up once and kept until it starts, so neither closing the page nor asking another opponent in between
--       can be used to look for better tiles. Keys are kept and not cards, because a card's numbers change with its set's edition.
local setups, setup, foe, chosen, cards = {}, nil, nil, nil, {}
-- WHAT: What the page says about lost cards, until the hand is changed.
local notice

-- ---------------------------------------------------------------------------------------------
-- The hand (no frames)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The card with that key in `list`, or nil.
local function Find(list, key)
	for _, c in ipairs(list) do if c.key == key then return c end end
end

-- WHAT: Whether `card` can join `hand`: true, or nil and the reason.
-- WHY:  Every card costs at least one point, so one that leaves too few for the empty places would block the hand.
function Hand.CanAdd(hand, card)
	if Find(hand, card.key) then return nil, "This card is in your hand already." end
	local places = ns.CardMatch.HAND - #hand
	if places == 0 then return nil, "Your hand is full. Click a card in it to take it out." end
	-- WHAT: One character card. WHY: PRD story 48: the sets stay the heart of the game.
	for _, c in ipairs(hand) do if card.char and c.char then return nil, "A hand has room for one character card. Take " .. ns.Cards.Title(c) .. " out first." end end
	local left = ns.CardOpponent.BUDGET - ns.CardMatch.HandCost(hand)
	if card.cost > left then return nil, "Costs " .. card.cost .. ", but you have " .. left .. " point" .. (left == 1 and "" or "s") .. " left." end
	if card.cost > left - (places - 1) then
		return nil, "Costs " .. card.cost .. ". Your " .. left .. " points must also pay for " .. (places - 1) .. " more card" .. (places == 2 and "" or "s") .. "."
	end
	return true
end

-- WHAT: The cards of `keys` that can still make up a hand, in their order, and how many couldn't.
-- WHY:  A set can lose its card (ADR-029), and saved data can hold anything; what doesn't fit is left out, not guessed.
function Hand.Restore(keys, list)
	local hand, lost = {}, 0
	for _, key in ipairs(keys) do
		local c = Find(list, key)
		if c and Hand.CanAdd(hand, c) then hand[#hand + 1] = c else lost = lost + 1 end
	end
	return hand, lost
end

-- WHAT: The last hand's keys, from the account's saved data; an empty list when there is none.
function Hand.Saved()
	local keys = ns.Cards.Settings().hand
	return type(keys) == "table" and keys or {}
end

-- WHAT: The keys of a hand, as a new list.
local function Keys(hand)
	local out = {}
	for i, c in ipairs(hand) do out[i] = c.key end
	return out
end

-- WHAT: The line under the hand: the points left, and what was lost of the last hand.
function Hand.PointsText(hand)
	local B = ns.CardOpponent.BUDGET
	return "Points left: " .. (B - ns.CardMatch.HandCost(hand)) .. " of " .. B .. (notice and ". " .. notice or "")
end

-- ---------------------------------------------------------------------------------------------
-- Drawing
-- ---------------------------------------------------------------------------------------------

-- WHAT: Sizes: a small card with its gap, cards in a row, the small board's tiles, and where the parts start.
-- WHY:  Three rows of cards, the hand and the buttons fill the page's 512 height beside the whole card.
local CARD, GAP, COLS = 78, 6, 5
local STEP = CARD + GAP
local MINI = 32
local POOL_Y, HAND_Y = 110, 376
local POOL_H = HAND_Y - POOL_Y - 8
-- WHAT: Card rows kept as frames. WHY: Four can be partly in view; only those load their paintings.
local ROWS = 5
local HINT = "Click a card to put it in your hand or take it out."

-- WHAT: The chosen cards as cards. WHY: Keys that are gone were dropped when the page was filled.
local function Now()
	local out = {}
	for _, key in ipairs(chosen or {}) do out[#out + 1] = Find(cards, key) end
	return out
end

-- WHAT: The small square of the match page with the card's cost in the corner.
-- WHY:  The same card looks the same on both pages, and here the cost decides.
local function NewCard(parent)
	local b = ns.CardTable.NewSquare(parent, CARD)
	b.coin = b:CreateTexture(nil, "ARTWORK", nil, 2)
	b.coin:SetPoint("TOPLEFT", 1, -1)
	b.coin:SetSize(24, 24)
	b.cost = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.cost:SetPoint("CENTER", b, "TOPLEFT", 13, -13)
	return b
end

-- WHAT: Puts a card on such a square, or empties it. `edge` is its colour.
local function Fill(b, card, edge)
	b.coin:SetShown(card ~= nil)
	b.cost:SetText(card and card.cost or "")
	if not card then ns.CardTable.EmptySquare(b, nil, 0); return end
	ns.CardTable.FillSquare(b, card, 1, 0)
	ns.CardTable.Edge(b, edge)
	b.coin:SetTexture(ns.Cards.Art(card).coin)
end

-- WHAT: Places the kept squares on the rows in view. A chosen card has a gold edge, one that can't be added is pale.
local function DrawPool(frame, hand)
	local first = math.floor((frame.scroll:GetVerticalScroll() or 0) / STEP) * COLS
	for i, b in ipairs(frame.pool) do
		local n = first + i
		local card = cards[n]
		b:SetShown(card ~= nil)
		b.card = card
		if card then
			local mine = Find(hand, card.key) ~= nil
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", ((n - 1) % COLS) * STEP, -math.floor((n - 1) / COLS) * STEP)
			Fill(b, card, mine and ns.CardTable.GOLD or ns.CardTable.DARK)
			b:SetAlpha((mine or Hand.CanAdd(hand, card)) and 1 or 0.4)
		end
	end
end

-- WHAT: Shows the opponent, the zone and the small board with its marks.
local function DrawSetup(frame)
	local M = ns.CardMatch
	frame.foe:SetText("Against " .. setup.foe.name)
	frame.record:SetText(ns.CardTable.RecordText(setup.foe))
	frame.zone:SetText(setup.zone.name)
	frame.zoneText:SetText(setup.zone.text)
	local worth = M.MarkWorth(setup)
	frame.marks:SetText("A marked tile gives cards of its armour type +" .. worth .. " on every side, all others -" .. worth .. ".")
	for i, t in ipairs(frame.mini) do
		local armor, bonus = setup.tiles[i], M.TileBonus(setup, i)
		t.badge:SetShown(armor ~= nil)
		if armor then t.badge:SetTexture(ns.Cards.Badge(armor)) end
		t.bonus:SetText(bonus > 0 and "+" .. bonus or "")
	end
end

-- WHAT: Redraws the cards, the hand, the points and the Play button.
local function Draw(frame)
	local hand = Now()
	DrawPool(frame, hand)
	for i, b in ipairs(frame.slots) do b.card = hand[i]; Fill(b, hand[i], ns.CardTable.MINE) end
	frame.budget:SetText(Hand.PointsText(hand))
	frame.play:SetEnabled(ns.CardMatch.CheckHand(hand, ns.CardOpponent.BUDGET) == true)
end

-- WHAT: Shows a card whole, and under it why it can't be added, or what a click does.
local function Point(frame, card)
	ns.Cards.Fill(frame.whole, card)
	frame.whole:Show()
	local hand = Now()
	local ok, why = Hand.CanAdd(hand, card)
	frame.message:SetText((ok or Find(hand, card.key)) and HINT or why)
end

-- ---------------------------------------------------------------------------------------------
-- Clicks
-- ---------------------------------------------------------------------------------------------

-- WHAT: Makes `hand` the chosen one and redraws. WHY: A changed hand makes the line about lost cards out of date.
local function Choose(frame, hand)
	chosen, notice = Keys(hand), nil
	Draw(frame)
end

-- WHAT: A click on a card: out of the hand when it's in it, else in, or a line why not.
local function Toggle(frame, card)
	local hand = Now()
	for i, c in ipairs(hand) do
		if c.key == card.key then table.remove(hand, i); Choose(frame, hand); Point(frame, card); return end
	end
	local ok, why = Hand.CanAdd(hand, card)
	if not ok then frame.message:SetText(why); return end
	hand[#hand + 1] = card
	Choose(frame, hand)
end

-- WHAT: Fills in a legal hand that suits the zone, another one on most clicks.
local function Suggest(frame)
	local O = ns.CardOpponent
	local hand = O.Hand(cards, O.BUDGET, 40, math.random, setup.zone)
	if not hand then
		frame.message:SetText(ns.CardMatch.Missing(cards) > 0 and "You need " .. ns.CardMatch.HAND .. " cards to play." or "Your five cheapest cards cost more than " .. O.BUDGET .. " points.")
		return
	end
	Choose(frame, hand)
	frame.message:SetText(HINT)
end

-- WHAT: Starts the match and remembers the hand. When it can't start, the page says why and stays.
local function Play(frame)
	local hand = Now()
	local ok, why = ns.CardTable.Play(hand, setup)
	if not ok then frame.message:SetText(why); return end
	-- WHAT: Saved for the account. WHY: Only a hand that was played counts as the last one.
	ns.Cards.Settings().hand = Keys(hand)
	setups[setup.foe.id] = nil
end

-- WHAT: Opens the page, and the window if it's closed, for a match against `who`.
-- WHY:  /codex ask is typed with the window closed.
function Hand.Open(who)
	foe = who
	-- WHAT: Practice always gets a new zone and tiles. WHY: With nothing to win, looking for better tiles gains nothing, and the
	--       board must be that of the zone the player is in now.
	if who.practice then setups[who.id] = nil end
	ns.OpenPage("hand")
end

-- ---------------------------------------------------------------------------------------------
-- The page
-- ---------------------------------------------------------------------------------------------

-- WHAT: The small board: nine dark tiles with room for a badge and a bonus.
local function BuildMini(frame)
	frame.mini = {}
	for i = 1, 9 do
		local x, y = 4 + ((i - 1) % 3) * (MINI + 2), -math.floor((i - 1) / 3) * (MINI + 2)
		local tile = frame:CreateTexture(nil, "BORDER")
		tile:SetPoint("TOPLEFT", x, y)
		tile:SetSize(MINI, MINI)
		ns.UI.Paint({ tile }, ns.C.TILE)
		local badge = frame:CreateTexture(nil, "ARTWORK")
		badge:SetPoint("TOPLEFT", x + 9, y - 9)
		badge:SetSize(22, 22)
		local bonus = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		bonus:SetPoint("TOPLEFT", x + 2, y - 2)
		frame.mini[i] = { badge = badge, bonus = bonus }
	end
end

-- WHAT: Builds the page's widgets (once).
local function Build(frame)
	BuildMini(frame)
	-- WHAT: A text beside the small board, `y` below the page's top.
	local function Line(font, y) return ns.UI.Line(frame, font, 116, y, 320) end
	frame.foe = Line("GameFontNormalLarge", 2)
	-- WHAT: Wins and losses against this opponent, at the right end of his line (PRD story 49).
	frame.record = Line("GameFontHighlight", 5)
	frame.record:SetJustifyH("RIGHT")
	frame.zone = Line("GameFontNormal", 28)
	frame.zoneText = Line("GameFontHighlight", 44)
	frame.marks = Line("GameFontHighlightSmall", 74)

	-- WHAT: Pointing shows a square's card, a click takes it in or out. Used by the cards and by the hand.
	local function Wire(b)
		b:SetScript("OnEnter", function(self) if self.card then Point(frame, self.card) end end)
		b:SetScript("OnClick", function(self) if self.card then Toggle(frame, self.card) end end)
		return b
	end
	frame.scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	frame.scroll:SetPoint("TOPLEFT", 4, -POOL_Y)
	frame.scroll:SetSize(COLS * STEP, POOL_H)
	frame.content = CreateFrame("Frame", nil, frame.scroll)
	frame.content:SetSize(COLS * STEP, 1)
	frame.scroll:SetScrollChild(frame.content)
	-- WHAT: Re-place the squares as the cards scroll. WHY: HookScript keeps the template's own scroll handling.
	frame.scroll:HookScript("OnVerticalScroll", function() DrawPool(frame, Now()) end)
	frame.pool, frame.slots = {}, {}
	for i = 1, COLS * ROWS do frame.pool[i] = Wire(NewCard(frame.content)) end
	for i = 1, ns.CardMatch.HAND do
		frame.slots[i] = Wire(NewCard(frame))
		frame.slots[i]:SetPoint("TOPLEFT", 4 + (i - 1) * STEP, -HAND_Y)
	end
	frame.budget = ns.UI.Line(frame, "GameFontNormal", 6, HAND_Y + CARD + 8, 440)

	-- WHAT: The row of buttons at the page's foot, from left to right.
	local function Button(n, text, click)
		local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		b:SetSize(CARD, 22)
		b:SetPoint("TOPLEFT", 4 + (n - 1) * STEP, -488)
		b:SetText(text)
		b:SetScript("OnClick", click)
		return b
	end
	frame.play = Button(1, "Play", function() Play(frame) end)
	frame.suggest = Button(2, "Suggest", function() Suggest(frame) end)
	frame.clear = Button(3, "Clear", function() Choose(frame, {}) end)
	frame.rules = Button(4, "Rules", function() if ns.Need(ns.CardHelp, "card rules") then ns.CardHelp.Open("hand") end end)
	frame.back = Button(5, "Cards", function() ns.ShowPage("cards") end)

	frame.whole = ns.Cards.New(frame, 330)
	frame.whole:SetPoint("TOPRIGHT", -4, 0)
	frame.message = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.message:SetPoint("TOP", frame.whole, "BOTTOM", 0, -6)
	frame.message:SetWidth(326)
end

-- WHAT: Fills the page from the finished sets by now. The first showing takes the last hand; later ones keep the choice.
-- WHY:  A set can gain or lose its card at any time. While the sets aren't ready the choice is left alone, because every
--       card would seem to be gone.
local function Refresh(frame)
	setups[foe.id] = setups[foe.id] or ns.CardTable.Setup(foe)
	setup = setups[foe.id]
	DrawSetup(frame)
	local list, _, why = ns.CardTable.MyCards()
	cards = list
	frame.content:SetHeight(math.max(1, math.ceil(#cards / COLS) * STEP))
	if not why then
		local hand, lost = Hand.Restore(chosen or Hand.Saved(), cards)
		chosen = Keys(hand)
		if lost > 0 then notice = lost .. " of your chosen cards can't be used any more." end
	end
	Draw(frame)
	local show = Now()[1] or cards[1]
	if show then Point(frame, show) else frame.whole:Hide() end
	frame.message:SetText(why or HINT)
end

ns.RegisterPage({ id = "hand", title = "Choose your hand", noTab = true, Build = Build, Refresh = Refresh })
