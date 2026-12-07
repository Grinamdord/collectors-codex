-- Collector's Codex: the Roster page. Every alt GAH has saved (hidden ones left out), with level, class and armour.
-- WHAT: A scrolling list, one row per alt, from GahBridge.Alts().
-- WHY:  The account's characters are what the Codex's card, sets and zone pages are built around.
local _, ns = ...
local Roster = {}
ns.Roster = Roster

local ROW_H = 20
-- WHAT: Column x positions inside a row. WHY: Fixed columns line the values up like a table.
-- WHY:  No realm column: GAH saves the realm blank on Forever, and every alt is on the same realm anyway.
local COLS = { name = 4, level = 200, class = 270, armor = 400 }

-- WHAT: The text for each column of one alt's row.
-- WHY:  Kept apart from the frames so it can be tested without the game.
function Roster.Cells(alt)
	-- WHAT: Name in its class colour ("|cffRRGGBB...|r" is WoW's text colour code). WHY: Classes read at a glance.
	local name = alt.classColor and ("|cff" .. alt.classColor .. alt.name .. "|r") or alt.name
	return {
		name = name,
		level = tostring(alt.level or 0),
		class = alt.class or "?",
		-- WHAT: "?" for a class the table doesn't know. WHY: A new class must not break the page.
		armor = alt.armor or "?",
	}
end

-- WHAT: The line above the list.
function Roster.Summary(count, found)
	-- WHAT: GAH has saved nothing yet. WHY: GAH saves each character at logout; say what to do instead of a blank page.
	if not found then return "Global Alt Helper hasn't saved any characters yet. Log out once on each alt." end
	if count == 0 then return "No alts to show (all are hidden in Global Alt Helper)." end
	return count == 1 and "1 alt" or (count .. " alts")
end

-- WHAT: Makes one row's font strings. WHY: Rows are reused between refreshes instead of being rebuilt.
local function NewRow(parent)
	local row = CreateFrame("Frame", nil, parent)
	row:SetHeight(ROW_H)
	row.cells = {}
	for key, x in pairs(COLS) do
		local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		fs:SetPoint("LEFT", x, 0)
		row.cells[key] = fs
	end
	return row
end

-- WHAT: Builds the page's widgets (once): the summary line, column headings and the scroll area.
local function Build(frame)
	frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.summary:SetPoint("TOPLEFT", 4, -4)
	-- WHAT: Column headings, in the same positions as the row cells.
	local heads = { name = "Name", level = "Level", class = "Class", armor = "Armour" }
	for key, x in pairs(COLS) do
		local h = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		h:SetPoint("TOPLEFT", x + 4, -26)
		h:SetText(heads[key])
	end
	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, -42)
	scroll:SetPoint("BOTTOMRIGHT", -26, 0)
	frame.content = CreateFrame("Frame", nil, scroll)
	frame.content:SetSize(500, 1)
	scroll:SetScrollChild(frame.content)
	frame.rows = {}
end

-- WHAT: Fills the list from GAH's current data. WHY: Called each time the page is shown, so it's never stale.
local function Refresh(frame)
	local alts, found = ns.GahBridge.Alts()
	frame.summary:SetText(Roster.Summary(#alts, found))
	for i, alt in ipairs(alts) do
		local row = frame.rows[i]
		if not row then
			row = NewRow(frame.content)
			row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
			row:SetPoint("RIGHT")
			frame.rows[i] = row
		end
		for key, text in pairs(Roster.Cells(alt)) do row.cells[key]:SetText(text) end
		row:Show()
	end
	-- WHAT: Hide rows left over from a longer list. WHY: Rows are reused, never deleted.
	for i = #alts + 1, #frame.rows do frame.rows[i]:Hide() end
	frame.content:SetHeight(math.max(1, #alts * ROW_H))
end

ns.RegisterPage({ id = "roster", title = "Roster", Build = Build, Refresh = Refresh })
