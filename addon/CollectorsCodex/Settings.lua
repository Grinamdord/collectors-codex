-- Collector's Codex: the Settings page (PRD-002).
-- WHAT: A page without a tab, opened from the gear in the title bar, that draws every setting registered with Core's
--       settings list: a heading per group, then per setting a checkbox (on/off) or a value with - and + buttons
--       (number), its label and a one-line help.
-- WHY:  Every switch used to be a chat command a player had to know about. The page draws whatever is registered,
--       so a later feature adds its own setting without editing this file.
local _, ns = ...

local Page = {}
ns.SettingsPage = Page

-- WHAT: Layout: the control column's width, one setting row's height, a group heading's height.
-- WHY:  The label lines up after the widest control (- value +), and each row has room for its help line.
local CONTROL_W, ROW_H, HEAD_H = 96, 40, 24

-- WHAT: The page the back button returns to: { id, title }. WHY: Starts as the Card, the page a session opens on.
Page.back = { id = "card", title = "Card" }

-- WHAT: Opens Settings, remembering the page it was opened from; from Settings itself it goes back to that page.
-- WHY:  The gear is in the title bar on every page, so a second click works as "close Settings" (story 5).
function Page.Open()
	local id, title
	if ns.CurrentPage then id, title = ns.CurrentPage() end
	if id == "settings" then ns.ShowPage(Page.back.id); return end
	if id then Page.back = { id = id, title = title } end
	ns.OpenPage("settings")
end

-- WHAT: Changes one setting from the page, then redraws the page. WHY: The new value (and any button now disabled at a
--       limit) shows at once; ns.Safe keeps a setter's error to one chat line instead of breaking the page.
local function Change(frame, key, value)
	ns.Safe("settings", ns.ChangeSetting, key, value)
	Page.Draw(frame)
end

-- WHAT: A small "-" or "+" button at x in a row. WHY: Steps a number setting by its step; disabled at its limit.
local function StepButton(row, text, x)
	local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	b:SetSize(24, 22)
	b:SetPoint("TOPLEFT", x, 0)
	b:SetText(text)
	return b
end

-- WHAT: Builds the widgets for one setting's row (once per key): its control, label and help line.
-- WHY:  Rows are kept by key and reused on every draw, so redrawing after each click makes no new frames.
local function NewRow(frame, s)
	local row = CreateFrame("Frame", nil, frame)
	row:SetSize(760, ROW_H)
	if s.kind == "toggle" then
		row.box = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
		row.box:SetSize(22, 22)
		row.box:SetPoint("TOPLEFT", 0, 0)
		row.box:SetScript("OnClick", function(self) Change(frame, s.key, self:GetChecked()) end)
	else
		-- WHAT: "-  3  +". WHY: A number with fixed limits is quicker to step than to type (story 8).
		row.minus = StepButton(row, "-", 0)
		row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		row.value:SetPoint("TOPLEFT", 28, -4)
		row.value:SetWidth(28)
		row.plus = StepButton(row, "+", 58)
		row.minus:SetScript("OnClick", function() Change(frame, s.key, (tonumber(s.get()) or s.min) - (s.step or 1)) end)
		row.plus:SetScript("OnClick", function() Change(frame, s.key, (tonumber(s.get()) or s.min) + (s.step or 1)) end)
	end
	row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.label:SetPoint("TOPLEFT", CONTROL_W, -4)
	-- WHAT: The help line in small grey text under the label. WHY: Says what the setting changes before it's changed.
	row.help = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	row.help:SetPoint("TOPLEFT", CONTROL_W, -20)
	frame.rows[s.key] = row
	return row
end

-- WHAT: Fills a row from its setting's current value. WHY: Read on every draw, so a change from chat shows (story 21).
local function Fill(row, s)
	row.label:SetText(s.label or s.key)
	row.help:SetText(s.help or "")
	local v = s.get()
	if row.box then
		row.box:SetChecked(v and true or false)
	else
		local n = tonumber(v) or s.min
		row.value:SetText(tostring(n))
		-- WHAT: - is disabled at the minimum and + at the maximum. WHY: The player can't pick a size the Codex refuses.
		row.minus:SetEnabled(n > s.min)
		row.plus:SetEnabled(n < s.max)
	end
end

-- WHAT: One group's heading (made once per group). WHY: Short headings keep the page easy to scan (story 23).
local function Heading(frame, group)
	local h = frame.headings[group]
	if not h then
		h = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		frame.headings[group] = h
	end
	h:SetText(group or "Other")
	return h
end

-- WHAT: Lays out every registered setting under its group heading, top to bottom, and hides anything not listed now.
-- WHY:  Built from the list on each draw, so a setting whose file didn't load is simply not on the page (story 30).
function Page.Draw(frame)
	for _, h in pairs(frame.headings) do h:Hide() end
	for _, r in pairs(frame.rows) do r:Hide() end
	local y, group = -34, nil
	for _, s in ipairs(ns.Settings()) do
		if s.group ~= group then
			group = s.group
			local h = Heading(frame, group)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", 0, y)
			h:Show()
			y = y - HEAD_H
		end
		local row = frame.rows[s.key] or NewRow(frame, s)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 12, y)
		Fill(row, s)
		row:Show()
		y = y - ROW_H
	end
end

-- WHAT: Builds the page's fixed widgets (once): the back button and the title.
local function Build(frame)
	frame.rows, frame.headings = {}, {}
	local back = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	back:SetSize(100, 22)
	back:SetPoint("TOPLEFT", 0, 0)
	-- WHAT: Back to the page Settings was opened from. WHY: Changing a setting doesn't lose the player's place.
	back:SetScript("OnClick", function() ns.ShowPage(Page.back.id) end)
	frame.back = back
	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.title:SetPoint("TOPLEFT", 112, -3)
	frame.title:SetText("Settings")
end

-- WHAT: Fills the page each time it is shown. WHY: Values may have changed from chat since it was last drawn.
local function Refresh(frame)
	-- WHAT: The back button names the page it returns to ("< Album"). WHY: Says where it leads before it's clicked.
	frame.back:SetText("< " .. tostring(Page.back.title))
	Page.Draw(frame)
end

-- WHAT: Registers the page without a tab. WHY: The tab row stays the collection pages; the gear opens it (story 4).
ns.RegisterPage({ id = "settings", title = "Settings", noTab = true, Build = Build, Refresh = Refresh })
