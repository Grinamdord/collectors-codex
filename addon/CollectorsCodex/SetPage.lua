-- Collector's Codex: the page for one set, opened by clicking an Album tile or the set-progress popup.
-- WHAT: The set's name, armour and level, a progress bar, the current character wearing only the set's pieces on a
--       model that turns when dragged, and every piece: icon, name, slot, owned or missing, and where it comes from.
-- WHY:  Issue #20 (owner, 2026-12-09): a set should have a page of its own, showing what it looks like on the
--       character and what is still missing. It has no tab: it's reached from a set, and the back button ("< Album", "< Here") returns
--       to the page it was opened from.
local _, ns = ...
local SetPage = {}
ns.SetPage = SetPage

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: Readable slot names for GAH's equip slots (INVTYPE_ removed).
local SLOTS = {
	HEAD = "Head", NECK = "Neck", SHOULDER = "Shoulder", CLOAK = "Back", CHEST = "Chest", ROBE = "Chest",
	BODY = "Shirt", TABARD = "Tabard", WRIST = "Wrist", HAND = "Hands", WAIST = "Waist", LEGS = "Legs", FEET = "Feet",
	FINGER = "Finger", TRINKET = "Trinket", WEAPON = "One-hand", ["2HWEAPON"] = "Two-hand",
	WEAPONMAINHAND = "Main hand", WEAPONOFFHAND = "Off hand", SHIELD = "Shield", HOLDABLE = "Held in off hand",
	RANGED = "Ranged", RANGEDRIGHT = "Ranged", THROWN = "Thrown", RELIC = "Relic",
}

-- WHAT: A slot's readable name; an unknown slot shows as GAH saved it, a missing one as "".
function SetPage.SlotName(e) return SLOTS[e] or (type(e) == "string" and e:lower() or "") end

-- WHAT: One row per piece, in the set's slot order: { id, name, slot, hasLook, owned, source, grade, obtained, at }.
--       `source` is the first of GAH's source paths, or "Source unknown". For an owned piece with a saved grade in
--       `records` ({ [itemID] = record }): `grade` ("82 Superb"), `obtained` ("Free roll") and `at` (when it was
--       rolled); otherwise nil.
-- WHY:  Owned uses the same rule as the Album's count (`mode`), so the page and the tile agree. Pieces without an
--       appearance (rings, trinkets) are listed but can't be owned or worn on the model. PRD story 21: the grade
--       comes with how the piece was obtained.
function SetPage.Rows(s, mode, records)
	local rows = {}
	for i, p in ipairs(s.pieces) do
		local hasLook = p.ap ~= nil
		local owned = hasLook and ns.SetCatalogue.IsCollected(p, mode) or false
		local r = owned and records and records[p.id] or nil
		rows[i] = {
			id = p.id, name = p.n or "?", slot = SetPage.SlotName(p.e), hasLook = hasLook, owned = owned,
			source = type(p.from) == "table" and p.from[1] or "Source unknown",
			grade = r and ns.Grades.Text(r) or nil,
			obtained = r and (ns.Grades.SOURCES[r.src] or r.src) or nil,
			at = r and r.best or nil,
		}
		-- WHAT: The luck of an owned piece dropped by a rare or boss (#9): the sentence and its short word.
		-- WHY:  Shown beside the grade and in the tooltip; other pieces have no luck record, so these stay nil.
		local l = owned and ns.Luck and ns.Luck.Of(p.id) or nil
		if l then rows[i].luck, rows[i].luckWord = ns.Luck.Text(l), ns.Luck.Word(l) end
	end
	return rows
end

-- WHAT: The header: name, "Cloth, level 29–33" (plus "(estimated)"), the count text, the bar's fill, and the grade
--       line (Album.GradeLine, "" when nothing is graded) with its edition. `g` is the set's grade summary, or nil.
function SetPage.Header(s, g)
	local card = ns.Album.Card(s, g)
	return {
		name = s.name,
		info = card.armor .. ", " .. card.level:lower() .. (s.levelGuessed and " (estimated)" or ""),
		count = card.finished and "Complete" or (s.collected .. " / " .. s.total .. " pieces"),
		fill = card.fill, finished = card.finished,
		grade = ns.Album.GradeLine(g) or "", edition = card.edition,
		-- WHAT: The set's realm record line, or "No realm record yet". WHY: PRD story 29 (#12); "" without Records.lua.
		record = ns.Records and (ns.Records.Line(s.key) or "No realm record yet") or "",
		recordShort = ns.Records and ns.Records.ShortLine(s.key) or nil,
	}
end

-- WHAT: The set with this key in the catalogue, or nil.
function SetPage.Find(cat, key)
	for _, s in ipairs(cat and cat.sets or {}) do if s.key == key then return s end end
	return nil
end

-- WHAT: The slots each "Hide" choice leaves off the model. WHY: GAH saves slots without INVTYPE_ (HEAD, CLOAK).
local HIDE_SLOTS = { hideHelm = "HEAD", hideCape = "CLOAK" }

-- WHAT: The page's saved choices (hide helm, hide cape), created with defaults (both shown).
-- WHY:  Saved account-wide so the model looks the same on every set and after a reload (owner request, #20).
function SetPage.Settings()
	local db = ns.InitDB()
	db.setPage = db.setPage or {}
	local p = db.setPage
	-- WHAT: Anything not true counts as false. WHY: Old or hand-edited saved data can't break the page.
	for key in pairs(HIDE_SLOTS) do p[key] = p[key] == true end
	return p
end

-- WHAT: The pieces to put on the model: those with a look, minus the helm or cape when hidden.
-- WHY:  The model is undressed first, so leaving a piece out shows the slot empty, as the game's own "hide" does.
function SetPage.Worn(s, settings)
	local hidden = {}
	for key, slot in pairs(HIDE_SLOTS) do if settings and settings[key] then hidden[slot] = true end end
	local worn = {}
	for _, p in ipairs(s.pieces) do
		if p.ap ~= nil and p.id and not hidden[p.e] then worn[#worn + 1] = p end
	end
	return worn
end

-- WHAT: The page the back button returns to: { id, title }. WHY: Starts as the Album, where sets were first reached.
SetPage.back = { id = "album", title = "Album" }

-- WHAT: Opens the window on one set's page, remembering the page it was opened from for the back button.
-- WHY:  Called by Album tiles, the Card's best sets, the Here page and the set-progress popup; "< Here" should lead
--       back to Here, not the Album. From the popup (window closed) or from the set page itself, it goes to the Album.
function ns.ShowSet(key)
	-- WHAT: Two plain assignments, not `a and f()`. WHY: `and` keeps only f's first result, which dropped the title.
	local id, title
	if ns.CurrentPage then id, title = ns.CurrentPage() end
	if id and id ~= "set" then SetPage.back = { id = id, title = title }
	elseif not id then SetPage.back = { id = "album", title = "Album" } end
	SetPage.key = key
	ns.OpenPage("set")
end

-- ---------------------------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------------------------

local MODEL_W, ROW_H, RIGHT_X = 290, 36, 304
local GOLD = ns.C.GOLD -- (the shared gold, ns.C in Core.lua, #29)
local NO_MODEL = "The character model isn't available on this client."

-- WHAT: A dark panel with a thin border. WHY: Same look as the Album's sidebar; shared with the Wardrobe (#8).
function SetPage.Panel(parent)
	local f = CreateFrame("Frame", nil, parent)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0.06, 0.06, 0.06, 0.85)
	-- WHAT: The shared border, in the panel grey. WHY: One border helper for every page (#21).
	ns.UI.Paint(ns.UI.Border(f), { 0.32, 0.30, 0.26 })
	return f
end

-- WHAT: Puts the current character on the model, undressed, wearing the set's pieces that have a look (minus a
--       hidden helm or cape). Returns false when the model can't do it.
-- WHY:  pcall, because try-on support differs between clients; a failure shows the "not available" text instead of
--       an error. Shared with the Wardrobe (#8), so both pages dress the model the same way.
function SetPage.Dress(model, s)
	local worn = SetPage.Worn(s, SetPage.Settings())
	local ok = pcall(function()
		model:SetUnit("player")
		-- WHAT: Put the zoom back. WHY: SetUnit resets the camera; browsing sets shouldn't undo the player's zoom.
		if model.zoom and model.SetPortraitZoom then model:SetPortraitZoom(model.zoom) end
		model:Undress()
		-- WHAT: A transmog-set piece is tried on by its source number, a scan piece by its item.
		-- WHY:  A Heroic look can share its item number with Normal; the item alone would show the Normal look (#42).
		for _, p in ipairs(worn) do model:TryOn(p.src or ("item:" .. p.id)) end
	end)
	return ok
end

-- WHAT: The model's zoom: 0 is the whole character, MAX_ZOOM the closest (head and shoulders); each wheel notch moves
--       ZOOM_STEP. WHY: The same range the game's own dressing room allows for a player model.
SetPage.MAX_ZOOM, SetPage.ZOOM_STEP = 0.7, 0.1

-- WHAT: The zoom after one wheel turn (`delta` +1 in, -1 out), kept between 0 and MAX_ZOOM.
-- WHY:  Pure, so the limits are tested; rounded to two places so repeated steps don't drift (0.1 isn't exact in floats).
function SetPage.Zoom(zoom, delta)
	local z = (zoom or 0) + (delta or 0) * SetPage.ZOOM_STEP
	z = math.max(0, math.min(SetPage.MAX_ZOOM, z))
	return math.floor(z * 100 + 0.5) / 100
end

-- WHAT: Makes the model: a DressUpModel that turns while dragged with the left mouse button and zooms with the mouse
--       wheel. nil if the client can't.
local function NewModel(parent)
	-- WHAT: pcall around CreateFrame. WHY: A client without DressUpModel errors here; the page then says so instead.
	local ok, model = pcall(CreateFrame, "DressUpModel", nil, parent)
	if not ok or not model then return nil end
	model:SetPoint("TOPLEFT", 4, -4)
	model:SetPoint("BOTTOMRIGHT", -4, 20)
	model:EnableMouse(true)
	-- WHAT: Drag left/right to turn. WHY: Lets the set be seen from the back and sides.
	model:SetScript("OnMouseDown", function(self, button) if button == "LeftButton" then self.dragX = GetCursorPosition() end end)
	model:SetScript("OnMouseUp", function(self) self.dragX = nil end)
	model:SetScript("OnUpdate", function(self)
		if not self.dragX then return end
		local x = GetCursorPosition()
		self:SetFacing((self:GetFacing() or 0) + (x - self.dragX) * 0.01)
		self.dragX = x
	end)
	-- WHAT: Mouse wheel zooms in and out (owner request, #8). The zoom is kept on the model, so it survives a redress.
	-- WHY:  pcall: SetPortraitZoom is how the game's dressing room zooms, but a client without it shouldn't error.
	model.zoom = 0
	model:EnableMouseWheel(true)
	model:SetScript("OnMouseWheel", function(self, delta)
		self.zoom = SetPage.Zoom(self.zoom, delta)
		pcall(self.SetPortraitZoom, self, self.zoom)
	end)
	return model
end

-- WHAT: Fills a model panel (`side`, `width` wide): the model, the "Drag to turn" hint and the "not available" text,
--       kept on the page frame as frame.model, frame.hint and frame.noModel for SetPage.ShowModel.
-- WHY:  The set page and the Wardrobe (#8) show the same model; one builder keeps them alike.
function SetPage.AddModel(frame, side, width)
	frame.model = NewModel(side)
	frame.hint = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.hint:SetPoint("BOTTOM", 0, 6)
	frame.hint:SetText("Drag to turn, scroll to zoom")
	frame.noModel = side:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	frame.noModel:SetPoint("CENTER")
	frame.noModel:SetWidth(width - 30)
	frame.noModel:SetText(NO_MODEL)
end

-- WHAT: The Codex line added under a piece's item tooltip: "Collector's Codex: 82 Superb, free roll, 2026-12-15",
--       or nil when the piece has no grade.
-- WHY:  The tooltip is where players look at an item; it carries the grade, band and how it was obtained (issue #4).
--       A piece with luck (#9) adds it: "... 2026-12-15 · dropped in 3 kills, expected 20: lucky".
function SetPage.TooltipLine(row)
	if not row.grade then return nil end
	return "Collector's Codex: " .. row.grade .. ", " .. row.obtained:lower() .. (row.at and (", " .. date("%Y-%m-%d", row.at)) or "")
		.. (row.luck and (ns.C.DOT .. row.luck) or "")
end

-- WHAT: The game's item tooltip for a piece row, plus the Codex grade line. WHY: Shows the real item, as in bags.
--       Shared with the Wardrobe's piece list (#8): a row needs .itemID and .data (a SetPage.Rows row).
function SetPage.RowTooltip(row)
	if not row.itemID or not GameTooltip then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	if GameTooltip.SetItemByID then GameTooltip:SetItemByID(row.itemID) else GameTooltip:SetHyperlink("item:" .. row.itemID) end
	-- WHAT: Only without the item-tooltip hook (Luck.lua). WHY: With it, every item tooltip already gets this line.
	local line = row.data and not (ns.Luck and ns.Luck.hooked) and SetPage.TooltipLine(row.data)
	if line then GameTooltip:AddLine(line, 1, 0.82, 0) end
	GameTooltip:Show()
end

-- WHAT: Makes one piece row: icon, name, slot (right), source (second line).
local function NewRow(parent, i, width)
	local r = CreateFrame("Frame", nil, parent)
	r:SetSize(width, ROW_H)
	r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(28, 28)
	r.icon:SetPoint("TOPLEFT", 2, -4)
	r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	r.name:SetPoint("TOPLEFT", 38, -4)
	r.name:SetWidth(width - 38 - 110)
	r.name:SetJustifyH("LEFT")
	r.name:SetWordWrap(false)
	r.slot = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	r.slot:SetPoint("TOPRIGHT", -4, -6)
	r.source = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	r.source:SetPoint("TOPLEFT", 38, -20)
	r.source:SetWidth(width - 42 - 130)
	r.source:SetJustifyH("LEFT")
	r.source:SetWordWrap(false)
	-- WHAT: The piece's grade, right-aligned on the second line. WHY: Lines up the grades down the list.
	r.grade = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	r.grade:SetPoint("TOPRIGHT", -4, -20)
	r:EnableMouse(true)
	r:SetScript("OnEnter", SetPage.RowTooltip)
	r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	return r
end

-- WHAT: A piece row's icon and name: green name when owned, faded grey icon and name when missing; keeps the item
--       number and the row's data for the tooltip.
-- WHY:  The set page and the Wardrobe mark pieces the same way (#25); one copy keeps them from drifting apart.
function SetPage.FillPieceIcon(r, row)
	r.itemID, r.data = row.id, row
	r.icon:SetTexture(ns.Album.ItemIcon(row.id))
	r.icon:SetDesaturated(not row.owned)
	r.icon:SetAlpha(row.owned and 1 or 0.5)
	r.name:SetText(row.name)
	if row.owned then r.name:SetTextColor(0.3, 1, 0.3) else r.name:SetTextColor(0.65, 0.65, 0.65) end
end

-- WHAT: A set's header widgets from SetPage.Header's `h`: the name (gold when finished), the grade line in the
--       edition's colour (gold while unfinished), the count, and the fill bar `barW` wide at most (gold when finished).
-- WHY:  The set page and the Wardrobe's details column show the same header (#25); each keeps its own info line.
function SetPage.FillHeader(w, h, barW)
	w.name:SetText(h.name)
	if h.finished then w.name:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) else w.name:SetTextColor(1, 1, 1) end
	local ec = ns.Album.EDITION_COLOURS[h.edition] or GOLD
	w.grade:SetText(h.grade)
	w.grade:SetTextColor(ec[1], ec[2], ec[3])
	w.count:SetText(h.count)
	w.fill:SetWidth(math.max(1, barW * h.fill))
	if h.finished then w.fill:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1) else w.fill:SetColorTexture(0.2, 0.75, 0.3, 1) end
end

-- WHAT: Fills one row: the shared icon and name, the slot ("no appearance" for jewellery), source and grade.
local function FillRow(r, row)
	SetPage.FillPieceIcon(r, row)
	r.slot:SetText(row.hasLook and row.slot or (row.slot .. ", no appearance"))
	-- WHAT: "Free roll · World Drop > Cloth" for a graded piece. WHY: How it was obtained, then where it comes from.
	r.source:SetText(row.obtained and (row.obtained .. ns.C.DOT .. row.source) or row.source)
	-- WHAT: "82 Superb · lucky" for a piece with luck (#9). WHY: The owner wanted luck beside the piece's grade.
	r.grade:SetText((row.grade or "") .. (row.grade and row.luckWord and (ns.C.DOT .. row.luckWord) or ""))
	r:Show()
end

-- WHAT: Makes one "Hide …" checkbox for a saved setting at (x, y) on the page; clicking it saves the choice and
--       dresses the shown set (frame.set) again.
-- WHY:  A plain CheckButton with its own label, so it doesn't depend on which label field the template has. Shared
--       with the Wardrobe (#8): the choice is saved once, so both pages' models match.
function SetPage.NewHideBox(frame, x, key, label, y)
	local box = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
	box:SetSize(22, 22)
	box:SetPoint("TOPLEFT", x, y or 0)
	box.label = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	box.label:SetPoint("LEFT", box, "RIGHT", 1, 0)
	box.label:SetText(label)
	box:SetScript("OnClick", function(self)
		SetPage.Settings()[key] = self:GetChecked() and true or false
		-- WHAT: Redress the shown set. WHY: The change shows at once, without reopening the page.
		if frame.set and frame.model and frame.model:IsShown() then SetPage.Dress(frame.model, frame.set) end
	end)
	frame.hideBoxes = frame.hideBoxes or {}
	frame.hideBoxes[key] = box
	return box
end

-- WHAT: Ticks the hide boxes from the saved choices. WHY: Another page may have changed them since this one was shown.
function SetPage.TickHideBoxes(frame)
	local settings = SetPage.Settings()
	for key, box in pairs(frame.hideBoxes or {}) do box:SetChecked(settings[key]) end
end

-- WHAT: Builds the page's widgets (once): back button, hide boxes, model panel, header, bar and the piece list.
local function Build(frame)
	local back = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	back:SetSize(100, 22)
	back:SetPoint("TOPLEFT", 0, 0)
	back:SetText("< Album")
	-- WHAT: Back to the page the set was opened from, as it was. WHY: The Album keeps its group, filters, search and
	--       scroll while hidden; the Card and Here pages simply refresh.
	back:SetScript("OnClick", function() ns.ShowPage(SetPage.back.id) end)
	frame.back = back
	-- WHAT: "Hide helm" and "Hide cape" beside the back button, above the model they change. WHY: Owner request (#20).
	SetPage.NewHideBox(frame, 112, "hideHelm", "Hide helm")
	SetPage.NewHideBox(frame, 200, "hideCape", "Hide cape")

	local side = SetPage.Panel(frame)
	side:SetPoint("TOPLEFT", 0, -30)
	side:SetPoint("BOTTOMLEFT", 0, 0)
	side:SetWidth(MODEL_W)
	SetPage.AddModel(frame, side, MODEL_W)

	frame.name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.name:SetPoint("TOPLEFT", RIGHT_X, -30)
	frame.name:SetPoint("RIGHT", -4, 0)
	frame.name:SetJustifyH("LEFT")
	frame.info = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.info:SetPoint("TOPLEFT", RIGHT_X, -54)
	-- WHAT: The set's grade line, right of the armour and level. WHY: The set's grade sits with its other facts.
	frame.grade = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.grade:SetPoint("TOPRIGHT", -30, -54)
	local track = frame:CreateTexture(nil, "ARTWORK")
	track:SetColorTexture(0.22, 0.21, 0.19, 1)
	track:SetPoint("TOPLEFT", RIGHT_X, -78)
	track:SetSize(300, 10)
	frame.fill = frame:CreateTexture(nil, "OVERLAY")
	frame.fill:SetPoint("LEFT", track, "LEFT", 0, 0)
	frame.fill:SetHeight(10)
	frame.count = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.count:SetPoint("LEFT", track, "RIGHT", 10, 0)
	-- WHAT: The realm record line under the bar. WHY: PRD story 29: holder, grade and date of the set's record (#12).
	frame.record = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.record:SetPoint("TOPLEFT", RIGHT_X, -96)
	frame.record:SetTextColor(0.5, 0.8, 1)

	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", RIGHT_X, -114)
	scroll:SetPoint("BOTTOMRIGHT", -26, 0)
	frame.content = CreateFrame("Frame", nil, scroll)
	frame.content:SetSize(460, 1)
	scroll:SetScrollChild(frame.content)
	frame.scroll = scroll
	frame.rows = {}
end

-- WHAT: Shows the model dressed in the set, or the "not available" text. The page keeps the shown set in frame.set.
-- WHY:  Shared with the Wardrobe (#8), where clicking a set redresses the model without leaving the page.
function SetPage.ShowModel(frame, s)
	local ok = frame.model and SetPage.Dress(frame.model, s)
	if frame.model then frame.model:SetShown(ok and true or false) end
	frame.hint:SetShown(ok and true or false)
	frame.noModel:SetShown(not ok)
	-- WHAT: Dress again a moment later, if the same set is still shown on a visible page.
	-- WHY:  The character model loads in the background; items tried on before it has loaded can be lost. frame.set,
	--       not SetPage.key, so it works on any page that shows a model; a quick click to another set isn't undone.
	if ok and C_Timer then
		C_Timer.After(0.3, function() if frame.set == s and frame:IsShown() then SetPage.Dress(frame.model, s) end end)
	end
end

-- WHAT: Fills the page for the chosen set (SetPage.key). WHY: Called each time it is shown.
local function Refresh(frame)
	local cat, why = ns.Album.Data(true)
	local s = SetPage.Find(cat, SetPage.key)
	-- WHAT: The back button names the page it returns to ("< Here"). WHY: Says where it leads before it's clicked.
	frame.back:SetText("< " .. SetPage.back.title)
	-- WHAT: Remember the shown set, and tick the boxes from the saved choices. WHY: The boxes redress this set.
	frame.set = s
	SetPage.TickHideBoxes(frame)
	if not s then
		-- WHAT: Without a set list, the reason ("Building sets..."). WHY: The set isn't gone; the page fills in when
		--       the build ends (#45).
		frame.name:SetText(cat and "Set not found" or why)
		frame.info:SetText(cat and "Open it again from the Album." or "")
		frame.grade:SetText("")
		frame.count:SetText("")
		frame.record:SetText("")
		frame.fill:SetWidth(1)
		for _, r in ipairs(frame.rows) do r:Hide() end
		if frame.model then frame.model:Hide() end
		frame.hint:Hide(); frame.noModel:Hide()
		return
	end
	local h = SetPage.Header(s, ns.Album.GradeOf(s, cat.mode))
	-- WHAT: Name, grade in the edition's colour, count and a 300-wide fill bar. WHY: Matches the Album tile and tooltip.
	SetPage.FillHeader(frame, h, 300)
	frame.info:SetText(h.info)
	frame.record:SetText(h.record)
	-- WHAT: The saved grades, when the grade engine is loaded. WHY: Without it the rows simply show no grades.
	local rows = SetPage.Rows(s, cat.mode, ns.Grades and ns.Grades.DB().pieces or nil)
	for i, row in ipairs(rows) do
		frame.rows[i] = frame.rows[i] or NewRow(frame.content, i, 460)
		FillRow(frame.rows[i], row)
	end
	for i = #rows + 1, #frame.rows do frame.rows[i]:Hide() end
	frame.content:SetHeight(math.max(1, #rows * ROW_H))
	frame.scroll:SetVerticalScroll(0)
	SetPage.ShowModel(frame, s)
end

ns.RegisterPage({ id = "set", title = "Set", noTab = true, Build = Build, Refresh = Refresh })
