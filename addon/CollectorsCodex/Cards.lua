-- Collector's Codex: the Cards tab (PRD-004 #53).
-- WHAT: One card for each finished set of five or more items: the painted person who wears it. Small cards on the left;
--       pointing at one shows the whole card on the right, and a click opens its set's page.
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

-- WHAT: The cards the sets give: a list of { set, person, edition, grade }, lowest set level first, then by name.
--       `gradeOf` gives a set's grade summary. `person` is nil for a set nobody is written for yet.
-- WHY:  Worked out on every showing and never saved, so the cards always match the sets that are finished.
function Cards.List(sets, gradeOf)
	local out = {}
	for _, s in ipairs(sets) do
		if ns.People.GivesCard(s) then
			local g = gradeOf(s)
			out[#out + 1] = { set = s, person = ns.People.Of(s), edition = g and g.edition, grade = g and g.grade }
		end
	end
	table.sort(out, function(a, b)
		local la, lb = ns.Album.SetLevel(a.set), ns.Album.SetLevel(b.set)
		if la ~= lb then return la < lb end
		if a.set.name ~= b.set.name then return a.set.name < b.set.name end
		return a.set.key < b.set.key
	end)
	return out
end

-- WHAT: A card's pictures: body, badge, the two frames, and the painting (nil without a person).
-- WHY:  The body's colour tells the armour type and the metal the edition. A finished set without a graded piece has no
--       edition yet and gets the plainest metal.
function Cards.Art(card)
	local armor = card.set.armor and ns.SetCatalogue.ARMOR[card.set.armor]
	armor = (armor or "any"):lower()
	local edition = (card.edition or "Bronze"):lower()
	return {
		body = MEDIA .. "body-" .. armor .. ".jpg", badge = MEDIA .. "badge-" .. armor .. ".png",
		frame = MEDIA .. "frame-" .. edition .. ".png", tile = MEDIA .. "tile-" .. edition .. ".png",
		painting = card.person and (MEDIA .. card.person.art .. ".jpg") or nil,
	}
end

-- WHAT: A card's texts: title, the set's name with armour type and level, the edition and grade, how many items, the line.
-- WHY:  A set without a person shows its own name as the title, so the card still says what it is.
function Cards.Texts(card)
	local s, p = card.set, card.person
	local a = ns.Album.Card(s)
	return {
		title = p and p.role or s.name,
		set = (p and s.name .. DOT or "") .. a.armor .. DOT .. a.level,
		grade = card.edition and (card.edition .. " edition" .. DOT .. "grade " .. card.grade) or "Not graded yet",
		items = #s.pieces .. " items, all collected",
		line = p and p.line or "Nobody has been painted for this set yet.",
	}
end

-- WHAT: The line above the cards.
function Cards.Summary(n)
	if n == 0 then return "" end
	return (n == 1 and "1 card" or n .. " cards") .. " from your finished sets" .. DOT .. "click a card to open its set"
end

-- WHAT: The card with set key `key`, else the first one. WHY: The whole card stays on the one last pointed at.
function Cards.Pick(list, key)
	for _, c in ipairs(list) do if c.set.key == key then return c end end
	return list[1]
end

-- ---------------------------------------------------------------------------------------------
-- The whole card
-- ---------------------------------------------------------------------------------------------

-- WHAT: The card design's own size; every place on it below is in these units.
-- WHY:  The pictures were drawn at this size, so texts land on their plates at any size of card.
local W, H = 630, 880

-- WHAT: One line or block of text on the card, centred on design point x, with its top at y and `width` wide.
local function Text(f, font, x, y, width, colour)
	local t = f:CreateFontString(nil, "OVERLAY", font)
	t:SetPoint("TOP", f, "TOPLEFT", x * f.k, -y * f.k)
	t:SetWidth(width * f.k)
	t:SetTextColor(colour[1], colour[2], colour[3])
	return t
end

-- WHAT: A picture on the card at design place x, y, w, h.
local function Picture(f, layer, x, y, w, h)
	local t = f:CreateTexture(nil, layer)
	t:SetPoint("TOPLEFT", x * f.k, -y * f.k)
	t:SetSize(w * f.k, h * f.k)
	return t
end

-- WHAT: An empty whole card, `width` wide. Cards.Fill puts a card on it.
-- WHY:  The match board will show the same card on pointing, so it's made by a function and not inside the page.
function Cards.New(parent, width)
	local f = CreateFrame("Frame", nil, parent)
	f.k = width / W
	f:SetSize(width, H * f.k)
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
	f.grade = Text(f, "GameFontNormal", 315, 580, 480, { 0.29, 0.11, 0.05 })
	f.items = Text(f, "GameFontHighlight", 315, 622, 480, { 0.2, 0.12, 0.06 })
	f.line = Text(f, "GameFontNormal", 315, 705, 470, { 0.2, 0.1, 0.05 })
	-- WHAT: No shadow on the parchment. WHY: The fonts' black shadow blurs dark text on light paper.
	for _, t in ipairs({ f.grade, f.items, f.line }) do t:SetShadowOffset(0, 0) end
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
	f.title:SetText(t.title); f.set:SetText(t.set); f.grade:SetText(t.grade); f.items:SetText(t.items); f.line:SetText(t.line)
end

-- ---------------------------------------------------------------------------------------------
-- The page
-- ---------------------------------------------------------------------------------------------

-- WHAT: The grid's sizes, and the whole card's width at the right.
local COLS, TILE, GAP, ROW_H = 4, 100, 8, 140
local GRID_W, CARD_W = COLS * (TILE + GAP), 330
local TOP = 26 -- WHAT: Room for the summary line above the grid.
-- WHAT: Tile rows kept as frames. WHY: Under four rows fit the page; one spare covers a part-scrolled view.
local POOL_ROWS = 5

-- WHAT: Shows one card whole and marks its tile.
local function Show(frame, card)
	Cards.key = card.set.key
	Cards.Fill(frame.whole, card)
	for _, b in ipairs(frame.tiles) do b.glow:SetShown(b.card ~= nil and b.card.set.key == Cards.key) end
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
	b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.name:SetPoint("TOP", b, "TOP", 0, -TILE - 4)
	b.name:SetWidth(TILE + 4)
	b:SetScript("OnEnter", function(self) if self.card then Show(frame, self.card) end end)
	-- WHAT: Opens the set's page, whose back button then leads here. WHY: The pieces and grades behind the card are there.
	b:SetScript("OnClick", function(self) if self.card and ns.ShowSet then ns.ShowSet(self.card.set.key) end end)
	return b
end

-- WHAT: Fills one small card.
local function FillTile(b, card)
	local art = Cards.Art(card)
	b.card = card
	b.metal:SetTexture(art.tile)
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
	b.glow:SetShown(card.set.key == Cards.key)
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

-- WHAT: Builds the page's widgets (once).
local function Build(frame)
	frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.summary:SetPoint("TOPLEFT", 6, -6)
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
	frame.whole:SetPoint("TOPRIGHT", -4, -TOP)
end

-- WHAT: Fills the page. WHY: Called on every showing; the sets are re-checked with ATT, so a set finished a moment ago
--       has its card.
local function Refresh(frame)
	local cat, why = ns.Album.Data()
	frame.list = cat and Cards.List(cat.sets, function(s) return ns.Album.GradeOf(s, cat.mode) end) or {}
	local n = #frame.list
	frame.summary:SetText(Cards.Summary(n))
	-- WHAT: Why there are no cards. WHY: An empty tab must say how to get one, or that the sets are still being built.
	frame.message:SetText(n > 0 and "" or why or ("No cards yet. Finish a set of " .. ns.People.MIN_ITEMS
		.. " or more items, and the person who wears it shows here."))
	frame.scroll:SetShown(n > 0)
	frame.whole:SetShown(n > 0)
	frame.content:SetHeight(math.max(1, math.ceil(n / COLS) * ROW_H + 4))
	Layout(frame)
	if n > 0 then Show(frame, Cards.Pick(frame.list, Cards.key)) end
end

ns.RegisterPage({ id = "cards", title = "Cards", Build = Build, Refresh = Refresh })
