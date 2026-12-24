-- Tests for Settings.lua: the Settings page drawn from Core's settings list, against stand-in frames (PRD-002 #35).
-- Usage: node tests/lua/run.js test-settings.lua addon/CollectorsCodex/Settings.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-ins for the game: frames that keep their state, the clock, the saved data, chat.
-- WHY:  The page is checked by what its frames end up holding, as the set page and the Wardrobe are.
function CreateFrame() return Test.Frame() end
time = os.time
CollectorsCodexDB = {}
local printed = {}
-- WHAT: The window's side: the registered page, the page on screen, and the pages shown or opened.
local page, onScreen, shown, opened, redraws = nil, nil, {}, {}, 0
local ns = Test.Namespace {
	Print = function(s) printed[#printed + 1] = s end,
	RegisterPage = function(p) page = p end,
	CurrentPage = function() if onScreen then return onScreen.id, onScreen.title end end,
	ShowPage = function(id) shown[#shown + 1] = id end,
	OpenPage = function(id) opened[#opened + 1] = id end,
	RefreshOpenPage = function() redraws = redraws + 1 end,
}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)

check("page registered without a tab", page and page.id == "settings" and page.noTab == true and page.title == "Settings")

-- WHAT: Opening from the Album remembers it for the back button and opens the Settings page.
onScreen = { id = "album", title = "Album" }
ns.SettingsPage.Open()
check("opens the Settings page", opened[1] == "settings")
check("remembers the page it was opened from", ns.SettingsPage.back.id == "album")

-- WHAT: Build once, then draw: the back button names the page, the set size shows under "Sets".
local frame = Test.Frame()
page.Build(frame)
page.Refresh(frame)
check("back button names the page it returns to", frame.back.text == "< Album", frame.back.text)
local sizeRow = frame.rows["sets.minPieces"]
check("set size row: label, help and value", sizeRow and sizeRow.label.text == "Smallest named set"
	and sizeRow.help.text:find("Game sets are always included", 1, true) and sizeRow.value.text == "3")
check("a 'Sets' heading is shown", frame.headings.Sets and frame.headings.Sets.text == "Sets" and frame.headings.Sets.shown)

-- WHAT: + and - step the size through the shared setter, save it and redraw.
sizeRow.plus.scripts.OnClick(sizeRow.plus)
check("+ raises the size by one and saves it", CollectorsCodexDB.sets.minPieces == 4 and sizeRow.value.text == "4" and redraws == 1)
sizeRow.minus.scripts.OnClick(sizeRow.minus)
check("- lowers it again", CollectorsCodexDB.sets.minPieces == 3 and sizeRow.value.text == "3")

-- WHAT: The buttons are disabled at the limits, and a click there can't pass them.
ns.ChangeSetting("sets.minPieces", 10)
page.Refresh(frame)
check("+ disabled at 10, - enabled", not sizeRow.plus:IsEnabled() and sizeRow.minus:IsEnabled())
sizeRow.plus.scripts.OnClick(sizeRow.plus)
check("+ at the limit stays at 10", CollectorsCodexDB.sets.minPieces == 10)
ns.ChangeSetting("sets.minPieces", 2)
page.Refresh(frame)
check("- disabled at 2, + enabled", not sizeRow.minus:IsEnabled() and sizeRow.plus:IsEnabled())

-- WHAT: A value changed from outside the page (chat, another page) shows on the next draw (story 21).
CollectorsCodexDB.sets.minPieces = 6
page.Refresh(frame)
check("a change from chat shows on the next draw", sizeRow.value.text == "6" and sizeRow.minus:IsEnabled() and sizeRow.plus:IsEnabled())

-- WHAT: A toggle registered later (as Comms will) gets a checkbox under its own heading; a click calls its setter.
local on = true
ns.RegisterSetting({ key = "test.flag", group = "Community", order = 1, kind = "toggle", label = "Flag", help = "A flag.",
	get = function() return on end, set = function(v) on = v end })
page.Refresh(frame)
local flagRow = frame.rows["test.flag"]
check("a toggle gets a ticked checkbox", flagRow and flagRow.box and flagRow.box.checked == true and flagRow.label.text == "Flag")
check("its group heading is shown", frame.headings.Community and frame.headings.Community.shown)
flagRow.box:SetChecked(false)
flagRow.box.scripts.OnClick(flagRow.box)
check("unticking calls the setter and redraws", on == false and flagRow.box.checked == false)
on = true
page.Refresh(frame)
check("a toggle changed from outside shows on the next draw", flagRow.box.checked == true)
check("rows are kept and reused", frame.rows["test.flag"] == flagRow and frame.rows["sets.minPieces"] == sizeRow)

-- WHAT: A setter that errors prints one line; the page still draws. WHY: ns.Safe, as elsewhere.
ns.RegisterSetting({ key = "test.broken", group = "Interface", kind = "toggle", label = "Broken",
	get = function() return false end, set = function() error("boom") end })
page.Refresh(frame)
local broken = frame.rows["test.broken"]
broken.box:SetChecked(true)
broken.box.scripts.OnClick(broken.box)
check("a failing setter prints one line", printed[#printed] and printed[#printed]:find("settings error", 1, true)
	and printed[#printed]:find("boom", 1, true))
check("the page still drew after it", broken.box.checked == false)

-- WHAT: Back returns to the page Settings was opened from; the gear from Settings itself does the same.
frame.back.scripts.OnClick(frame.back)
check("back returns to the Album", shown[#shown] == "album")
onScreen = { id = "settings", title = "Settings" }
local before = #opened
ns.SettingsPage.Open()
check("opening from Settings goes back instead", shown[#shown] == "album" and #opened == before
	and ns.SettingsPage.back.id == "album")
onScreen = { id = "here", title = "Here" }
ns.SettingsPage.Open()
page.Refresh(frame)
check("opening from another page remembers it", frame.back.text == "< Here")

Test.Done()
