-- Tests for Minimap.lua: placement on the ring, dragging, the registered show/hide setting (saved), click and tooltip.
-- Usage: node tests/lua/run.js test-minimap.lua addon/CollectorsCodex/Minimap.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check
local function near(a, b) return math.abs(a - b) < 0.001 end

-- WHAT: Stand-in frames that keep their scripts, points and shown state; other methods do nothing.
local frames = {}
local function NewFrame(kind, name)
	local f = { shown = true, scripts = {}, name = name }
	function f:SetScript(k, fn) self.scripts[k] = fn end
	function f:Show() self.shown = true end
	function f:Hide() self.shown = false end
	function f:SetShown(v) self.shown = v and true or false end
	function f:SetPoint(...) self.point = { ... } end
	function f:CreateTexture() return setmetatable({}, { __index = function() return function() end end }) end
	frames[#frames + 1] = f
	return setmetatable(f, { __index = function() return function() end end })
end
function CreateFrame(kind, name) return NewFrame(kind, name) end
Minimap = { GetWidth = function() return 140 end, GetCenter = function() return 500, 300 end,
	GetEffectiveScale = function() return 1 end }
local cursor = { 500, 400 }
function GetCursorPosition() return cursor[1], cursor[2] end
local tip = {}
GameTooltip = { SetOwner = function() end, SetText = function(_, s) tip[#tip + 1] = s end,
	AddLine = function(_, s) tip[#tip + 1] = s end, Show = function() end, Hide = function() tip = {} end }
local db = {}
local printed = {}
local toggled = 0
local ns = Test.Namespace { InitDB = function() return db end, Print = function(s) printed[#printed + 1] = s end,
	Toggle = function() toggled = toggled + 1 end }
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local M = ns.Minimap

-- WHAT: The pure parts.
local x, y = M.Offset(0, 80)
check("angle 0 is to the right", near(x, 80) and near(y, 0))
x, y = M.Offset(90, 80)
check("angle 90 is at the top", near(x, 0) and near(y, 80))
check("cursor above the centre = 90 degrees", near(M.AngleTo(500, 400, 500, 300), 90))
check("cursor left of the centre = 180 degrees", near(math.abs(M.AngleTo(400, 300, 500, 300)), 180))

-- WHAT: Login builds the button, named, at the default angle.
local events = frames[1]
events.scripts.OnEvent(events, "PLAYER_LOGIN")
local b = frames[2]
check("button built at login, with its name", b and b.name == "CollectorsCodexMinimapButton")
local p = b.point
check("placed on the ring at 160 degrees", p and p[1] == "CENTER" and near(p[4], math.cos(math.rad(160)) * 80)
	and near(p[5], math.sin(math.rad(160)) * 80))
check("shown by default", b.shown == true)

-- WHAT: Click toggles the window; hover shows the tooltip.
b.scripts.OnClick(b)
check("click opens or closes the window", toggled == 1)
b.scripts.OnEnter(b)
check("tooltip names the addon and the hide command", tip[1] == "Collector's Codex" and table.concat(tip, " "):find("/codex minimap", 1, true))
b.scripts.OnLeave(b)
-- WHAT: With the community file loaded, the tooltip also gives the online count (issue #10).
ns.Comms = { StatusText = function() return "3 Codex users online" end }
b.scripts.OnEnter(b)
check("tooltip shows the online count", table.concat(tip, " "):find("3 Codex users online", 1, true))
b.scripts.OnLeave(b)
ns.Comms = nil

-- WHAT: Dragging follows the cursor and saves the angle.
b.scripts.OnDragStart(b)
check("drag starts following the cursor", type(b.scripts.OnUpdate) == "function")
cursor = { 500, 400 }
b.scripts.OnUpdate(b)
check("angle saved while dragging", near(db.minimap.angle, 90))
check("button moved to the new angle", near(b.point[4], 0) and near(b.point[5], 80))
b.scripts.OnDragStop(b)
check("drag stop stops following", b.scripts.OnUpdate == nil)

-- WHAT: The switch is a registered setting under Interface (PRD-002 #38).
local reg = ns.Setting("minimap.shown")
check("the minimap setting is registered", reg and reg.group == "Interface" and reg.kind == "toggle"
	and reg.label == "Show minimap button" and reg.order == 1 and type(reg.help) == "string" and reg.help ~= "")
check("it reads shown by default", ns.IsMinimapShown() == true and reg.get() == true)
-- WHAT: Changing it through the settings list hides and shows the button at once and saves the choice, quietly.
-- WHY:  The page's checkbox calls ns.ChangeSetting; no /reload, and the page prints nothing.
local before = #printed
check("hide", ns.ChangeSetting("minimap.shown", false) == false and b.shown == false and db.minimap.hidden == true
	and ns.IsMinimapShown() == false and reg.get() == false)
check("show", ns.ChangeSetting("minimap.shown", true) == true and b.shown == true and db.minimap.hidden == false
	and ns.IsMinimapShown() == true)
check("the setter prints nothing", #printed == before)

-- WHAT: After a reload with the button hidden, it starts hidden at the saved angle.
frames = {}
db = { minimap = { hidden = true, angle = 45 } }
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
frames[1].scripts.OnEvent(frames[1], "PLAYER_LOGIN")
local b2 = frames[2]
check("hidden choice kept after reload", b2.shown == false)
check("saved angle kept after reload", near(b2.point[4], math.cos(math.rad(45)) * 80))

-- WHAT: Set before login (the button not built yet): only saved, then used when the button is built.
-- WHY:  The Settings page or chat could change it before PLAYER_LOGIN; that mustn't error or be lost.
frames = {}
db = {}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
ns.SetMinimapShown(false)
check("set before the button exists: saved", db.minimap.hidden == true and ns.IsMinimapShown() == false)
frames[1].scripts.OnEvent(frames[1], "PLAYER_LOGIN")
check("and the button starts hidden when built", frames[2].shown == false)

Test.Done()
