-- Collector's Codex: the Wardrobe page. Flip through sets on the character, one click per look.
-- WHAT: Three columns: a filterable list of sets (the Album's own filters and sort, shared with it), the current
--       character on a large model wearing the chosen set, and the set's facts and pieces, owned and missing marked.
-- WHY:  PRD-001 story 39 (issue #8): see a set before chasing it. The Album and the set page already show one set at a
--       time; the Wardrobe is for browsing looks quickly (owner, 2026-12-21): clicking a set redresses the model
--       without leaving the page. Filters are shared with the Album so both pages show the same sets.
local _, ns = ...
local Wardrobe = {}
ns.Wardrobe = Wardrobe

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The sets to list: the Album's filter and sort with its saved choices `a` (armor, level, show, sort), `reach`
--       (Album.ReachLevel), this page's search text and the expansion in force (Album.ExpansionChoice; nil means all).
-- WHY:  The same function and the same saved choices as the Album, so "same filters as the Album" holds exactly.
function Wardrobe.List(sets, a, reach, search, expansion)
	local list = ns.Album.Filter(sets or {}, { armor = a.armor, level = a.level, show = a.show, reach = reach, search = search,
		expansion = expansion })
	return ns.Album.Sort(list, a.sort)
end

-- WHAT: The chosen set and its place in `list`: the set with `key` if still listed, else the first; nil when empty.
-- WHY:  A filter change can hide the chosen set; the model then shows the first listed set instead of nothing.
function Wardrobe.Pick(list, key)
	for i, s in ipairs(list) do if s.key == key then return s, i end end
	if list[1] then return list[1], 1 end
	return nil
end

-- WHAT: What one list row shows: name, "3/6", state ("finished", "started", "none") and the edition (finished and
--       graded sets only). `g` is the set's grade summary (Album.GradeOf), or nil.
-- WHY:  A row is narrow, so the count is short; the colour (from the state and edition) matches the Album's tiles.
function Wardrobe.RowLook(s, g)
	local card = ns.Album.Card(s, g)
	local state = card.finished and "finished" or (s.collected > 0 and "started" or "none")
	return { name = s.name, count = s.collected .. "/" .. s.total, state = state, edition = card.edition }
end

-- WHAT: The line over the piece list: "3 owned, 3 missing", plus ", 1 without a look" for rings and trinkets.
--       `rows` are SetPage.Rows rows.
-- WHY:  Says at a glance how much of the set is left; pieces without a look can't be owned, so they're counted apart.
function Wardrobe.PieceSummary(rows)
	local owned, missing, noLook = 0, 0, 0
	for _, r in ipairs(rows) do
		if not r.hasLook then noLook = noLook + 1
		elseif r.owned then owned = owned + 1
		else missing = missing + 1 end
	end
	local text = owned .. " owned, " .. missing .. " missing"
	if noLook > 0 then text = text .. ", " .. noLook .. " without a look" end
	return text
end

-- WHAT: The session's chosen set key. WHY: The Wardrobe reopens on the set last looked at, until a /reload.
Wardrobe.key = nil

-- ---------------------------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------------------------

-- WHAT: Layout: list column, model column, details column, left to right across the 800-wide page.
local LIST_W, MODEL_X, MODEL_W, RIGHT_X, RIGHT_W = 250, 258, 250, 518, 256
local ROW_H, PIECE_H = 20, 24
local LIST_TOP = 98 -- WHAT: Where the set list starts, under the search box, the four buttons and the summary.
-- WHAT: List rows kept as frames. WHY: The list shows about 20 rows; pooling keeps 500+ sets light, as in the Album.
local POOL = 24
local GOLD = ns.C.GOLD -- (the shared gold, ns.C in Core.lua, #29)
-- WHAT: The buttons over the list, in two rows of two: each cycles one of the Album's controls.
local CONTROLS = { { "level", "armor" }, { "show", "sort" } }

-- WHAT: The colour of a row's name: the edition's (gold until graded) when finished, white started, grey not started.
-- WHY:  The same three looks as the Album's tiles, so a set reads the same on both pages.
local function RowColour(look)
	if look.state == "finished" then return ns.Album.EDITION_COLOURS[look.edition] or GOLD end
	if look.state == "started" then return { 0.95, 0.95, 0.95 } end
	return { 0.55, 0.55, 0.55 }
end

-- WHAT: Redraws the page without the ATT re-check (it sets `frame.filterOnly`, read by Refresh); `toTop` scrolls the
--       list to the top.
-- WHY:  A click on a filter or a set only re-sorts what is known, so it stays instant; a new filter starts at the top.
local function Redraw(frame, toTop)
	if toTop then frame.scroll:SetVerticalScroll(0) end
	frame.filterOnly = true
	ns.ShowPage("wardrobe")
end

-- WHAT: One list row: a button with a selection background, the set's name and its count; a click chooses the set.
local function NewRow(frame)
	local b = CreateFrame("Button", nil, frame.content)
	b:SetSize(LIST_W - 24, ROW_H)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints()
	b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.name:SetPoint("LEFT", 6, 0)
	b.name:SetPoint("RIGHT", -44, 0)
	b.name:SetJustifyH("LEFT")
	b.name:SetWordWrap(false)
	b.count = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	b.count:SetPoint("RIGHT", -6, 0)
	-- WHAT: Choose this set and redraw. WHY: The model and details change; the list keeps its scroll position.
	b:SetScript("OnClick", function(self)
		if self.set then Wardrobe.key = self.set.key; Redraw(frame) end
	end)
	-- WHAT: A light lift on hover, unless it is the chosen row. WHY: Shows the row can be clicked.
	b:SetScript("OnEnter", function(self) if not self.chosen then self.bg:SetColorTexture(0.2, 0.19, 0.17, 0.9) end end)
	b:SetScript("OnLeave", function(self) if not self.chosen then self.bg:SetColorTexture(0, 0, 0, 0) end end)
	return b
end

-- WHAT: Fills one row from a set; the chosen set gets a warm background.
local function FillRow(b, s, chosen, mode)
	local look = Wardrobe.RowLook(s, ns.Album.GradeOf(s, mode))
	local c = RowColour(look)
	b.set, b.chosen = s, chosen
	b.name:SetText(look.name)
	b.name:SetTextColor(c[1], c[2], c[3])
	b.count:SetText(look.count)
	if chosen then b.bg:SetColorTexture(0.30, 0.24, 0.08, 0.95) else b.bg:SetColorTexture(0, 0, 0, 0) end
end

-- WHAT: Places the pooled rows on the part of the list in view. WHY: Only visible rows are drawn (see POOL).
local function Layout(frame)
	local list = frame.list or {}
	local first = math.floor((frame.scroll:GetVerticalScroll() or 0) / ROW_H)
	for j = 1, POOL do
		local b = frame.rows[j]
		local i = first + j
		local s = list[i]
		if s then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
			FillRow(b, s, frame.set == s, frame.mode)
			b:Show()
		else
			b.set = nil
			b:Hide()
		end
	end
end

-- WHAT: One piece line in the details column: icon, name (green owned, grey missing) and slot; hover shows the item.
local function NewPiece(frame, i)
	local r = CreateFrame("Frame", nil, frame.pieceContent)
	r:SetSize(RIGHT_W - 26, PIECE_H)
	r:SetPoint("TOPLEFT", 0, -(i - 1) * PIECE_H)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(20, 20)
	r.icon:SetPoint("LEFT", 2, 0)
	r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.slot = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	r.slot:SetPoint("RIGHT", -2, 0)
	r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	r.name:SetPoint("LEFT", 28, 0)
	-- WHAT: The name ends where the slot text begins. WHY: The slot can carry a luck word (#9), so its width varies.
	r.name:SetPoint("RIGHT", r.slot, "LEFT", -6, 0)
	r.name:SetJustifyH("LEFT")
	r.name:SetWordWrap(false)
	r:EnableMouse(true)
	-- WHAT: The game's item tooltip and the Codex grade line, as on the set page.
	r:SetScript("OnEnter", ns.SetPage.RowTooltip)
	r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	return r
end

-- WHAT: Fills a piece line. WHY: Same marks as the set page: green owned, faded grey missing, "no look" for jewellery.
local function FillPiece(r, row)
	-- WHAT: Icon and name marked by the set page's own helper. WHY: The two pages can't drift apart (#25).
	ns.SetPage.FillPieceIcon(r, row)
	-- WHAT: "Hands · lucky" for a piece with luck (#9). WHY: Owner wanted luck on the Wardrobe too; the tooltip has the
	--       full sentence.
	r.slot:SetText((row.hasLook and row.slot or "no look") .. (row.luckWord and (ns.C.DOT .. row.luckWord) or ""))
	r:Show()
end

-- WHAT: A small control button at (x, y), `w` wide; `onStep(step)` gets 1 on a left click and -1 on a right click.
-- WHY:  The four fixed controls and the expansion button (#43) look and click the same.
local function NewControl(frame, x, y, w, onStep)
	local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	b:SetSize(w, 22)
	b:SetPoint("TOPLEFT", x, y)
	-- WHAT: The small font. WHY: "Sort: Fewest missing" must fit half the column.
	b:SetNormalFontObject(GameFontNormalSmall)
	b:SetHighlightFontObject(GameFontHighlightSmall)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(_, mouse) onStep(mouse == "RightButton" and -1 or 1) end)
	return b
end

-- WHAT: Shows the expansion button for these `choices` (Album.Expansions), or hides it without them, and places the
--       summary and list under the buttons.
-- WHY:  The button is there exactly when the Album's chips are (ADR-010); without it the list keeps its old place.
local function FillExpansion(frame, choices, choice)
	frame.expansions = choices
	frame.expansion:SetShown(choices ~= nil)
	if choices then frame.expansion:SetText(ns.Album.Label("expansion", choice)) end
	local shift = choices and 24 or 0
	frame.summary:ClearAllPoints()
	frame.summary:SetPoint("TOPLEFT", 4, -80 - shift)
	frame.scroll:ClearAllPoints()
	frame.scroll:SetPoint("TOPLEFT", 0, -LIST_TOP - shift)
	frame.scroll:SetPoint("BOTTOMLEFT", 0, 0)
end

-- WHAT: The list column: search box, the control buttons, the summary line and the scrolling set list.
local function BuildList(frame)
	local search = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
	search:SetSize(LIST_W - 10, 22)
	search:SetPoint("TOPLEFT", 6, 0)
	search:SetAutoFocus(false)
	-- WHAT: Filter as you type. WHY: HookScript keeps the template's placeholder and clear button. The text is this
	--       page's own (not shared): the Album doesn't save its search either.
	search:HookScript("OnTextChanged", function(self)
		frame.searchText = self:GetText()
		Redraw(frame, true)
	end)
	frame.controls = {}
	for r, pair in ipairs(CONTROLS) do
		for c, key in ipairs(pair) do
			-- WHAT: Left-click the next value, right-click the one before; saved in the Album's choices.
			-- WHY:  Shared with the Album (owner, 2026-12-21), and the same click-to-cycle the Album's Sort uses.
			local b = NewControl(frame, (c - 1) * (LIST_W / 2 + 1), -4 - r * 24, LIST_W / 2 - 3, function(step)
				local a = ns.Album.Settings()
				a[key] = ns.Album.Cycle(key, a[key], step)
				Redraw(frame, true)
			end)
			b.key = key
			frame.controls[#frame.controls + 1] = b
		end
	end
	-- WHAT: The expansion button, full width under the four; it steps from the choice in force through the choices the
	--       Album's chips show. WHY: Same saved choice as the Album (ADR-010), and only expansions that have sets (#43).
	frame.expansion = NewControl(frame, 0, -76, LIST_W - 2, function(step)
		local a, A = ns.Album.Settings(), ns.Album
		a.expansion = A.Cycle("expansion", A.ExpansionChoice(a.expansion, frame.expansions), step, frame.expansions)
		Redraw(frame, true)
	end)
	frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.summary:SetWidth(LIST_W - 4)
	frame.summary:SetJustifyH("LEFT")
	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetWidth(LIST_W - 24)
	frame.content = CreateFrame("Frame", nil, scroll)
	frame.content:SetSize(LIST_W - 24, 1)
	scroll:SetScrollChild(frame.content)
	-- WHAT: Re-place the rows as the list scrolls. WHY: HookScript keeps the template's own scroll handling.
	scroll:HookScript("OnVerticalScroll", function() Layout(frame) end)
	frame.scroll = scroll
	FillExpansion(frame, nil)
	frame.rows = {}
	for i = 1, POOL do frame.rows[i] = NewRow(frame) end
end

-- WHAT: The model column: hide boxes over a panel holding the model (shared with the set page).
local function BuildModel(frame)
	ns.SetPage.NewHideBox(frame, MODEL_X, "hideHelm", "Hide helm")
	ns.SetPage.NewHideBox(frame, MODEL_X + 88, "hideCape", "Hide cape")
	local side = ns.SetPage.Panel(frame)
	side:SetPoint("TOPLEFT", MODEL_X, -28)
	side:SetPoint("BOTTOMLEFT", MODEL_X, 0)
	side:SetWidth(MODEL_W)
	ns.SetPage.AddModel(frame, side, MODEL_W)
end

-- WHAT: The details column: name, armour and level, grade, progress bar and count, the piece summary, the scrolling
--       piece list and the "Open set page" button.
local function BuildDetails(frame)
	frame.name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.name:SetPoint("TOPLEFT", RIGHT_X, 0)
	frame.name:SetWidth(RIGHT_W)
	frame.name:SetJustifyH("LEFT")
	frame.name:SetWordWrap(false)
	frame.info = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.info:SetPoint("TOPLEFT", RIGHT_X, -26)
	frame.grade = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.grade:SetPoint("TOPLEFT", RIGHT_X, -42)
	frame.grade:SetWidth(RIGHT_W)
	frame.grade:SetJustifyH("LEFT")
	local track = frame:CreateTexture(nil, "ARTWORK")
	track:SetColorTexture(0.22, 0.21, 0.19, 1)
	track:SetPoint("TOPLEFT", RIGHT_X, -62)
	track:SetSize(150, 8)
	frame.fill = frame:CreateTexture(nil, "OVERLAY")
	frame.fill:SetPoint("LEFT", track, "LEFT", 0, 0)
	frame.fill:SetHeight(8)
	frame.count = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.count:SetPoint("LEFT", track, "RIGHT", 8, 0)
	frame.pieceSummary = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.pieceSummary:SetPoint("TOPLEFT", RIGHT_X, -80)
	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", RIGHT_X, -LIST_TOP)
	scroll:SetPoint("BOTTOMRIGHT", -26, 30)
	frame.pieceContent = CreateFrame("Frame", nil, scroll)
	frame.pieceContent:SetSize(RIGHT_W - 26, 1)
	scroll:SetScrollChild(frame.pieceContent)
	frame.pieceScroll = scroll
	frame.pieces = {}
	local open = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	open:SetSize(140, 22)
	open:SetPoint("BOTTOMLEFT", RIGHT_X, 0)
	open:SetText("Open set page")
	-- WHAT: Opens the chosen set's own page; its back button then reads "< Wardrobe".
	-- WHY:  The set page has the full piece list with sources and grades, which this column has no room for.
	open:SetScript("OnClick", function() if frame.set and ns.ShowSet then ns.ShowSet(frame.set.key) end end)
	frame.open = open
end

-- WHAT: Builds the page's widgets (once).
local function Build(frame)
	BuildList(frame)
	BuildModel(frame)
	BuildDetails(frame)
end

-- WHAT: Fills the details column for set `s` (nil: clears it and shows `why`).
local function FillDetails(frame, s, mode, why)
	for _, r in ipairs(frame.pieces) do r:Hide() end
	frame.open:SetShown(s ~= nil)
	if not s then
		frame.name:SetText("No set chosen")
		frame.name:SetTextColor(1, 1, 1)
		frame.info:SetText(why or "")
		frame.grade:SetText(""); frame.count:SetText(""); frame.pieceSummary:SetText("")
		frame.fill:SetWidth(1)
		frame.pieceContent:SetHeight(1)
		return
	end
	local h = ns.SetPage.Header(s, ns.Album.GradeOf(s, mode))
	-- WHAT: Name, grade in the edition's colour, count and a 150-wide fill bar, by the set page's own helper.
	-- WHY:  Matches the Album and the set page; one copy (#25).
	ns.SetPage.FillHeader(frame, h, 150)
	-- WHAT: The short record text after the armour and level. WHY: PRD story 29 (#12); the column has no spare line.
	frame.info:SetText(h.info .. (h.recordShort and ("  |cff80ccff" .. h.recordShort .. "|r") or ""))
	local rows = ns.SetPage.Rows(s, mode, ns.Grades and ns.Grades.DB().pieces or nil)
	frame.pieceSummary:SetText(Wardrobe.PieceSummary(rows))
	for i, row in ipairs(rows) do
		frame.pieces[i] = frame.pieces[i] or NewPiece(frame, i)
		FillPiece(frame.pieces[i], row)
	end
	frame.pieceContent:SetHeight(math.max(1, #rows * PIECE_H))
	frame.pieceScroll:SetVerticalScroll(0)
end

-- WHAT: Hides the model and its texts. WHY: Nothing to wear when no set is listed.
local function HideModel(frame)
	if frame.model then frame.model:Hide() end
	frame.hint:Hide(); frame.noModel:Hide()
end

-- WHAT: Fills the page: control labels, the filtered list, the chosen set's model and details.
-- WHY:  Called on every show. Opening the tab re-checks owned pieces with ATT; clicks (filterOnly) don't. The model is
--       dressed on a full refresh and whenever the chosen set changes, not on every filter click, so turning the
--       model to look at the back isn't undone by changing a filter that keeps the same set.
local function Refresh(frame)
	local filterOnly = frame.filterOnly
	frame.filterOnly = nil
	local a = ns.Album.Settings()
	for _, b in ipairs(frame.controls) do b:SetText(ns.Album.Label(b.key, a[b.key])) end
	ns.SetPage.TickHideBoxes(frame)
	local cat, why = ns.Album.Data(filterOnly)
	if not cat then
		frame.summary:SetText(why or "")
		frame.list, frame.set = {}, nil
		FillExpansion(frame, nil)
		frame.content:SetHeight(1)
		Layout(frame)
		FillDetails(frame, nil, nil, "")
		HideModel(frame)
		return
	end
	frame.mode = cat.mode
	local highest = ns.Album.HighestLevel(ns.GahBridge.Alts(), UnitLevel and UnitLevel("player") or nil)
	local choices = ns.Album.Expansions(cat.sets)
	local expansion = ns.Album.ExpansionChoice(a.expansion, choices)
	FillExpansion(frame, choices, expansion)
	local list = Wardrobe.List(cat.sets, a, ns.Album.ReachLevel(highest), frame.searchText, expansion)
	frame.list = list
	frame.summary:SetText(ns.Album.Summary(list, cat.sets))
	frame.content:SetHeight(math.max(1, #list * ROW_H))
	local s = Wardrobe.Pick(list, Wardrobe.key)
	local changed = s ~= frame.set
	-- WHAT: Wardrobe.key is left as the player chose it. WHY: When a filter hides that set the first one stands in,
	--       and clearing the filter brings the chosen set back.
	frame.set = s
	Layout(frame)
	if not s then
		FillDetails(frame, nil, cat.mode, "No set matches these filters.")
		HideModel(frame)
		return
	end
	FillDetails(frame, s, cat.mode)
	if changed or not filterOnly then ns.SetPage.ShowModel(frame, s) end
end

ns.RegisterPage({ id = "wardrobe", title = "Wardrobe", Build = Build, Refresh = Refresh })
