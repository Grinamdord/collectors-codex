-- Tests for Core.lua: saved data, the /codex command and the AddOns-menu entry.
-- Usage: node tests/lua/run.js test-core.lua addon/CollectorsCodex/Core.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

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

print(passes .. " passed, " .. fails .. " failed")
