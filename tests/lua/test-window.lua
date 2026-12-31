-- Tests for Window.lua: opening and closing, pages and tabs.
-- Usage: node tests/lua/run.js test-window.lua addon/CollectorsCodex/Window.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: A stand-in frame. Like the game's, it starts SHOWN; any method not listed does nothing.
-- WHY:  The first-open bug (incident-003) came from new frames being shown by default.
local frames, fonts = {}, {}
local function NewFrame()
	local f = { shown = true, enabled = true }
	function f:Show() self.shown = true end
	function f:Hide() self.shown = false end
	function f:IsShown() return self.shown end
	function f:SetShown(v) self.shown = v and true or false end
	function f:SetEnabled(v) self.enabled = v and true or false end
	-- WHAT: Scripts are kept. WHY: The gear button's click is checked (PRD-002 #35).
	function f:SetScript(n, fn) local s = rawget(self, "scripts") or {}; rawset(self, "scripts", s); s[n] = fn end
	-- WHAT: Font strings keep their text. WHY: The title bar's online count is checked.
	function f:CreateFontString()
		local fs = { SetText = function(s, t) s.text = t end }
		fonts[#fonts + 1] = fs
		return setmetatable(fs, { __index = function() return function() end end })
	end
	frames[#frames + 1] = f
	return setmetatable(f, { __index = function() return function() end end })
end
function CreateFrame() return NewFrame() end
UIParent = {}
UISpecialFrames = {}
-- WHAT: A page saved by an older version. WHY: Since #6 the window ignores it and opens on the first page.
local db = { window = { page = "b" } }
local ns = Test.Namespace { VERSION = "0.1.0", InitDB = function() return db end, Print = function() end }
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)

-- WHAT: Two pages that count their refreshes.
local refreshed = { a = 0, b = 0 }
ns.RegisterPage({ id = "a", title = "A", Build = function() end, Refresh = function() refreshed.a = refreshed.a + 1 end })
ns.RegisterPage({ id = "b", title = "B", Build = function() end, Refresh = function() refreshed.b = refreshed.b + 1 end })

ns.ToggleWindow()
local win = frames[1]
check("first toggle opens the window", win and win:IsShown() == true)
check("opens on the first page, not an old saved one", refreshed.a == 1 and refreshed.b == 0)
check("Escape closes it (registered)", UISpecialFrames[1] == "CollectorsCodexWindow")
ns.ToggleWindow()
check("second toggle closes it", win:IsShown() == false)

ns.ToggleWindow()
ns.ShowPage("b")
check("switching page refreshes it", refreshed.b == 1)
ns.ToggleWindow(); ns.ToggleWindow()
check("reopens on the page last shown in the session", refreshed.b == 2 and win:IsShown())

-- WHAT: OpenPage opens a closed window straight on the page asked for (the popup's click).
ns.ToggleWindow()
check("window closed before OpenPage", not win:IsShown())
local before = refreshed.a
ns.OpenPage("a")
check("OpenPage opens the window on that page", win:IsShown() and refreshed.a == before + 1)

-- WHAT: A page without a tab (the set page): built and shown by OpenPage.
local noTabBuilt = false
ns.RegisterPage({ id = "s", title = "S", noTab = true, Build = function() noTabBuilt = true end, Refresh = function() end })
ns.OpenPage("s")
check("a page without a tab is built and shown", noTabBuilt)
check("the saved page is no longer written", db.window.page == "b")

-- WHAT: The page on screen, for the set page's back button (issue #7).
ns.ShowPage("b")
local id, title = ns.CurrentPage()
check("current page: id and title while open", id == "b" and title == "B")
ns.ToggleWindow()
check("no current page while the window is closed", ns.CurrentPage() == nil)
ns.ToggleWindow()

-- WHAT: A fresh session (the file loaded again) whose first page has no tab opens on the first tabbed page.
-- WHY:  The set page needs a clicked set, so it must never be the page a session opens on.
do
	local ns2 = Test.Namespace { VERSION = "0.1.0", InitDB = function() return db end, Print = function() end }
	assert(loadfile(ADDON_FILE))("CollectorsCodex", ns2)
	local shown = {}
	ns2.RegisterPage({ id = "set", title = "Set", noTab = true, Build = function() end, Refresh = function() shown[#shown + 1] = "set" end })
	ns2.RegisterPage({ id = "card", title = "Card", Build = function() end, Refresh = function() shown[#shown + 1] = "card" end })
	ns2.ToggleWindow()
	check("a session opens on the first tabbed page", shown[1] == "card" and #shown == 1, table.concat(shown, ","))
end

-- WHAT: A page whose Refresh errors only prints; the window stays usable.
local printed
ns.Print = function(s) printed = s end
ns.RegisterPage({ id = "c", title = "C", Build = function() end, Refresh = function() error("boom") end })
ns.ShowPage("c")
check("a failing page prints a line instead of breaking", printed and printed:find("boom", 1, true))

-- WHAT: The title bar shows the community count and follows UpdateOnline (issue #10).
local function HasText(t) for _, fs in ipairs(fonts) do if fs.text == t then return fs end end end
local count = 2
ns.Comms = { StatusText = function() return count .. " Codex users online" end }
ns.UpdateOnline()
check("title bar shows the online count", HasText("2 Codex users online") ~= nil)
count = 5
ns.UpdateOnline()
check("title bar count updates", HasText("5 Codex users online") ~= nil)

-- WHAT: The gear in the title bar opens Settings, or says the file didn't load (PRD-002 #35).
local gear = win.gear
check("the title bar has a gear button", gear and type(rawget(gear, "scripts")) == "table" and type(gear.scripts.OnClick) == "function")
printed = nil
gear.scripts.OnClick(gear)
check("without Settings.lua the gear says to restart", printed and printed:find("settings file didn't load; restart the game fully", 1, true), printed)
local openedSettings = 0
ns.SettingsPage = { Open = function() openedSettings = openedSettings + 1 end }
gear.scripts.OnClick(gear)
check("the gear opens the Settings page", openedSettings == 1)

-- WHAT: The card match closes the window when combat starts (#61); the page stays the current one.
ns.OpenPage("b")
ns.CloseWindow()
check("CloseWindow closes it", not win:IsShown() and ns.CurrentPage() == nil)
ns.ToggleWindow()
check("and it reopens on the same page", win:IsShown() and ns.CurrentPage() == "b")

Test.Done()
