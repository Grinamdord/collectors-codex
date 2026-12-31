-- Collector's Codex: the main window and its page tabs.
-- WHAT: One movable window with a row of tab buttons; each page file registers itself here.
-- WHY:  Later issues add pages (Card, Album, Here, ...) by registering, without changing this file.
local _, ns = ...

-- WHAT: The window's size. WHY: Wide enough for the Album's sidebar beside five tiles per row (2026-12-07).
local WIDTH, HEIGHT = 820, 580
local pages = {}      -- WHAT: Registered pages in tab order. WHY: Tabs are laid out in the order files load.
local win             -- WHAT: The window, created on first open. WHY: Nothing is built until the player asks for it.
local current         -- WHAT: The page shown now.

-- WHAT: Adds a page. `page` = { id, title, Build(frame), Refresh(frame) }.
-- WHY:  Build makes the page's widgets once; Refresh fills them each time the page is shown, so data is current.
function ns.RegisterPage(page)
	pages[#pages + 1] = page
	-- WHAT: A page registered after the window exists gets its tab now. WHY: Load order can't break the tab row.
	if win then ns._AddTab(page) end
end

-- WHAT: Shows one page and hides the others. WHY: `current` makes the window reopen on it within the session.
local function ShowPage(id)
	for _, p in ipairs(pages) do
		local isIt = p.id == id
		if p.frame then p.frame:SetShown(isIt) end
		-- WHAT: The current page's tab is greyed out (disabled). WHY: Shows which page is open.
		if p.tab then p.tab:SetEnabled(not isIt) end
		if isIt then
			current = p
			-- WHAT: Refresh in pcall. WHY: A page bug prints one line instead of breaking the whole window.
			local ok, err = pcall(p.Refresh, p.frame)
			if not ok then ns.Print("page '" .. p.title .. "' failed: " .. tostring(err)) end
		end
	end
end
ns.ShowPage = ShowPage

-- WHAT: Redraws the page on show, if the window is open. WHY: A setting changed from chat (/codex setsize) shows at once.
function ns.RefreshOpenPage()
	if win and win:IsShown() and current then ShowPage(current.id) end
end

-- WHAT: The id and title of the page on screen, or nil when the window is closed.
-- WHY:  The set page's back button returns to the page a set was opened from (Album, Card, Here). With the window
--       closed (a set opened from the popup) there is no such page, and the set page falls back to the Album.
function ns.CurrentPage()
	if win and win:IsShown() and current then return current.id, current.title end
	return nil
end

-- WHAT: The tab slot a page gets: its place among the pages that have a tab. WHY: A page without a tab (`noTab`, e.g.
--       the set page, reached by clicking a set) must not leave a gap in the tab row.
local function TabSlot(page)
	local n = 0
	for _, p in ipairs(pages) do
		if not p.noTab then n = n + 1 end
		if p == page then return n end
	end
	return n
end

-- WHAT: Makes the tab button (unless the page has `noTab`) and the content frame for one page.
function ns._AddTab(page)
	if not page.noTab then
		local tab = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
		tab:SetSize(90, 22)
		tab:SetPoint("TOPLEFT", 12 + (TabSlot(page) - 1) * 94, -30)
		tab:SetText(page.title)
		tab:SetScript("OnClick", function() ShowPage(page.id) end)
		page.tab = tab
	end
	-- WHAT: The page's own area below the tabs. WHY: Each page lays itself out inside this frame only.
	local frame = CreateFrame("Frame", nil, win)
	frame:SetPoint("TOPLEFT", 10, -58)
	frame:SetPoint("BOTTOMRIGHT", -10, 10)
	frame:Hide()
	page.frame = frame
	page.Build(frame)
end

-- WHAT: Builds the window (once).
local function Create()
	-- WHAT: A named frame. WHY: The name lets Escape close it (UISpecialFrames needs names).
	win = CreateFrame("Frame", "CollectorsCodexWindow", UIParent, "BasicFrameTemplateWithInset")
	win:SetSize(WIDTH, HEIGHT)
	win:SetPoint("CENTER")
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	-- WHAT: Drag by the window to move it, kept on screen.
	win:SetMovable(true); win:EnableMouse(true); win:SetClampedToScreen(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	win.title = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	win.title:SetPoint("TOP", 0, -5)
	win.title:SetText("Collector's Codex " .. ns.VERSION)
	-- WHAT: "N Codex users online" at the left of the title bar. WHY: Seen on every page without taking page space
	--       (issue #10; the owner chose the title bar over a footer, which would overlap the pages).
	win.online = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	win.online:SetPoint("TOPLEFT", 10, -6)
	ns.UpdateOnline()
	-- WHAT: A gear in the title bar, left of the close button, that opens the Settings page (PRD-002).
	-- WHY:  Reachable from every page without taking a content tab; the owner chose the gear over a seventh tab.
	local gear = CreateFrame("Button", nil, win)
	gear:SetSize(16, 16)
	gear:SetPoint("TOPRIGHT", -28, -4)
	gear:SetNormalTexture("Interface\\Icons\\INV_Misc_Gear_01")
	gear:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	-- WHAT: Settings.lua is a new file: without a full restart it isn't loaded, and the gear says so (ADR-019's Need).
	gear:SetScript("OnClick", function() if ns.Need(ns.SettingsPage, "settings") then ns.SettingsPage.Open() end end)
	-- WHAT: A "Settings" tooltip. WHY: Says what the small icon opens before it's clicked (story 3).
	gear:SetScript("OnEnter", function(self)
		if not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText("Settings")
		GameTooltip:Show()
	end)
	gear:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	win.gear = gear
	-- WHAT: Escape closes the window. WHY: Standard behaviour for game windows.
	if UISpecialFrames then table.insert(UISpecialFrames, "CollectorsCodexWindow") end
	for _, p in ipairs(pages) do ns._AddTab(p) end
	-- WHAT: Start hidden. WHY: New frames are shown by default, so the toggle saw a fresh window as already open and
	--       closed it: the first /codex did nothing (incident-003).
	win:Hide()
end

-- WHAT: Rewrites the title bar's online count. WHY: Comms.lua calls it whenever users come or go.
function ns.UpdateOnline()
	if win and win.online then win.online:SetText(ns.Comms and ns.Comms.StatusText() or "") end
end

-- WHAT: The page the first open of a session shows: the first page with a tab (the Collector's Card).
-- WHY:  PRD story 1: the window opens on the card, so progress is the first thing seen (issue #6). This replaced
--       reopening on the page saved at the last /reload. Within a session the window still reopens on the page last
--       shown (`current`).
local function StartPage()
	for _, p in ipairs(pages) do if not p.noTab then return p.id end end
	return nil
end

-- WHAT: Opens or closes the window (called by /codex and the AddOns menu).
function ns.ToggleWindow()
	if not win then Create() end
	if win:IsShown() then win:Hide(); return end
	win:Show()
	local id = (current and current.id) or StartPage()
	if id then ShowPage(id) end
end

-- WHAT: Closes the window; it reopens on the same page. WHY: The card match makes way when combat starts (#61).
function ns.CloseWindow() if win then win:Hide() end end

-- WHAT: Opens the window (if closed) on one page. WHY: The set-progress popup's click goes straight to a set.
function ns.OpenPage(id)
	if not win then Create() end
	win:Show()
	ShowPage(id)
end
