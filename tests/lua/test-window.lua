-- Tests for Window.lua: opening and closing, pages and tabs.
-- Usage: node tests/lua/run.js test-window.lua addon/CollectorsCodex/Window.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: A stand-in frame. Like the game's, it starts SHOWN; any method not listed does nothing.
-- WHY:  The first-open bug (incident-003) came from new frames being shown by default.
local frames = {}
local function NewFrame()
	local f = { shown = true, enabled = true }
	function f:Show() self.shown = true end
	function f:Hide() self.shown = false end
	function f:IsShown() return self.shown end
	function f:SetShown(v) self.shown = v and true or false end
	function f:SetEnabled(v) self.enabled = v and true or false end
	function f:CreateFontString() return setmetatable({}, { __index = function() return function() end end }) end
	frames[#frames + 1] = f
	return setmetatable(f, { __index = function() return function() end end })
end
function CreateFrame() return NewFrame() end
UIParent = {}
UISpecialFrames = {}
local db = { window = {} }
local ns = { VERSION = "0.1.0", InitDB = function() return db end, Print = function() end }
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)

-- WHAT: Two pages that count their refreshes.
local refreshed = { a = 0, b = 0 }
ns.RegisterPage({ id = "a", title = "A", Build = function() end, Refresh = function() refreshed.a = refreshed.a + 1 end })
ns.RegisterPage({ id = "b", title = "B", Build = function() end, Refresh = function() refreshed.b = refreshed.b + 1 end })

ns.ToggleWindow()
local win = frames[1]
check("first toggle opens the window", win and win:IsShown() == true)
check("opens on the first page", refreshed.a == 1 and refreshed.b == 0)
check("Escape closes it (registered)", UISpecialFrames[1] == "CollectorsCodexWindow")
ns.ToggleWindow()
check("second toggle closes it", win:IsShown() == false)

ns.ToggleWindow()
ns.ShowPage("b")
check("switching page refreshes it and remembers it", refreshed.b == 1 and db.window.page == "b")
ns.ToggleWindow(); ns.ToggleWindow()
check("reopens on the page last shown", refreshed.b == 2 and win:IsShown())

-- WHAT: OpenPage opens a closed window straight on the page asked for (the popup's click).
ns.ToggleWindow()
check("window closed before OpenPage", not win:IsShown())
local before = refreshed.a
ns.OpenPage("a")
check("OpenPage opens the window on that page", win:IsShown() and db.window.page == "a" and refreshed.a == before + 1)

-- WHAT: A page without a tab (the set page): shown by OpenPage, never remembered as the page to reopen on.
local noTabBuilt = false
ns.RegisterPage({ id = "s", title = "S", noTab = true, Build = function() noTabBuilt = true end, Refresh = function() end })
ns.OpenPage("s")
check("a page without a tab is built and shown", noTabBuilt and db.window.page == "a")

-- WHAT: A page whose Refresh errors only prints; the window stays usable.
local printed
ns.Print = function(s) printed = s end
ns.RegisterPage({ id = "c", title = "C", Build = function() end, Refresh = function() error("boom") end })
ns.ShowPage("c")
check("a failing page prints a line instead of breaking", printed and printed:find("boom", 1, true))

print(passes .. " passed, " .. fails .. " failed")
