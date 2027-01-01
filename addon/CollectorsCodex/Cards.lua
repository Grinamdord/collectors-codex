-- Collector's Codex: the Cards tab (PRD-004 #53, #54, #56, #62, #63, #64).
-- WHAT: One card for each finished set of five or more items: the painted person who wears it; and the character cards won
--       from opponents and enemies. Small cards on the left;
--       pointing at one shows the whole card on the right, and a click opens its set's page. Each card has a cost and
--       four numbers (CardRules.lua); the cards can be filtered by armour type and sorted. A list shows the sets closest to
--       giving a card: behind a button, and by itself while there are too few cards to play. The tab's
--       other view, the opponents and hints, is in CardNpcs.lua; the buttons to ask an NPC and to continue a match are here.
-- WHY:  Gives finished sets a use and a face. The card game (later issues) is played with these cards.
local _, ns = ...

-- WHAT: Nothing here on Retail. WHY: PRD-004: the people and the game are made for Forever; no tab, nothing changed there.
if ns.Game.IsRetail() then return end

local Cards = {}
ns.Cards = Cards
local DOT = ns.C.DOT
-- WHAT: The folder of the card pictures. Names below always carry their extension. WHY: The game needs it for PNG files.
local MEDIA = "Interface\\AddOns\\CollectorsCodex\\media\\cards\\"

-- ---------------------------------------------------------------------------------------------
-- The cards (no frames)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The orders the Sort button steps through, and how they read. WHY: PRD-004 story 13.
Cards.SORTS = { "cost", "edition", "name" }
local SORT_TEXT = { cost = "Cost", edition = "Edition", name = "Name" }
local EDITION_RANK = { Masterwork = 1, Gold = 2, Silver = 3, Bronze = 4 }

-- WHAT: The name a card goes by: the role of the set's own person (an opponent's name on a character card), else the set's name.
-- WHY:  A shared person is on many cards (#55); by role they would all have the same name.
local function Title(card)
	local p = card.person
	return p and not p.shared and p.role or card.set.name
end
Cards.Title = Title -- WHAT: Shared with the match page, whose log names cards, and the toast.

-- WHAT: What orders equal cards: a set's level and name. WHY: A character card has no set; level 0 puts it before them.
local function Level(card) return card.set and ns.Album.SetLevel(card.set) or 0 end
local function SetName(card) return card.set and card.set.name or "" end

-- WHAT: Sorts the cards in place: "cost" (cheapest first), "edition" (best first, then the higher grade, not graded last)
--       or "name" (the name on the card). Equal cards go by set level, set name and key.
-- WHY:  The key last keeps the order the same on every showing.
function Cards.Sort(list, by)
	table.sort(list, function(a, b)
		if by == "edition" then
			local ea, eb = EDITION_RANK[a.edition] or 5, EDITION_RANK[b.edition] or 5
			if ea ~= eb then return ea < eb end
			if (a.grade or 0) ~= (b.grade or 0) then return (a.grade or 0) > (b.grade or 0) end
		elseif by == "name" then
			local na, nb = Title(a), Title(b)
			if na ~= nb then return na < nb end
		elseif a.cost ~= b.cost then
			return a.cost < b.cost
		end
		local la, lb = Level(a), Level(b)
		if la ~= lb then return la < lb end
		if SetName(a) ~= SetName(b) then return SetName(a) < SetName(b) end
		return a.key < b.key
	end)
	return list
end

-- WHAT: The cards of one armour type: "all", a type's name, or "other" for sets without one and character cards.
function Cards.Filter(list, armor)
	if armor == "all" then return list end
	local out = {}
	for _, c in ipairs(list) do
		if (c.armor and ns.SetCatalogue.ARMOR[c.armor] or "other") == armor then out[#out + 1] = c end
	end
	return out
end

-- WHAT: The card of one set with that edition and grade (both may be nil).
-- WHY:  A saved match (#61) makes its cards again the same way as the Cards tab does.
function Cards.Of(s, edition, grade)
	local card = ns.CardRules.Of(s.key, ns.Album.SetLevel(s), s.armor, edition)
	card.set, card.person, card.edition, card.grade = s, ns.People.Of(s), edition, grade
	return card
end

-- WHAT: The cards the sets give, cheapest first: a list of { set, person, edition, grade, key, cost, sides, up, trait } (the
--       last five from CardRules.Of). `gradeOf` gives a set's grade summary. `person` is nil for a set without an armour type.
-- WHY:  Worked out on every showing and never saved, so the cards always match the finished sets and their editions.
function Cards.List(sets, gradeOf)
	local out = {}
	for _, s in ipairs(sets) do
		if ns.People.GivesCard(s) then
			local g = gradeOf(s)
			out[#out + 1] = Cards.Of(s, g and g.edition, g and g.grade)
		end
	end
	return Cards.Sort(out, "cost")
end

-- WHAT: The `n` unfinished sets closest to giving a card: fewest pieces left first, then the larger share done, the lower level,
--       the name and the key. Sets too small for a card are left out.
-- WHY:  PRD story 14: know what to finish next.
function Cards.Closest(sets, n)
	local open, out = {}, {}
	for _, s in ipairs(sets) do
		if ns.People.BigEnough(s) and s.total > s.collected then open[#open + 1] = s end
	end
	table.sort(open, function(a, b)
		local la, lb = a.total - a.collected, b.total - b.collected
		if la ~= lb then return la < lb end
		-- WHAT: With equally many left, the larger set has the larger share done.
		if a.total ~= b.total then return a.total > b.total end
		local va, vb = ns.Album.SetLevel(a) or 0, ns.Album.SetLevel(b) or 0
		if va ~= vb then return va < vb end
		if a.name ~= b.name then return a.name < b.name end
		return a.key < b.key
	end)
	for i = 1, math.min(n, #open) do out[i] = open[i] end
	return out
end

-- WHAT: All cards the player has, cheapest first: those the sets of `cat` (from Album.Data) give, and the character cards won.
-- WHY:  The Cards tab and the hand page show the same cards. Without CardNpcs.lua (no full restart yet) there are only sets.
function Cards.Mine(cat)
	local out = Cards.List(cat.sets, function(s) return ns.Album.GradeOf(s, cat.mode) end)
	for _, c in ipairs(ns.CardNpcs and ns.CardNpcs.Won() or {}) do out[#out + 1] = c end
	return Cards.Sort(out, "cost")
end

-- WHAT: The saved filter and order, { armor, sort }, with anything unknown set back to the first choice.
-- WHY:  The tab reopens as it was left, like the Album. The last hand (CardHand.lua), the match in progress and the
--       results (CardTable.lua) are kept beside them; cards only as set keys.
function Cards.Settings()
	local db = ns.InitDB()
	db.setCards = db.setCards or {}
	local s = db.setCards
	ns.KeepValid(s, { armor = ns.Album.OPTIONS.armor, sort = Cards.SORTS })
	return s
end

-- WHAT: Whether the card game's messages are on (the default), and the switch for it on the Settings page.
-- WHY:  PRD story 52. One setting for every message about a new card: the window that shows it (CardDrop.lua) and
--       the lines about a finished set's card (Toast.lua). Only "off" is saved, so data from before it counts as on.
function Cards.MessagesOn() return not Cards.Settings().quiet end
ns.RegisterSetting({
	key = "cards.messages", group = "Cards", order = 1, kind = "toggle",
	label = "Card messages",
	help = "Tells you when a finished set gives a card, and shows that card, or one won from an enemy, in its own window. Without it you still get the cards.",
	get = Cards.MessagesOn,
	set = function(on) Cards.Settings().quiet = not on or nil end,
})

-- WHAT: The badge picture of an armour type (a number). WHY: The match's marked tiles show it too.
function Cards.Badge(armor) return MEDIA .. "badge-" .. ns.SetCatalogue.ARMOR[armor]:lower() .. ".png" end

-- WHAT: A card's pictures: body, badge, the two frames, the cost's coin, the stones under a plain and a raised number,
--       and the painting (nil without a person).
-- WHY:  The body's colour tells the armour type and the metal the edition. A finished set without a graded piece has no
--       edition yet and gets the plainest metal. A character card has a body, badge and metal that no set card has.
function Cards.Art(card)
	local armor = card.armor and ns.SetCatalogue.ARMOR[card.armor]
	armor = card.char and "character" or (armor or "any"):lower()
	local edition = card.char and "character" or (card.edition or "Bronze"):lower()
	return {
		body = MEDIA .. "body-" .. armor .. ".jpg", badge = MEDIA .. "badge-" .. armor .. ".png",
		frame = MEDIA .. "frame-" .. edition .. ".png", tile = MEDIA .. "tile-" .. edition .. ".png",
		coin = MEDIA .. "coin-" .. edition .. ".png",
		-- WHAT: The green stone is one picture for all editions. WHY: Raised numbers must look the same on every card.
		stone = MEDIA .. "stone-" .. edition .. ".png", raised = MEDIA .. "stone-raised.png",
		painting = card.person and (MEDIA .. card.person.art .. ".jpg") or nil,
	}
end

-- WHAT: What an edition adds, as printed on the card.
local ADDS = { [0] = "adds nothing", "+1 on one side", "+1 on two sides", [4] = "+1 on every side" }

-- WHAT: A card's texts: title, the set's name (or the shared person's role) with armour type and level, the armour rule's name and text, the edition
--       with its grade (an opponent's card has none) and what it adds, the line.
--       A character card has its ability in place of the armour rule and says where its owner lives.
-- WHY:  A set without a person of its own has its name as the title, so the card still says what it is.
function Cards.Texts(card)
	local s, p = card.set, card.person
	if card.char then
		return { title = Title(card), set = card.foe.place .. DOT .. card.foe.zone, rule = card.trait[1], ruleText = card.trait[2],
			grade = "Character card: a hand has room for one.", line = p.line }
	end
	local a = ns.Album.Card(s)
	return {
		title = Title(card),
		-- WHAT: The set's name, or a shared person's role when the name is the title already.
		set = (p and (p.shared and p.role or s.name) .. DOT or "") .. a.armor .. DOT .. a.level,
		rule = card.trait and card.trait[1] or "No armour rule",
		ruleText = card.trait and card.trait[2] or "This set has no armour type of its own.",
		grade = card.edition and (card.edition .. (card.grade and ", grade " .. card.grade or "") .. ": " .. ADDS[ns.CardRules.RAISED[card.edition]]) or "Not graded yet",
		line = p and p.line or "Nobody has been painted for this set yet.",
	}
end

-- WHAT: The line above the cards, of which `n` are shown: "25 cards from your finished sets", with character cards "and 1 won"
--       after it, or "6 of 26 cards" while filtered.
--       With fewer than a hand it says how many are missing to play (PRD story 51).
function Cards.Summary(n, cards)
	local all, won = #cards, 0
	if all == 0 then return "" end
	for _, c in ipairs(cards) do if c.char then won = won + 1 end end
	local sets = all - won
	local count = n < all and (n .. " of " .. all .. " cards")
		or (sets == 1 and "1 card" or sets .. " cards") .. " from your finished sets" .. (won > 0 and " and " .. won .. " won" or "")
	local short = ns.CardMatch and ns.CardMatch.Missing(cards) or 0
	return count .. DOT .. (short > 0 and short .. " more needed to play" or "click one to open its set")
end

-- WHAT: The card with key `key`, else the first one. WHY: The whole card stays on the one last pointed at.
function Cards.Pick(list, key)
	for _, c in ipairs(list) do if c.key == key then return c end end
	return list[1]
end

-- ---------------------------------------------------------------------------------------------
-- The whole card
-- ---------------------------------------------------------------------------------------------

-- WHAT: The card design's own size; every place on it below is in these units.
-- WHY:  The pictures were drawn at this size, so texts land on their plates at any size of card.
local W, H = 630, 880
-- WHAT: Where the side numbers sit (top, right, bottom, left), and half the size of a stone's picture.
local STONES, STONE = { { 136, 604 }, { 197, 665 }, { 136, 726 }, { 75, 665 } }, 38

-- WHAT: One line or block of text on the card, centred on design point x, with its top at y and `width` wide.
local function Text(f, font, x, y, width, colour)
	local t = f:CreateFontString(nil, "OVERLAY", font)
	t:SetPoint("TOP", f, "TOPLEFT", x * f.k, -y * f.k)
	t:SetWidth(width * f.k)
	t:SetTextColor(colour[1], colour[2], colour[3])
	return t
end

-- WHAT: A block of text with its left edge at design point x.
local function LeftText(f, font, x, y, width, colour)
	local t = Text(f, font, x + width / 2, y, width, colour)
	t:SetJustifyH("LEFT")
	return t
end

-- WHAT: A number centred on design point x, y. WHY: It must sit in the middle of its stone or coin at any size.
local function Number(f, x, y)
	local t = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	t:SetPoint("CENTER", f, "TOPLEFT", x * f.k, -y * f.k)
	return t
end

-- WHAT: A picture on the card at design place x, y, w, h. `level` puts it above others of its layer.
local function Picture(f, layer, x, y, w, h, level)
	local t = f:CreateTexture(nil, layer, nil, level)
	t:SetPoint("TOPLEFT", x * f.k, -y * f.k)
	t:SetSize(w * f.k, h * f.k)
	return t
end

-- WHAT: How high a whole card is that is `width` wide. WHY: The window round a new card must fit it (CardDrop.lua).
function Cards.Height(width) return width * H / W end

-- WHAT: An empty whole card, `width` wide. Cards.Fill puts a card on it.
-- WHY:  The match and hand pages and the window of a new card show the same card, so it's made by a function and not inside the page.
function Cards.New(parent, width)
	local f = CreateFrame("Frame", nil, parent)
	f.k = width / W
	f:SetSize(width, Cards.Height(width))
	-- WHAT: The body stops 12 short of the edge, and shows the same part of its picture. WHY: Its square corners would
	--       show outside the metal rim's round ones.
	f.body = Picture(f, "BACKGROUND", 12, 12, W - 24, H - 24)
	f.body:SetTexCoord(12 / W, 1 - 12 / W, 12 / H, 1 - 12 / H)
	f.painting = Picture(f, "BORDER", 34, 98, 562, 400)
	f.icon = Picture(f, "BORDER", 215, 198, 200, 200)
	f.frame = Picture(f, "ARTWORK", 0, 0, W, H)
	f.badge = Picture(f, "OVERLAY", 540, 30, 60, 60)
	f.title = Text(f, "GameFontNormalLarge", 305, 45, 440, { 1, 0.91, 0.74 })
	f.set = Text(f, "GameFontHighlightSmall", 315, 498, 450, { 0.96, 0.89, 0.75 })
	f.title:SetWordWrap(false); f.set:SetWordWrap(false)
	f.coin = Picture(f, "ARTWORK", 30, 30, 60, 60, 1)
	f.cost = Number(f, 60, 60)
	f.stones, f.sides = {}, {}
	for i, at in ipairs(STONES) do
		f.stones[i] = Picture(f, "ARTWORK", at[1] - STONE, at[2] - STONE, STONE * 2, STONE * 2, 1)
		f.sides[i] = Number(f, at[1], at[2])
	end
	f.rule = LeftText(f, "GameFontNormal", 254, 572, 330, { 0.29, 0.11, 0.05 })
	f.ruleText = LeftText(f, "GameFontHighlightSmall", 254, 602, 330, { 0.2, 0.12, 0.06 })
	f.grade = LeftText(f, "GameFontHighlightSmall", 254, 690, 330, { 0.04, 0.3, 0.18 })
	f.line = Text(f, "GameFontNormal", 315, 778, 500, { 0.2, 0.1, 0.05 })
	-- WHAT: No shadow on the parchment. WHY: The fonts' black shadow blurs dark text on light paper.
	for _, t in ipairs({ f.rule, f.ruleText, f.grade, f.line }) do t:SetShadowOffset(0, 0) end
	return f
end

-- WHAT: Puts a card's pictures and texts on a whole card. A set without a person shows its main item's icon instead.
function Cards.Fill(f, card)
	local art, t = Cards.Art(card), Cards.Texts(card)
	f.body:SetTexture(art.body)
	f.frame:SetTexture(art.frame)
	f.badge:SetTexture(art.badge)
	f.painting:SetShown(art.painting ~= nil)
	f.icon:SetShown(art.painting == nil)
	if art.painting then
		f.painting:SetTexture(art.painting)
		-- WHAT: A sliver less at both sides. WHY: The painting is 3 to 2 and the window a little narrower.
		f.painting:SetTexCoord(0.032, 0.968, 0, 1)
	else
		local p = ns.Album.MainPiece(card.set)
		f.icon:SetTexture(ns.Album.ItemIcon(p and p.id))
	end
	f.coin:SetTexture(art.coin)
	f.cost:SetText(card.cost)
	for i = 1, 4 do
		-- WHAT: A green stone and a pale green number where the edition raised it. WHY: PRD story 17.
		f.stones[i]:SetTexture(card.up[i] and art.raised or art.stone)
		f.sides[i]:SetText(card.sides[i])
		if card.up[i] then f.sides[i]:SetTextColor(0.77, 1, 0.85) else f.sides[i]:SetTextColor(1, 1, 1) end
	end
	f.title:SetText(t.title); f.set:SetText(t.set); f.line:SetText(t.line)
	f.rule:SetText(t.rule); f.ruleText:SetText(t.ruleText); f.grade:SetText(t.grade)
end

-- ---------------------------------------------------------------------------------------------
-- The page
-- ---------------------------------------------------------------------------------------------

-- WHAT: The grid's sizes, and the whole card's width at the right.
local COLS, TILE, GAP, ROW_H = 4, 100, 8, 140
local GRID_W, CARD_W = COLS * (TILE + GAP), 330
-- WHAT: Where the grid and the whole card start. WHY: The filter row and the summary go above the grid; the whole card
--       starts higher because it needs nearly the page's full height.
local TOP, CARD_TOP = 48, 26
-- WHAT: Tile rows kept as frames. WHY: Under four rows fit the page; one spare covers a part-scrolled view.
local POOL_ROWS = 5
-- WHAT: How many of the closest sets are listed, and a line's height.
local NEAR, NEAR_H = 5, 38

-- WHAT: Shows one card whole and marks its tile.
local function Show(frame, card)
	Cards.key = card.key
	Cards.Fill(frame.whole, card)
	for _, b in ipairs(frame.tiles) do b.glow:SetShown(b.card ~= nil and b.card.key == Cards.key) end
end

-- WHAT: One small card: the painting in its edition's metal, with the role under it.
local function NewTile(frame)
	local b = CreateFrame("Button", nil, frame.content)
	b:SetSize(TILE, ROW_H - GAP)
	-- WHAT: A pale edge around the small card that is shown whole. WHY: Links the two.
	b.glow = b:CreateTexture(nil, "BACKGROUND")
	b.glow:SetPoint("TOPLEFT", -2, 2)
	b.glow:SetSize(TILE + 4, TILE + 4)
	b.glow:SetColorTexture(1, 0.89, 0.65, 1)
	b.painting = b:CreateTexture(nil, "BORDER")
	b.painting:SetPoint("TOPLEFT", 5, -5)
	b.painting:SetSize(TILE - 10, TILE - 10)
	b.metal = b:CreateTexture(nil, "ARTWORK")
	b.metal:SetPoint("TOPLEFT", 0, 0)
	b.metal:SetSize(TILE, TILE)
	-- WHAT: The cost in the corner. WHY: A hand is picked within a budget, so the cost must show without pointing.
	b.coin = b:CreateTexture(nil, "ARTWORK", nil, 1)
	b.coin:SetPoint("TOPLEFT", -3, 3)
	b.coin:SetSize(30, 30)
	b.cost = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	b.cost:SetPoint("CENTER", b, "TOPLEFT", 12, -12)
	b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.name:SetPoint("TOP", b, "TOP", 0, -TILE - 4)
	b.name:SetWidth(TILE + 4)
	b:SetScript("OnEnter", function(self) if self.card then Show(frame, self.card) end end)
	-- WHAT: Opens the set's page, whose back button then leads here; for a character card the opponents. The card of an
	--       enemy leads nowhere. WHY: The pieces and grades behind the card are there, or the one it was won from.
	b:SetScript("OnClick", function(self)
		if not self.card then return end
		if self.card.char then if self.card.foe.budget then Cards.View(true) end elseif ns.ShowSet then ns.ShowSet(self.card.key) end
	end)
	return b
end

-- WHAT: Fills one small card.
local function FillTile(b, card)
	local art = Cards.Art(card)
	b.card = card
	b.metal:SetTexture(art.tile)
	b.coin:SetTexture(art.coin)
	b.cost:SetText(card.cost)
	b.name:SetText(Cards.Texts(card).title)
	if art.painting then
		b.painting:SetTexture(art.painting)
		-- WHAT: The middle square of a 3 to 2 painting. WHY: The person is in the middle.
		b.painting:SetTexCoord(1 / 6, 5 / 6, 0, 1)
	else
		local p = ns.Album.MainPiece(card.set)
		b.painting:SetTexture(ns.Album.ItemIcon(p and p.id))
		b.painting:SetTexCoord(0, 1, 0, 1)
	end
	b.glow:SetShown(card.key == Cards.key)
end

-- WHAT: Places the kept tiles on the rows in view. WHY: Only visible paintings are loaded, however many cards there are.
local function Layout(frame)
	local first = math.floor((frame.scroll:GetVerticalScroll() or 0) / ROW_H) * COLS
	for i, b in ipairs(frame.tiles) do
		local n = first + i
		local card = frame.list[n]
		if card then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", 4 + ((n - 1) % COLS) * (TILE + GAP), -4 - math.floor((n - 1) / COLS) * ROW_H)
			FillTile(b, card)
			b:Show()
		else
			b.card = nil
			b:Hide()
		end
	end
end

-- WHAT: Redraws from the top after a new filter or order. WHY: The place scrolled to means nothing in another list.
local function Reorder(frame)
	frame.scroll:SetVerticalScroll(0)
	frame.filterOnly = true
	ns.ShowPage("cards")
end

-- WHAT: The row above the cards: one chip per armour type and the Sort button (left-click forward, right-click back).
local function BuildControls(frame)
	frame.chips = {}
	local x = 4
	for i, value in ipairs(ns.Album.OPTIONS.armor) do
		local text = value == "all" and "All" or value == "other" and "Other" or value
		local w = ns.Album.ChipWidth(text)
		local b = ns.Album.Chip(frame, w, 22, function() Cards.Settings().armor = value; Reorder(frame) end)
		b:SetPoint("TOPLEFT", x, 0)
		b.label:SetText(text)
		b.label:SetJustifyH("CENTER")
		b.value = value
		frame.chips[i] = b
		x = x + w + 4
	end
	local sort = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	sort:SetSize(GRID_W - x, 22)
	sort:SetPoint("TOPLEFT", x, 0)
	sort:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	sort:SetScript("OnClick", function(_, mouse)
		local s = Cards.Settings()
		s.sort = ns.Album.Cycle("sort", s.sort, mouse == "RightButton" and -1 or 1, Cards.SORTS)
		Reorder(frame)
	end)
	frame.sort = sort
	-- WHAT: The buttons above the whole card, from right to left; `right` is the button beside it. Both views have them.
	local right
	local function Button(text, width, click)
		local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		b:SetSize(width, 22)
		if right then b:SetPoint("TOPRIGHT", right, "TOPLEFT", -4, 0) else b:SetPoint("TOPRIGHT", -4, 0) end
		b:SetText(text)
		b:SetScript("OnClick", click)
		right = b
		return b
	end
	-- WHAT: The rules page. WHY: Also there without a single card, so a new player can read what the cards are for.
	frame.rules = Button("Rules", 52, function() if ns.Need(ns.CardHelp, "card rules") then ns.CardHelp.Open("cards") end end)
	-- WHAT: Changes between the cards and the opponents. CardNpcs.lua is a new file: without a full restart it isn't loaded,
	--       and the buttons say so (ADR-019).
	frame.switch = Button("Opponents", 84, function()
		if ns.Need(ns.CardNpcs, "card opponents") then Cards.View(not Cards.opponents) end
	end)
	-- WHAT: Asks the target, with the opponents on show. WHY: The answer is shown there too.
	frame.ask = Button("Ask your target", 112, function()
		if not ns.Need(ns.CardNpcs, "card opponents") then return end
		Cards.opponents = true
		ns.CardNpcs.Ask()
	end)
	-- WHAT: Back to the match that is going on. WHY: The match page has no tab of its own.
	frame.going = Button("Continue", 70, function() ns.ShowPage("match") end)
end

-- WHAT: The list of the sets closest to a card: a heading and NEAR lines with icon, name, and what is left. A click opens the
--       set's page. WHY: Above the grid's own frames, so its lines get the clicks while both are on show.
local function BuildNear(frame)
	local near = CreateFrame("Frame", nil, frame)
	near:SetSize(GRID_W, 24 + NEAR * NEAR_H)
	near:SetFrameLevel((frame:GetFrameLevel() or 0) + 20)
	near.heading = near:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	near.heading:SetPoint("TOPLEFT", 6, -4)
	near.heading:SetText("Closest to giving you a card")
	near.rows = {}
	for i = 1, NEAR do
		local b = CreateFrame("Button", nil, near)
		b:SetSize(GRID_W - 8, NEAR_H - 4)
		b:SetPoint("TOPLEFT", 4, -24 - (i - 1) * NEAR_H)
		b.back = b:CreateTexture(nil, "BACKGROUND")
		b.back:SetAllPoints()
		ns.UI.Paint({ b.back }, ns.C.TILE)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetSize(26, 26)
		b.icon:SetPoint("TOPLEFT", 4, -4)
		b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		b.name:SetPoint("TOPLEFT", 38, -4)
		b.info = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		b.info:SetPoint("TOPLEFT", 38, -19)
		b.left = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		b.left:SetPoint("TOPRIGHT", -8, -10)
		b:SetScript("OnClick", function(self) if self.set and ns.ShowSet then ns.ShowSet(self.set.key) end end)
		near.rows[i] = b
	end
	return near
end

-- WHAT: Fills the list with `sets` and puts its top `y` below the page's top.
local function FillNear(near, sets, y)
	near:ClearAllPoints()
	near:SetPoint("TOPLEFT", 0, -y)
	for i, b in ipairs(near.rows) do
		local s = sets[i]
		b.set = s
		b:SetShown(s ~= nil)
		if s then
			local p, a, left = ns.Album.MainPiece(s), ns.Album.Card(s), s.total - s.collected
			b.icon:SetTexture(ns.Album.ItemIcon(p and p.id))
			b.name:SetText(s.name)
			b.info:SetText(a.armor .. DOT .. a.level .. DOT .. s.collected .. " of " .. s.total)
			b.left:SetText(left .. " to go")
		end
	end
end

-- WHAT: Shows the opponents (true) or the cards. WHY: Kept until the next login, so leaving a match returns to the same view.
function Cards.View(opponents)
	Cards.opponents = opponents
	ns.ShowPage("cards")
end

-- WHAT: True while a match has been started and isn't finished.
function Cards.MatchGoing()
	local m = ns.CardTable and ns.CardTable.Current()
	return m ~= nil and not m.over
end

-- WHAT: Builds the page's widgets (once).
local function Build(frame)
	BuildControls(frame)
	frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.summary:SetPoint("TOPLEFT", 6, -30)
	-- WHAT: Changes between the cards and the sets closest to a card, at the right end of the summary's line.
	frame.nearby = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.nearby:SetSize(92, 18)
	frame.nearby:SetPoint("TOPLEFT", GRID_W - 96, -26)
	frame.nearby:SetScript("OnClick", function() Cards.nearby = not Cards.nearby; frame.filterOnly = true; ns.ShowPage("cards") end)
	frame.near = BuildNear(frame)
	frame.message = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.message:SetPoint("TOP", 0, -180)
	frame.message:SetWidth(460)
	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, -TOP)
	scroll:SetPoint("BOTTOMLEFT", 0, 0)
	scroll:SetWidth(GRID_W + 4)
	frame.content = CreateFrame("Frame", nil, scroll)
	frame.content:SetSize(GRID_W + 4, 1)
	scroll:SetScrollChild(frame.content)
	-- WHAT: Re-place the tiles as the grid scrolls. WHY: HookScript keeps the template's own scroll handling.
	scroll:HookScript("OnVerticalScroll", function() Layout(frame) end)
	frame.scroll, frame.list, frame.tiles = scroll, {}, {}
	for i = 1, COLS * POOL_ROWS do frame.tiles[i] = NewTile(frame) end
	frame.whole = Cards.New(frame, CARD_W)
	frame.whole:SetPoint("TOPRIGHT", -4, -CARD_TOP)
end

-- WHAT: Fills the page. WHY: Called on every showing; the sets are re-checked with ATT, so a set finished a moment ago
--       has its card. A click on a filter only reorders what is known, so it skips that check, as in the Album.
local function Refresh(frame)
	local opponents = Cards.opponents and ns.CardNpcs ~= nil
	frame.switch:SetText(opponents and "Cards" or "Opponents")
	frame.going:SetShown(Cards.MatchGoing())
	if opponents and not frame.npcs then frame.npcs = ns.CardNpcs.Build(frame) end
	if frame.npcs then frame.npcs:SetShown(opponents) end
	if opponents then
		for _, b in ipairs(frame.chips) do b:Hide() end
		for _, w in ipairs({ frame.sort, frame.summary, frame.message, frame.scroll, frame.whole, frame.nearby, frame.near }) do w:Hide() end
		ns.CardNpcs.Refresh(frame.npcs)
		return
	end
	frame.summary:Show()
	frame.message:Show()
	local cat, why = ns.Album.Data(frame.filterOnly)
	frame.filterOnly = nil
	local cards, choice = cat and Cards.Mine(cat) or {}, Cards.Settings()
	frame.list = Cards.Sort(Cards.Filter(cards, choice.armor), choice.sort)
	local n, all = #frame.list, #cards
	frame.summary:SetText(Cards.Summary(n, cards))
	-- WHAT: The closest sets: in place of the grid when asked for, else under the cards while there are too few to play. The
	--       button is only there when it has something to change.
	-- WHY:  PRD story 51: a new player must see how to start without looking for it. One row of cards leaves room for the list;
	--       with more (many character cards, few sets) it would fall off the page, so the button shows it then.
	local near = cat and Cards.Closest(cat.sets, NEAR) or {}
	local few = ns.CardMatch ~= nil and ns.CardMatch.Missing(cards) > 0 and all <= COLS
	local only = Cards.nearby and not few and #near > 0
	frame.near:SetShown(#near > 0 and (few or only))
	FillNear(frame.near, near, only and TOP or n == 0 and 236 or TOP + math.ceil(n / COLS) * ROW_H)
	frame.nearby:SetShown(#near > 0 and not few)
	frame.nearby:SetText(only and "Your cards" or "Closest sets")
	-- WHAT: The filter row stays while a filter hides every card. WHY: It's the way back.
	for _, b in ipairs(frame.chips) do b:SetShown(all > 0 and not only); ns.Album.SelectChip(b, b.value == choice.armor) end
	frame.sort:SetShown(all > 0 and not only)
	frame.sort:SetText("Sort: " .. SORT_TEXT[choice.sort])
	-- WHAT: Why there are no cards. WHY: An empty tab must say how to get one, or that the sets are still being built.
	frame.message:SetText((n > 0 or only) and "" or all > 0 and "None of your cards are of this armour type yet." or why or ("No cards yet. Finish a set of " .. ns.People.MIN_ITEMS
		.. " or more items, and the person who wears it shows here." .. (few and " You need " .. ns.CardMatch.HAND .. " cards to play." or "")))
	frame.scroll:SetShown(n > 0 and not only)
	frame.whole:SetShown(n > 0)
	frame.content:SetHeight(math.max(1, math.ceil(n / COLS) * ROW_H + 4))
	Layout(frame)
	if n > 0 then Show(frame, Cards.Pick(frame.list, Cards.key)) end
end

ns.RegisterPage({ id = "cards", title = "Cards", Build = Build, Refresh = Refresh })
