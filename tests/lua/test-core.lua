-- Tests for Core.lua: saved data, the /codex command and the AddOns-menu entry.
-- Usage: node tests/lua/run.js test-core.lua addon/CollectorsCodex/Core.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-ins for the game: an event frame that keeps its handler, the clock, the slash list, chat.
-- WHAT: `registered` is the set of events the frame listens to. WHY: Core must listen for its own load only (#46).
local handler, frame
local registered = {}
function CreateFrame()
	frame = { RegisterEvent = function(_, e) registered[e] = true end, UnregisterEvent = function(_, e) registered[e] = nil end,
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

check("version set", ns.VERSION == "0.5.2")
check("/codex registered", SLASH_COLLECTORSCODEX1 == "/codex" and type(SlashCmdList.COLLECTORSCODEX) == "function")
check("compartment hooks exist", type(CollectorsCodex_OnCompartmentClick) == "function"
	and type(CollectorsCodex_OnCompartmentEnter) == "function" and type(CollectorsCodex_OnCompartmentLeave) == "function")
check("waits for its own ADDON_LOADED", registered.ADDON_LOADED and CollectorsCodexDB == nil)

-- WHAT: Another addon loading does nothing; this one creates the saved data.
handler(frame, "ADDON_LOADED", "SomeOtherAddon")
check("other addon's load ignored", CollectorsCodexDB == nil)
handler(frame, "ADDON_LOADED", "CollectorsCodex")
check("saved data created", type(CollectorsCodexDB) == "table" and CollectorsCodexDB.created == 5000
	and CollectorsCodexDB.version == "0.5.2")
check("stops listening after its load", registered.ADDON_LOADED == nil)

-- WHAT: After a /reload the game hands back the saved table; nothing in it is reset.
CollectorsCodexDB = { created = 1234, window = { page = "roster" }, version = "0.0.9", other = { kept = true } }
now = 9999
local db = ns.InitDB()
check("existing data kept across reload", db.created == 1234 and db.window.page == "roster" and db.other.kept == true)
check("version updated", db.version == "0.5.2")

-- WHAT: The command opens the window through Window.lua's function, or explains if that file is missing.
local toggled = 0
SlashCmdList.COLLECTORSCODEX("")
check("missing window file reported", #printed == 1 and printed[1]:find("restart", 1, true))
ns.ToggleWindow = function() toggled = toggled + 1 end
SlashCmdList.COLLECTORSCODEX("")
CollectorsCodex_OnCompartmentClick()
check("command and menu entry toggle the window", toggled == 2)

-- WHAT: "/codex minimap" switches the minimap button instead of the window, or explains if Minimap.lua is missing.
printed = {}
SlashCmdList.COLLECTORSCODEX("minimap")
check("missing minimap file reported", #printed == 1 and printed[1]:find("restart", 1, true) and toggled == 2)
-- WHAT: Minimap.lua's pair and its registered setting, stood in for; the setter counts its calls and keeps the value.
-- WHY:  PRD-002 #38: chat must end in the same registered setter as the Settings page, and print its own line.
local shown, switched = true, {}
ns.IsMinimapShown = function() return shown end
ns.SetMinimapShown = function(on) shown = on end
ns.RegisterSetting({ key = "minimap.shown", group = "Interface", order = 1, kind = "toggle", label = "Show minimap button",
	get = function() return ns.IsMinimapShown() end,
	set = function(v) switched[#switched + 1] = v; ns.SetMinimapShown(v) end })
printed = {}
SlashCmdList.COLLECTORSCODEX("minimap")
check("/codex minimap hides through the registered setter and says how to bring it back", switched[1] == false
	and shown == false and #printed == 1 and printed[1]:find("hidden", 1, true) and printed[1]:find("/codex minimap", 1, true))
SlashCmdList.COLLECTORSCODEX("  Minimap  ")
check("/codex minimap goes through the registered setter, any case or spacing", #switched == 2 and switched[2] == true
	and shown == true and #printed == 2 and printed[2]:find("shown", 1, true) and toggled == 2)
SlashCmdList.COLLECTORSCODEX("something else")
check("other words still open the window", toggled == 3 and #switched == 2)

-- WHAT: "/codex ask" (#62) asks the target through CardNpcs.lua, or explains why it can't.
printed = {}
SlashCmdList.COLLECTORSCODEX("ask")
check("missing opponents file reported", #printed == 1 and printed[1]:find("restart", 1, true) and toggled == 3)
local asked, isRetail = 0, ns.Game.IsRetail
local practised = 0
ns.CardNpcs = { Ask = function() asked = asked + 1 end, Practice = function() practised = practised + 1 end }
SlashCmdList.COLLECTORSCODEX("Ask")
check("/codex ask asks the target", asked == 1 and #printed == 1 and toggled == 3)
SlashCmdList.COLLECTORSCODEX("practice")
check("/codex practice opens a practice match", practised == 1 and asked == 1 and #printed == 1 and toggled == 3)
ns.Game.IsRetail = function() return true end
SlashCmdList.COLLECTORSCODEX("ask")
check("on Retail it says the card game is only in Forever", asked == 1 and #printed == 2 and printed[2]:find("Forever", 1, true))
SlashCmdList.COLLECTORSCODEX("testcard")
check("testcard says so there too", #printed == 3 and printed[3]:find("Forever", 1, true))
ns.Game.IsRetail, ns.CardNpcs = isRetail, nil

-- WHAT: "/codex testcard" (#64) shows a sample of the window for an enemy's card, or says the file didn't load.
printed = {}
SlashCmdList.COLLECTORSCODEX("testcard")
check("missing card window file reported", #printed == 1 and printed[1]:find("restart", 1, true) and toggled == 3)
local sampled = 0
ns.CardDrop = { Preview = function() sampled = sampled + 1 end }
SlashCmdList.COLLECTORSCODEX("TestCard")
check("testcard shows the sample", sampled == 1 and #printed == 1 and toggled == 3)
-- WHAT: "/codex testcard set" (#74) shows the sample of a finished set's card instead.
local setSampled = 0
ns.CardDrop.PreviewSet = function() setSampled = setSampled + 1 end
SlashCmdList.COLLECTORSCODEX("testcard Set")
check("testcard set shows a set's card", setSampled == 1 and sampled == 1 and #printed == 1 and toggled == 3)
ns.CardDrop = nil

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
local on, tests, viaSetting = false, 0, 0
ns.Comms = { IsOn = function() return on end, SetOn = function(v) on = v end, ToggleTest = function() tests = tests + 1 end }
-- WHAT: A stand-in for the setting Comms.lua registers, counting calls to its setter.
-- WHY:  "/codex community" must end in the registered setter, the same one the Settings page uses (ADR-020, #36).
ns.RegisterSetting({ key = "community.on", group = "Community", order = 1, kind = "toggle", label = "Community",
	get = function() return on end, set = function(v) viaSetting = viaSetting + 1; ns.Comms.SetOn(v) end })
printed = {}
SlashCmdList.COLLECTORSCODEX("Community")
check("/codex community turns it on and says so", on == true and printed[1]:find("community on", 1, true))
SlashCmdList.COLLECTORSCODEX("community")
check("again turns it off and says so", on == false and printed[2]:find("community off", 1, true))
check("/codex community goes through the registered setter", viaSetting == 2, viaSetting)
SlashCmdList.COLLECTORSCODEX("commtest")
check("/codex commtest toggles test mode", tests == 1 and toggled == 3)

-- WHAT: "/codex hidecard" switches the hidden card; "/codex card First Last" opens a card by name (issue #11).
printed = {}
SlashCmdList.COLLECTORSCODEX("hidecard")
check("hidecard without the file explains", printed[1] and printed[1]:find("restart the game fully", 1, true))
local hidden, opened, setterCalls = false, nil, 0
-- WHAT: CardView's SetHidden is left out of the stand-in, which counts setter calls instead.
-- WHY:  CardView.lua (not loaded here) registers "card.hidden"; a stub registration proves the command changes the
--       value only through the registered setter, the one the Settings page uses (PRD-002 #37, ADR-020).
ns.CardView = { IsHidden = function() return hidden end, Open = function(n) opened = n end }
ns.RegisterSetting({ key = "card.hidden", group = "Community", order = 2, kind = "toggle", label = "Hide my card from other players",
	get = function() return hidden end, set = function(v) hidden = v; setterCalls = setterCalls + 1 end })
printed = {}
SlashCmdList.COLLECTORSCODEX("hidecard")
check("/codex hidecard hides and says so", hidden == true and printed[1]:find("hidden", 1, true))
check("/codex hidecard goes through the registered setter", setterCalls == 1)
SlashCmdList.COLLECTORSCODEX("HideCard")
check("again shows it", hidden == false and printed[2]:find("can be viewed", 1, true) and setterCalls == 2)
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
-- WHAT: The one secret-value check (PRD-003 story 40). WHY: Every file that reads game values relies on it.
check("nothing is secret without the game's call", ns.IsSecret("x") == false and ns.IsSecret(nil) == false)
issecretvalue = function(v) return v == "x" end
check("secret when the game says so", ns.IsSecret("x") == true and ns.IsSecret("y") == false)
issecretvalue = nil
-- WHAT: The back button's page: the page on screen, never the page itself, and what a closed window gives.
local hadCurrent, was, album = ns.CurrentPage, { id = "here", title = "Here" }, { id = "album", title = "Album" }
ns.CurrentPage = nil
check("back page without a window keeps the last one", ns.BackPage("set", was) == was)
ns.CurrentPage = function() return "card", "Card" end
local to = ns.BackPage("set", was, album)
check("back page is the page on screen", to.id == "card" and to.title == "Card")
check("back page is never the page itself", ns.BackPage("card", was, album) == was)
ns.CurrentPage = function() return nil end
check("back page with the window closed", ns.BackPage("set", was, album) == album and ns.BackPage("set", was) == was)
ns.CurrentPage = hadCurrent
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
-- WHAT: The settings list (PRD-002 #35): the set size is registered by Core itself, as a number from 2 to 10.
local size = ns.Setting("sets.minPieces")
check("set size is a registered setting", size and size.kind == "number" and size.min == 2 and size.max == 10
	and size.group == "Sets" and size.get() == ns.InitDB().sets.minPieces)
-- WHAT: "/codex setsize" ends in the registered setter. WHY: Chat and the page share one setter (story 28).
local realSet, got = size.set, nil
size.set = function(v) got = v end
SlashCmdList.COLLECTORSCODEX("setsize 6")
check("/codex setsize goes through the registered setter", got == 6)
size.set = realSet
refreshed = 0
check("the set-size setting saves and redraws", ns.ChangeSetting("sets.minPieces", 7) == 7
	and CollectorsCodexDB.sets.minPieces == 7 and size.get() == 7 and refreshed == 1)
check("set size is clamped and rounded", ns.ChangeSetting("sets.minPieces", 12) == 10 and ns.ChangeSetting("sets.minPieces", 1) == 2
	and ns.ChangeSetting("sets.minPieces", 4.6) == 5 and CollectorsCodexDB.sets.minPieces == 5)
check("a non-number or unknown key changes nothing", ns.ChangeSetting("sets.minPieces", "x") == nil
	and ns.ChangeSetting("no.such", 3) == nil and CollectorsCodexDB.sets.minPieces == 5)

-- WHAT: Registering: a toggle round trip, a duplicate key and malformed settings refused.
local flag = false
local function Toggle(key, group, order, label)
	return { key = key, group = group, order = order, label = label, kind = "toggle",
		get = function() return flag end, set = function(v) flag = v end }
end
check("a toggle registers", ns.RegisterSetting(Toggle("t.flag", "Community", 2, "Flag")) == true)
check("a duplicate key is refused", ns.RegisterSetting(Toggle("t.flag", "Interface", 1, "Other")) == false
	and ns.Setting("t.flag").label == "Flag")
check("a setting without a setter is refused", ns.RegisterSetting({ key = "t.bad", kind = "toggle", get = function() end }) == false)
check("an unknown kind is refused", ns.RegisterSetting({ key = "t.bad", kind = "slider", get = function() end, set = function() end }) == false)
check("a number without limits is refused", ns.RegisterSetting({ key = "t.bad", kind = "number", get = function() end, set = function() end }) == false
	and ns.Setting("t.bad") == nil)
check("a toggle gets true or false", ns.ChangeSetting("t.flag", 1) == true and flag == true
	and ns.ChangeSetting("t.flag", nil) == false and flag == false)
-- WHAT: Listing order: Sets, Cards, Community, Interface, then other groups by name; within a group by order, then label.
ns.RegisterSetting(Toggle("t.z", "Zeta", 1, "Z"))
ns.RegisterSetting(Toggle("t.card", "Cards", 1, "Cards"))
ns.RegisterSetting(Toggle("t.ui", "Interface", 1, "Button"))
ns.RegisterSetting(Toggle("t.alpha", "Alpha", 1, "A"))
ns.RegisterSetting(Toggle("t.c1b", "Community", 1, "B"))
ns.RegisterSetting(Toggle("t.c1a", "Community", 1, "A"))
local keys = {}
for _, s in ipairs(ns.Settings()) do keys[#keys + 1] = s.key end
check("settings listed by group, order, then label", table.concat(keys, ",")
	== "sets.minPieces,t.card,t.c1a,t.c1b,community.on,t.flag,card.hidden,t.ui,minimap.shown,t.alpha,t.z", table.concat(keys, ","))
local list = ns.Settings()
list[1] = nil
check("the listing is a copy", ns.Settings()[1].key == "sets.minPieces")

-- WHAT: A missing file explains itself (#27). WHY: Files added since the last full restart don't load on /reload.
ns.Tracker = nil
SlashCmdList.COLLECTORSCODEX("tracktest")
check("a missing file says to restart", printed[#printed]:find("the tracker file didn't load; restart the game fully.", 1, true))

-- ---------------------------------------------------------------------------------------------
-- Game info (PRD-003 #40): Forever or Retail and the max level
-- ---------------------------------------------------------------------------------------------

-- WHAT: No version (the tests so far) counts as Forever. WHY: Nothing changes unless the game says it's Retail.
check("no game version counts as Forever", ns.Game.IsRetail() == false and ns.Game.Name() == "Forever"
	and ns.Game.MaxLevel() == 60)
function GetBuildInfo() return "1.60.1", "1", "Dec 1 2026", 11509 end
GetMaxLevelForPlayerExpansion = function() return 80 end
check("Forever's version is Forever, capped at 60 whatever the game's call says", ns.Game.IsRetail() == false
	and ns.Game.MaxLevel() == 60)
function GetBuildInfo() return "12.0.7", "1", "Dec 1 2026", 120007 end
check("a 12.x version is Retail, with the game's max level", ns.Game.IsRetail() == true
	and ns.Game.Name() == "Retail" and ns.Game.MaxLevel() == 80)
GetMaxLevelForPlayerExpansion = nil
GetMaxPlayerLevel = function() return 70 end
check("Retail falls back to the older max-level call", ns.Game.MaxLevel() == 70)
GetMaxPlayerLevel = nil
check("Retail with no max-level call falls back to 60", ns.Game.MaxLevel() == 60)

-- WHAT: A Retail login prints nothing, and Core doesn't listen for it. WHY: The "in progress" line went when Retail
--       release 1 shipped (#46); Forever never had one.
local before = #printed
check("doesn't listen for login", registered.PLAYER_LOGIN == nil)
handler(frame, "PLAYER_LOGIN")
check("Retail login prints nothing", #printed == before, printed[#printed])

-- WHAT: The community words run on Retail, "/codex today" among them. WHY: Retail has daily picks since #49.
ns.Records, ns.Calendar = { Report = function() return "records ran." end }, { Report = function() return "today ran." end }
SlashCmdList.COLLECTORSCODEX("today")
check("/codex today runs on Retail", printed[#printed]:find("today ran.", 1, true), printed[#printed])
SlashCmdList.COLLECTORSCODEX("records")
check("/codex records runs on Retail", printed[#printed]:find("records ran.", 1, true), printed[#printed])
ns.Records, ns.Calendar = nil, nil
local hadView = ns.CardView
ns.CardView = {}
SlashCmdList.COLLECTORSCODEX("card")
check("the card usage names a realm on Retail", printed[#printed]:find("Name-Realm", 1, true), printed[#printed])
ns.CardView = hadView

-- WHAT: A setting can say it doesn't apply here; it's left off the list. WHY: The Settings page hides it (#40).
ns.RegisterSetting({ key = "t.retailOff", group = "Community", kind = "toggle", label = "Off here",
	get = function() return true end, set = function() end, available = function() return not ns.Game.IsRetail() end })
local seen = false
for _, s in ipairs(ns.Settings()) do if s.key == "t.retailOff" then seen = true end end
check("a setting not available here is left off the list on Retail", not seen)
function GetBuildInfo() return "1.60.1" end
seen = false
for _, s in ipairs(ns.Settings()) do if s.key == "t.retailOff" then seen = true end end
check("the same setting is listed on Forever", seen)

-- WHAT: The game report with no transmog-set API: every call is "missing" and no set is counted.
-- WHY:  #39: the report must answer in a game that lacks the calls, not error.
function GetBuildInfo() return "1.60.1", "71619", "Dec 1 2026", 11509 end
local r = ns.Game.Report()
check("game report names the game, version, build, interface and max level", r.game == "Forever"
	and r.version == "1.60.1" and r.build == "71619" and r.interface == 11509 and r.maxLevel == 60)
check("game report with no transmog API says missing and counts no sets", r.sets == 0
	and r.calls["C_TransmogSets.GetAllSets"] == "missing" and r.calls["C_TransmogSets.GetBaseSets"] == "missing"
	and r.calls["C_TransmogSets.GetSetInfo"] == nil)

-- WHAT: A faked Retail transmog API: two sets, one call that errors, one that returns a secret value.
-- WHY:  The report counts the sets, tries the per-set calls on the first, and survives an error or a secret value.
function GetBuildInfo() return "12.1.7", "71586", "Dec 1 2026", 120107 end
function GetMaxLevelForPlayerExpansion() return 90 end
local SECRET = {}
function issecretvalue(v) return v == SECRET end
C_TransmogSets = {
	GetAllSets = function() return { { setID = 7, baseSetID = 5, name = "Test Set", expansionID = 9 }, { setID = 8 } } end,
	GetBaseSets = function() return { { setID = 5 } } end,
	GetSetInfo = function(id) return { setID = id, name = "Test Set" } end,
	GetVariantSets = function(id) return id == 5 and { { setID = 7 }, { setID = 8 } } or {} end,
	GetSetPrimaryAppearances = function() return { { appearanceID = 301, collected = false } } end,
	GetAllSourceIDs = function() error("not on this client") end,
	GetSourcesForSlot = function(_, slot) return slot == 5 and { { sourceID = 301, itemID = 1001 } } or {} end,
}
C_TransmogCollection = { GetSourceInfo = function() return SECRET end }
r = ns.Game.Report()
check("game report on Retail counts sets and base sets", r.game == "Retail" and r.interface == 120107
	and r.maxLevel == 90 and r.sets == 2 and r.baseSets == 1)
check("game report tries the per-set calls on the first set", r.calls["C_TransmogSets.GetSetInfo"] == "works"
	and r.variants == 2 and r.primary == 1 and r.firstSet:find("setID=7", 1, true)
	and r.calls["C_TransmogSets.GetSourcesForSlot"] == "works" and r.slotFields:find("itemID=1001", 1, true))
check("a call that errors is noted, not raised", (r.calls["C_TransmogSets.GetAllSourceIDs"] or ""):find("^error: ")
	~= nil, r.calls["C_TransmogSets.GetAllSourceIDs"])
check("a secret value is noted and not kept", r.calls["C_TransmogCollection.GetSourceInfo"] == "secret value"
	and (r.sourceFields or "") == "")

-- WHAT: /codex gameinfo prints the report and saves it under the game's name. WHY: Read after logout (#39).
before = #printed
SlashCmdList.COLLECTORSCODEX("gameinfo")
check("/codex gameinfo prints the report", #printed > before + 3
	and printed[before + 1]:find("gameinfo: Retail 12.1.7 (build 71586), interface 120107", 1, true), printed[before + 1])
check("/codex gameinfo saves the report under the game", CollectorsCodexDB.gameinfo
	and CollectorsCodexDB.gameinfo.Retail and CollectorsCodexDB.gameinfo.Retail.sets == 2
	and CollectorsCodexDB.gameinfo.Retail.at == now)
C_TransmogSets, C_TransmogCollection, issecretvalue, GetMaxLevelForPlayerExpansion = nil, nil, nil, nil
GetBuildInfo = nil

-- WHAT: An item's expansion (PRD-003 #43) from a faked item info, whose 15th result it is.
-- WHY:  Not loaded (no results), "doesn't say" (Classic's 254), a secret value, an error and a missing call are all unknown.
local G = ns.Game
check("item expansion: unknown without the game's call", G.ItemExpansion(1) == nil)
local SECRET_EXP = 5
C_Item = { GetItemInfo = function(id)
	if id == 1 then return nil end
	if id == 6 then error("no") end
	local exp = ({ [2] = 0, [3] = 11, [4] = 254, [5] = SECRET_EXP })[id]
	return "Name", "link", 3, 50, 42, "Armor", "Mail", 1, "INVTYPE_LEGS", 1, 1, 4, 3, 1, exp, nil, false
end }
issecretvalue = function(v) return v == SECRET_EXP end
check("item expansion: Classic is 0, Midnight 11", G.ItemExpansion(2) == 0 and G.ItemExpansion(3) == 11)
check("item expansion: unknown when not loaded, 254, secret, erroring or no item", G.ItemExpansion(1) == nil
	and G.ItemExpansion(4) == nil and G.ItemExpansion(5) == nil and G.ItemExpansion(6) == nil and G.ItemExpansion(nil) == nil)
C_Item, issecretvalue = nil, nil
check("expansion names, and one newer than the list", G.ExpansionName(0) == "Classic" and G.ExpansionName(11) == "Midnight"
	and G.ExpansionName(12) == "Expansion 13")

Test.Done()
