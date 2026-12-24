-- Tests for Core.lua: saved data, the /codex command and the AddOns-menu entry.
-- Usage: node tests/lua/run.js test-core.lua addon/CollectorsCodex/Core.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-ins for the game: an event frame that keeps its handler, the clock, the slash list, chat.
local handler, registered, frame
function CreateFrame()
	frame = { RegisterEvent = function(_, e) registered = e end, UnregisterEvent = function(_, e) registered = nil end,
		SetScript = function(_, _, fn) handler = fn end }
	return frame
end
local now = 5000
function time() return now end
SlashCmdList = {}
local printed = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, s) printed[#printed + 1] = s end }

local ns = {}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)

check("version set", ns.VERSION == "0.1.0")
check("/codex registered", SLASH_COLLECTORSCODEX1 == "/codex" and type(SlashCmdList.COLLECTORSCODEX) == "function")
check("compartment hooks exist", type(CollectorsCodex_OnCompartmentClick) == "function"
	and type(CollectorsCodex_OnCompartmentEnter) == "function" and type(CollectorsCodex_OnCompartmentLeave) == "function")
check("waits for its own ADDON_LOADED", registered == "ADDON_LOADED" and CollectorsCodexDB == nil)

-- WHAT: Another addon loading does nothing; this one creates the saved data.
handler(frame, "ADDON_LOADED", "SomeOtherAddon")
check("other addon's load ignored", CollectorsCodexDB == nil)
handler(frame, "ADDON_LOADED", "CollectorsCodex")
check("saved data created", type(CollectorsCodexDB) == "table" and CollectorsCodexDB.created == 5000
	and type(CollectorsCodexDB.window) == "table" and CollectorsCodexDB.version == "0.1.0")
check("stops listening after its load", registered == nil)

-- WHAT: After a /reload the game hands back the saved table; nothing in it is reset.
CollectorsCodexDB = { created = 1234, window = { page = "roster" }, version = "0.0.9", other = { kept = true } }
now = 9999
local db = ns.InitDB()
check("existing data kept across reload", db.created == 1234 and db.window.page == "roster" and db.other.kept == true)
check("version updated", db.version == "0.1.0")

-- WHAT: The command opens the window through Window.lua's function, or explains if that file is missing.
local toggled = 0
SlashCmdList.COLLECTORSCODEX("")
check("missing window file reported", #printed == 1 and printed[1]:find("restart", 1, true))
ns.ToggleWindow = function() toggled = toggled + 1 end
SlashCmdList.COLLECTORSCODEX("")
CollectorsCodex_OnCompartmentClick()
check("command and menu entry toggle the window", toggled == 2)

-- WHAT: "/codex minimap" switches the minimap button instead of the window.
local switched = 0
ns.ToggleMinimapButton = function() switched = switched + 1 end
SlashCmdList.COLLECTORSCODEX("minimap")
SlashCmdList.COLLECTORSCODEX("  Minimap  ")
check("/codex minimap switches the button, any case or spacing", switched == 2 and toggled == 2)
SlashCmdList.COLLECTORSCODEX("something else")
check("other words still open the window", toggled == 3 and switched == 2)

-- WHAT: "/codex setsize N" sets the minimum named-set size (2 to 10); the default is 3 (#16).
check("minimum set size defaults to 3", ns.InitDB().sets.minPieces == 3 and CollectorsCodexDB.sets.threeReviewed == true)
local refreshed = 0
ns.RefreshOpenPage = function() refreshed = refreshed + 1 end
SlashCmdList.COLLECTORSCODEX("setsize 4")
check("/codex setsize 4 saves it and redraws", ns.InitDB().sets.minPieces == 4 and refreshed == 1 and toggled == 3)
check("a chosen 4 isn't moved back to 3", ns.InitDB().sets.minPieces == 4)
printed = {}
SlashCmdList.COLLECTORSCODEX("SetSize  ")
check("no number: says the current size", ns.InitDB().sets.minPieces == 4 and printed[1]:find("at least 4", 1, true))
for _, bad in ipairs({ "1", "11", "2.5", "x" }) do SlashCmdList.COLLECTORSCODEX("setsize " .. bad) end
check("out-of-range or odd values refused", ns.InitDB().sets.minPieces == 4 and refreshed == 1)
CollectorsCodexDB.sets.minPieces = 5
ns.InitDB()
check("a saved size survives a reload", CollectorsCodexDB.sets.minPieces == 5)

-- WHAT: The one-time move (#16): saved data from before it, with the old default 4 and no mark, becomes 3 once;
--       another saved size stays. WHY: Existing players get the owner's decision; a chosen size is theirs.
CollectorsCodexDB.sets = { minPieces = 4 }
check("a saved old default 4 becomes 3", ns.InitDB().sets.minPieces == 3 and CollectorsCodexDB.sets.threeReviewed == true)
CollectorsCodexDB.sets = { minPieces = 5 }
check("a saved 5 stays 5, and is marked", ns.InitDB().sets.minPieces == 5 and CollectorsCodexDB.sets.threeReviewed == true)

-- WHAT: "/codex testpopup" shows the sample popup, or says the file didn't load.
printed = {}
SlashCmdList.COLLECTORSCODEX("testpopup")
check("testpopup without the popup file explains", printed[1] and printed[1]:find("restart the game fully", 1, true))
local previewed = false
ns.Toast = { Preview = function() previewed = true end }
SlashCmdList.COLLECTORSCODEX("TestPopup")
check("testpopup shows the sample", previewed and toggled == 3)

-- WHAT: Community: on by default in the saved data; "/codex community" switches it; "/codex commtest" toggles test.
check("community on by default", ns.InitDB().community.on == true)
CollectorsCodexDB.community.on = false
check("a saved 'off' survives a reload", ns.InitDB().community.on == false)
printed = {}
SlashCmdList.COLLECTORSCODEX("community")
check("community without the file explains", printed[1] and printed[1]:find("restart the game fully", 1, true))
local on, tests = false, 0
ns.Comms = { IsOn = function() return on end, SetOn = function(v) on = v end, ToggleTest = function() tests = tests + 1 end }
printed = {}
SlashCmdList.COLLECTORSCODEX("Community")
check("/codex community turns it on and says so", on == true and printed[1]:find("community on", 1, true))
SlashCmdList.COLLECTORSCODEX("community")
check("again turns it off and says so", on == false and printed[2]:find("community off", 1, true))
SlashCmdList.COLLECTORSCODEX("commtest")
check("/codex commtest toggles test mode", tests == 1 and toggled == 3)

-- WHAT: "/codex hidecard" switches the hidden card; "/codex card First Last" opens a card by name (issue #11).
printed = {}
SlashCmdList.COLLECTORSCODEX("hidecard")
check("hidecard without the file explains", printed[1] and printed[1]:find("restart the game fully", 1, true))
local hidden, opened = false, nil
ns.CardView = { IsHidden = function() return hidden end, SetHidden = function(v) hidden = v end,
	Open = function(n) opened = n end }
printed = {}
SlashCmdList.COLLECTORSCODEX("hidecard")
check("/codex hidecard hides and says so", hidden == true and printed[1]:find("hidden", 1, true))
SlashCmdList.COLLECTORSCODEX("HideCard")
check("again shows it", hidden == false and printed[2]:find("can be viewed", 1, true))
SlashCmdList.COLLECTORSCODEX("card  Bob Builder ")
check("/codex card opens the named card, case kept", opened == "Bob Builder", opened)
printed = {}
SlashCmdList.COLLECTORSCODEX("card")
check("/codex card without a name explains", printed[1]:find("usage", 1, true) and toggled == 3)

-- WHAT: "/codex records" prints the records report (#12).
printed = {}
SlashCmdList.COLLECTORSCODEX("records")
check("records without the file explains", printed[1]:find("restart the game fully", 1, true))
ns.Records = { Report = function() return "you hold 2 of 5 realm records known." end }
SlashCmdList.COLLECTORSCODEX("Records")
check("/codex records prints the report", printed[2]:find("you hold 2 of 5", 1, true) and toggled == 3)

-- WHAT: "/codex today" prints today's Commission, hot zone and streak (#13).
printed = {}
SlashCmdList.COLLECTORSCODEX("today")
check("today without the file explains", printed[1]:find("calendar file didn't load", 1, true))
ns.Calendar = { Report = function() return "today's Commission: Duskwood (Commission, not done)." end }
SlashCmdList.COLLECTORSCODEX(" Today ")
check("/codex today prints the report", printed[2]:find("Duskwood", 1, true) and toggled == 3)

-- WHAT: "/codex post <text>" and "/codex unpost" (#14): the current zone goes with the notice; the result is printed.
printed = {}
SlashCmdList.COLLECTORSCODEX("post farming Hogger")
check("post without the file explains", printed[1]:find("community page file didn't load", 1, true))
local posted
GetRealZoneText = function() return "Westfall" end
ns.Community = { Post = function(text, zone) posted = { text, zone }; return true, "notice posted" end,
	Unpost = function() return false, "you have no notice up." end }
SlashCmdList.COLLECTORSCODEX("Post farming Hogger for gloves")
check("/codex post passes the text and zone", posted and posted[1] == "farming Hogger for gloves" and posted[2] == "Westfall"
	and printed[2]:find("notice posted", 1, true) and toggled == 3)
SlashCmdList.COLLECTORSCODEX("unpost")
check("/codex unpost prints the result", printed[3]:find("you have no notice up.", 1, true))
GetRealZoneText = nil

-- WHAT: The shared helpers other files use (#21-#32).
local C = ns.C
check("text constants", C.DOT == " \194\183 " and C.DASH == "\226\128\147" and C.GOLD[1] == 1 and C.GOLD[2] == 0.82)
check("trim", ns.Trim("  a b  ") == "a b" and ns.Trim(nil) == "")
local parts = ns.PathParts(" Dun Morogh >  Rare > Hammerspine ")
check("path parts, trimmed", #parts == 3 and parts[1] == "Dun Morogh" and parts[2] == "Rare" and parts[3] == "Hammerspine")
check("a path with no ' > ' is one part", #ns.PathParts("World Drop") == 1 and ns.PathParts("World Drop")[1] == "World Drop")
-- WHAT: Received text (#22): these were Community.Clean's checks; the line break is the case Card and Records missed.
check("a '|' shows as '/'", ns.SafeText("|cffff0000red|r", 80) == "/cffff0000red/r")
check("spaces and line breaks become one space, ends trimmed", ns.SafeText("  farming \n\n Hogger   now ", 80) == "farming Hogger now")
check("cut to the limit", #ns.SafeText(string.rep("x", 200), 80) == 80)
check("nothing is empty", ns.SafeText(nil, 80) == "" and ns.SafeText(nil) == "")
check("no limit keeps it whole", #ns.SafeText(string.rep("x", 200)) == 200)
-- WHAT: Safe calls (#24): results pass through, nils included; an error prints one labelled line and returns false.
local before = #printed
local a, b, c = ns.Safe("test", function(x) return x, nil, 3 end, 1)
check("safe call passes results through", a == true and b == 1 and c == nil and select("#", ns.Safe("test", function() return 1, nil, 3 end)) == 4)
check("safe call prints the error and returns false", ns.Safe("season", function() error("boom") end) == false
	and #printed == before + 1 and printed[#printed]:find("season error: ", 1, true) and printed[#printed]:find("boom", 1, true))
check("not in combat without the game", ns.InCombat() == false)
InCombatLockdown = function() return true end
check("in combat when the game says so", ns.InCombat() == true)
InCombatLockdown = nil
GetServerTime = function() return 1234 end
check("server time from the game", ns.ServerNow() == 1234)
GetServerTime = nil
check("server time falls back to the clock", ns.ServerNow() == now)
check("key count", ns.Count({ a = 1, b = 2, [5] = 3 }) == 3 and ns.Count(nil) == 0)
check("class-coloured name", ns.ClassName("Ann", "ff0000") == "|cffff0000Ann|r" and ns.ClassName("Ann", nil) == "Ann")
-- WHAT: The ticker (#32): runs only once the interval has passed, then starts counting again; a function interval is
--       read each time.
local ticked, f = 0, Test.Frame()
local every = 30
ns.Every(f, function() return every end, function() ticked = ticked + 1 end)
f.scripts.OnUpdate(f, 20); f.scripts.OnUpdate(f, 5)
check("ticker waits for its interval", ticked == 0)
f.scripts.OnUpdate(f, 6)
check("ticker runs once the interval has passed", ticked == 1)
every = 5
f.scripts.OnUpdate(f, 5)
check("ticker reads a changed interval", ticked == 2)
-- WHAT: The border (#21): four edges, 1 pixel thick, painted together.
local made = {}
local host = { CreateTexture = function(_, _, layer)
	local t = { layer = layer, SetPoint = function() end, SetWidth = function(self, w) self.w = w end,
		SetHeight = function(self, h) self.h = h end, SetColorTexture = function(self, r, g, b, al) self.c = { r, g, b, al } end }
	made[#made + 1] = t
	return t
end }
local edges = ns.UI.Paint(ns.UI.Border(host), { 0.5, 0.4, 0.3 })
check("border: four 1-pixel edges on the BORDER layer", #edges == 4 and edges[1].h == 1 and edges[3].w == 1 and edges[1].layer == "BORDER")
check("border: painted together", edges[4].c[1] == 0.5 and edges[4].c[3] == 0.3 and edges[4].c[4] == 1)
check("border: another layer when asked", ns.UI.Border(host, "OVERLAY")[1].layer == "OVERLAY")
-- WHAT: A missing file explains itself (#27). WHY: Files added since the last full restart don't load on /reload.
ns.Tracker = nil
SlashCmdList.COLLECTORSCODEX("tracktest")
check("a missing file says to restart", printed[#printed]:find("the tracker file didn't load; restart the game fully.", 1, true))

Test.Done()
