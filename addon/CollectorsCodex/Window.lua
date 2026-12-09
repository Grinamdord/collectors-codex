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
	if win then ns._AddTab(page, #pages) end
end

-- WHAT: Shows one page and hides the others; remembers it for next time.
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
	ns.InitDB().window.page = id
end
ns.ShowPage = ShowPage

-- WHAT: Redraws the page on show, if the window is open. WHY: A setting changed from chat (/codex setsize) shows at once.
function ns.RefreshOpenPage()
	if win and win:IsShown() and current then ShowPage(current.id) end
end

-- WHAT: Makes the tab button and the content frame for one page.
function ns._AddTab(page, index)
	local tab = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	tab:SetSize(90, 22)
	tab:SetPoint("TOPLEFT", 12 + (index - 1) * 94, -30)
	tab:SetText(page.title)
	tab:SetScript("OnClick", function() ShowPage(page.id) end)
	page.tab = tab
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
	-- WHAT: Escape closes the window. WHY: Standard behaviour for game windows.
	if UISpecialFrames then table.insert(UISpecialFrames, "CollectorsCodexWindow") end
	for i, p in ipairs(pages) do ns._AddTab(p, i) end
	-- WHAT: Start hidden. WHY: New frames are shown by default, so the toggle saw a fresh window as already open and
	--       closed it: the first /codex did nothing (incident-003).
	win:Hide()
end

-- WHAT: The page to open on: the one last shown if it still exists, else the first.
-- WHY:  Later the Card page will be first; until then the Roster is the only page.
local function StartPage()
	local saved = ns.InitDB().window.page
	for _, p in ipairs(pages) do if p.id == saved then return saved end end
	return pages[1] and pages[1].id
end

-- WHAT: Opens or closes the window (called by /codex and the AddOns menu).
function ns.ToggleWindow()
	if not win then Create() end
	if win:IsShown() then win:Hide(); return end
	win:Show()
	local id = (current and current.id) or StartPage()
	if id then ShowPage(id) end
end

-- WHAT: Opens the window (if closed) on one page. WHY: The set-progress popup's click goes straight to the Album.
function ns.OpenPage(id)
	if not win then Create() end
	win:Show()
	ShowPage(id)
end
