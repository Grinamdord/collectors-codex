-- Tests for the community on Retail (PRD-003 #48): every community file loads, the channel is joined, names always carry
-- their realm (so same-named players of a connected group stay apart), and the daily picks come from Retail's own zone
-- list by the realm key (#49).
-- Usage: node tests/lua/run.js test-retail.lua addon/CollectorsCodex/Community.lua
-- WHAT: Loads the real Comms, CardView, Records, Calendar, Season, Community, Card and Here files into one namespace.
-- WHY:  The behaviour is the files together on a Retail client; each file's own tests run as Forever.
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: A Retail client: a 12.x version, on the realm Zuljin. WHY: ns.Game reads both each time it's asked.
function GetBuildInfo() return "12.0.7", "1", "Dec 1 2026", 120007 end
GetMaxLevelForPlayerExpansion = function() return 80 end
local realm = "Zuljin"
function GetNormalizedRealmName() return realm end
C_AutoComplete = { GetAutoCompleteRealms = function() return { "Zuljin", "AeriePeak" } end }

-- WHAT: Stand-ins for the game: frames that keep text, kept timers, clocks, and secret values.
function CreateFrame() return Test.Fake() end
local _, RunTimers = Test.StubTimers()
function GetTime() return 0 end
local server = os.time({ year = 2026, month = 12, day = 20, hour = 12 })
function GetServerTime() return server end
time = function() return server end
C_DateAndTime = { GetCurrentCalendarTime = function()
	return { year = 2026, month = 12, monthDay = 20, hour = 12, minute = 0 }
end }
local secret = {}
function issecretvalue(v) return v ~= nil and secret[v] == true end

-- WHAT: The chat calls: the own name comes without a realm, as Retail gives it; the channel's rows are { name, guid };
--       sent messages are kept. WHY: These are the places a bare name gets in.
Test.StubChat("Me")
local sent, joined, rows = {}, {}, {}
C_ChatInfo = {
	SendAddonMessage = function(_, text, dist, target) sent[#sent + 1] = { text = text, dist = dist, target = target }; return 0 end,
	GetChannelRosterInfo = function(_, k) return rows[k][1], false, false, rows[k][2] end,
}
JoinTemporaryChannel = function(name) joined[#joined + 1] = name end
GetChannelName = function() return joined[1] and 5 or 0 end
function GetNumDisplayChannels() return 1 end
function GetChannelDisplayInfo() return "5. CollectorsCodex", false, false, 5, #rows end
function SetSelectedDisplayChannel() end
function GetPlayerInfoByGUID(guid)
	if guid == "g-far" then return "Mage", "MAGE", "Orc", "Orc", 2, "Cat", "AeriePeak" end
	if guid == "g-near" then return "Mage", "MAGE", "Orc", "Orc", 2, "Bob", "" end
end
-- WHAT: A chat window with the current client's RemoveChannel method and no old global. WHY: Hiding must use it.
local hidden
NUM_CHAT_WINDOWS = 1
ChatFrame1 = { RemoveChannel = function(_, name) hidden = name end }

CollectorsCodexDB = nil
local pages, printed, opened = {}, {}, nil
local ns = Test.Namespace {
	Print = function(s) printed[#printed + 1] = s end,
	RefreshOpenPage = function() end,
	RegisterPage = function(p) pages[p.id] = p end,
	OpenPage = function(id) opened = id end,
}
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Comms.lua", "CardView.lua", "Records.lua", "Calendar.lua",
	"Community.lua", "Season.lua", "Card.lua", "Here.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
local C, V = ns.Comms, ns.CardView

-- ---------------------------------------------------------------- what runs on Retail

check("records, seasons, the noticeboard and the calendar load", ns.Records and ns.Season
	and ns.Community and ns.Calendar and ns.Game.IsRetail())
local keys = {}
for _, s in ipairs(ns.Settings()) do keys[s.key] = true end
check("the community settings are on the Settings list", keys["community.on"] and keys["card.hidden"])
local tab, frame = pages.community, Test.Fake()
tab.Build(frame)
tab.Refresh(frame)
check("the Community tab shows the noticeboard", tab.title == "Community"
	and tostring(frame.count.text):find("No notices up", 1, true), frame.count.text)

-- ---------------------------------------------------------------- full names

check("a bare name gets the own realm", C.Qualify("Ann") == "Ann-Zuljin", C.Qualify("Ann"))
check("a name with a realm keeps it", C.Qualify("Ann-AeriePeak") == "Ann-AeriePeak"
	and C.Qualify("Ann-AeriePeak", "Zuljin") == "Ann-AeriePeak")
check("a realm given apart is used, in the short form", C.Qualify("Ann", "Aerie Peak") == "Ann-AeriePeak"
	and C.Qualify("Ann-Azjol-Nerub") == "Ann-AzjolNerub" and C.Qualify("Ann", "") == "Ann-Zuljin")
check("no name gives nothing", C.Qualify(nil) == nil and C.Qualify("") == nil and C.Qualify("-Zuljin") == nil)
secret.Hush = true
check("a secret name or realm gives nothing, not the own realm", C.Qualify("Hush") == nil and C.Qualify("Ann", "Hush") == nil)
check("the own name carries the realm", C.Self() == "Me-Zuljin", C.Self())
realm = nil
check("no realm known yet: no bare name gets out", C.Self() == nil and C.Qualify("Ann") == nil
	and C.Qualify("Ann-AeriePeak") == "Ann-AeriePeak")
realm = "Zuljin"

-- ---------------------------------------------------------------- the channel and whispers

-- WHAT: The own character, a namesake of Bob on each realm, one bare name whose GUID gives another realm, and one on
--       the own realm.
rows = { { "Me" }, { "Bob", "g-near" }, { "Bob-AeriePeak" }, { "Cat", "g-far" }, { "Dan" } }
check("the community is on by default on Retail", C.IsOn())
C.Start()
RunTimers()
check("the channel is joined", C.joined and joined[1] == "CollectorsCodex")
check("the channel is hidden from chat the current way", hidden == "CollectorsCodex", hidden)
for t = 100, 130, 2 do C.Tick(t) end
local to, whispers = {}, 0
for _, s in ipairs(sent) do if s.dist == "WHISPER" then to[s.target] = s.text; whispers = whispers + 1 end end
check("everyone but me is whispered by full name", whispers == 4 and to["Bob-Zuljin"] and to["Bob-AeriePeak"]
	and to["Cat-AeriePeak"] and to["Dan-Zuljin"] and not to["Me-Zuljin"], whispers)
C.OnMessage("CCodex", "H:0.5.2", "CHANNEL", "Me-Zuljin")
check("the own channel message isn't taken for another player", C.Count() == 0)
C.OnMessage("CCodex", "A:0.5.2", "WHISPER", "Bob-Zuljin")
C.OnMessage("CCodex", "A:0.5.2", "WHISPER", "Bob-AeriePeak")
check("two players with one name are two users", C.Count() == 2 and C.users["bob-zuljin"].name == "Bob-Zuljin"
	and C.users["bob-aeriepeak"].name == "Bob-AeriePeak")
C.OnMessage("CCodex", "A:0.5.2", "WHISPER", "Bob")
check("a bare sender is the own realm's player", C.Count() == 2)
C.Refresh()
check("confirmed users stay on the next channel read", C.Count() == 2)

-- WHAT: Looking a player up: bare means the own realm first; a realm is never swapped for another.
check("a bare name finds the own realm's player", C.UserFor("bob").name == "Bob-Zuljin")
check("a full name finds that player", C.UserFor("BOB-aeriepeak").name == "Bob-AeriePeak")
C.users["bob-zuljin"] = nil
check("typed bare, with one such user: that one", C.UserFor("Bob").name == "Bob-AeriePeak")
check("a full name never finds a namesake", C.UserFor("Bob-Zuljin") == nil)

-- ---------------------------------------------------------------- cards

-- WHAT: The right-click menu on the own realm's Bob, who isn't a user, while the other realm's Bob is.
local lines = 0
local root = { CreateDivider = function() end, CreateButton = function() lines = lines + 1 end }
V.AddMenuLine(nil, root, { name = "Bob" })
check("no card line for a user's namesake", lines == 0 and V.MenuName({ name = "Bob" }) == "Bob-Zuljin")
V.AddMenuLine(nil, root, { name = "Bob", server = "AeriePeak" })
check("a card line for the user, by the menu's realm", lines == 1)
GetUnitName = function(unit) return unit == "target" and "Bob-AeriePeak" or "Me" end
check("a menu on a unit keeps its realm", V.MenuName({ unit = "target", name = "Bob" }) == "Bob-AeriePeak")

-- WHAT: The card request goes to the full name, and only that player's answer is taken.
C.Clear(C.queue)
V.Open("Dan")
check("a typed bare name is asked by full name", opened == "viewcard" and V.state.name == "Dan-Zuljin"
	and C.queue.items[1].target == "Dan-Zuljin", V.state.name)
local card = C.Pack("C", "1", 1, 2, 3, "X", 0, 0, 0, 0, 0, 0, 0, 0)
C.OnMessage("CCodex", card, "WHISPER", "Dan-AeriePeak")
check("a namesake's answer is ignored", V.state.status == "asking")
C.OnMessage("CCodex", card, "WHISPER", "Dan-Zuljin")
check("the asked player's answer shows", V.state.status == "card" and V.state.name == "Dan-Zuljin", V.state.status)

-- ---------------------------------------------------------------- hunts, seasons, records

C.Clear(C.queue)
ns.Community.Post("hunting", "Zone")
local n = ns.Community.Mine()
check("an own hunt is posted under the full name", n and n.poster == "Me-Zuljin"
	and select(2, ns.Community.RowText(n, server)):find("by Me-Zuljin", 1, true), n and n.poster)
check("and whispered to the user with it", C.queue.items[1].target == "Bob-AeriePeak"
	and C.queue.items[1].text:find("N:Me-Zuljin:", 1, true) == 1, C.queue.items[1].text)
-- WHAT: Two Bobs post; one takes his down. WHY: The board is keyed by name, so the realm keeps the other's up.
for _, who in ipairs({ "Bob-Zuljin", "Bob-AeriePeak" }) do
	C.OnMessage("CCodex", C.Pack("N", who, server, "Zone", "hunt"), "WHISPER", who)
end
C.OnMessage("CCodex", C.Pack("D", server), "WHISPER", "Bob-Zuljin")
local board = ns.Community.DB().notices
check("taking a hunt down leaves the namesake's up", board["bob-zuljin"] == nil and board["bob-aeriepeak"] ~= nil)

ns.Season.OnRoll({ g = 80, src = "drop", at = server }, 9, "[Hat]")
local own = ns.Season.DB().standings.entries[ns.Grades.DB().account]
check("the own standing has the full name", own and own.name == "Me-Zuljin", own and own.name)

-- WHAT: An own record from one finished set, through the real Update with a stand-in Album.
ns.Album = { Data = function() return { mode = "x", sets = { { key = "set:1", name = "Alpha", pieces = { { id = 9, ap = 1 } } } } } end }
ns.SetCatalogue.IsCollected = function() return true end
ns.Grades.DB().pieces[9] = { g = 80, src = "drop", first = server, best = server, real = { g = 80, at = server } }
ns.Records.Update()
check("an own record is held under the full name", ns.Records.For("set:1") and ns.Records.For("set:1").holder == "Me-Zuljin")
C.OnMessage("CCodex", C.Pack("R", "set:1", "Alpha", 90, "Bob-AeriePeak", "other", server), "WHISPER", "Bob-AeriePeak")
check("another's record shows the holder's realm", ns.Records.Line("set:1"):find("by Bob-AeriePeak", 1, true)
	and printed[#printed]:find("Bob-AeriePeak took the realm record", 1, true), ns.Records.Line("set:1"))
check("it's all kept under the realm key", CollectorsCodexDB.realms.AeriePeak.records.sets["set:1"].holder == "Bob-AeriePeak"
	and CollectorsCodexDB.records == nil)

-- ---------------------------------------------------------------- the daily picks (#49)

-- WHAT: Every zone on Retail's list: an expansion the Codex can name, a sensible level range, and a name used once.
-- WHY:  Zones are matched by name, so a name listed twice would be one place with two sets of levels.
local K = ns.Calendar
local names, bad, last = {}, {}, 0
for _, z in ipairs(K.ZONES) do
	local i = K.INFO[z]
	if names[z] or not i or i.exp < last or ns.Game.ExpansionName(i.exp):find("^Expansion")
		or i.lo < 1 or i.hi < i.lo or i.hi > 90 then bad[#bad + 1] = z end
	names[z] = true
	last = i and i.exp or last
end
check("each Retail zone has an expansion and levels, once, oldest first", #bad == 0, table.concat(bad, ", "))
local exps = {}
for _, i in pairs(K.INFO) do exps[i.exp] = true end
check("92 zones, from all twelve expansions", #K.ZONES == 92 and ns.Count(exps) == 12, #K.ZONES)
-- WHAT: Zones left out on purpose. WHY: Shared or uncertain names, a locked zone and a starting zone break Commissions.
for _, z in ipairs({ "Nagrand", "Shadowmoon Valley", "Isle of Quel'Danas", "Stranglethorn Vale", "Vashj'ir", "Nazjatar",
	"Elwynn Forest" }) do check("not on the Retail list: " .. z, not names[z]) end

-- WHAT: Picks worked out separately, in JavaScript doubles like the game's numbers, for two realm keys.
-- WHY:  Pins the list, the hash and the key text: a change that moves players' picks fails here first.
local function At(key, y, m, d, hour) return K.At({ y = y, m = m, d = d, hour = hour, min = 0 }, key) end
for _, p in ipairs({
	{ "AeriePeak", 2026, 12, 29, 0, "Azsuna", "Westfall" }, { "AeriePeak", 2026, 12, 29, 12, "Azsuna", "Thousand Needles" },
	{ "AeriePeak", 2024, 2, 29, 23, "Zuldazar", "Dustwallow Marsh" },
	{ "Malganis", 2026, 12, 29, 12, "Vale of Eternal Blossoms", "Mount Hyjal" },
	{ "Malganis", 2027, 1, 1, 0, "Southern Barrens", "Silverpine Forest" },
}) do
	local a, b = At(p[1], p[2], p[3], p[4], p[5]), At(p[1], p[2], p[3], p[4], p[5])
	check("picks for " .. p[1] .. " " .. a.date .. " " .. p[5] .. ":00", a.commission == p[6] and a.hot == p[7],
		a.commission .. "/" .. a.hot)
	check("the same key and date again give the same picks", a.commission == b.commission and a.hot == b.hot)
end

-- WHAT: Today's picks from each realm of the group, then from a realm outside it.
-- WHY:  The key must reach the hash: a connected group shares its picks, another realm has its own.
check("today's picks use the realm key", K.Today().commission == "Deepholm" and K.Today().hot == "Zul'Drak",
	K.Today().commission .. "/" .. K.Today().hot)
realm = "AeriePeak"
check("a connected realm has the same picks", K.Today().commission == "Deepholm" and K.Today().hot == "Zul'Drak")
local group = C_AutoComplete
realm, C_AutoComplete = "Malganis", { GetAutoCompleteRealms = function() return {} end }
local other = At("Malganis", 2026, 12, 20, 12)
check("another realm has its own", K.Today().commission == other.commission and K.Today().hot == other.hot
	and other.commission ~= "Deepholm", other.commission)
realm, C_AutoComplete = "Zuljin", group

-- WHAT: The lines on the Card, Here and in chat, naming each zone's expansion (and its levels in chat).
local cardPage = { streak = Test.Frame(), today = Test.Frame() }
ns.Card.FillToday(cardPage)
check("the Card shows the streak and the season", tostring(cardPage.streak.text):find(
	"^Daily streak: none yet.*Season: 1st of 1, "), cardPage.streak.text)
check("the Card names the picks with their expansions", cardPage.today.text
	== "Today: Deepholm (Cata, Commission, not done) \194\183 hot zone Zul'Drak (Wrath), 2h left", cardPage.today.text)
local here = { today = Test.Frame() }
function GetRealZoneText() return "Durotar" end
ns.Here.FillToday(here)
check("Here names them too", here.today.text == "Hot zone: Zul'Drak (Wrath), 2h left \194\183 Commission: Deepholm (Cata)",
	here.today.text)
check("/codex today adds the levels", K.Report() == "today's Commission: Deepholm (Cata, levels 30-35, Commission, not done)"
	.. " \194\183 hot zone: Zul'Drak (Wrath, levels 20-30), 2h left \194\183 daily streak: none yet.", K.Report())
check("a piece in the Commission zone completes it, for this realm only", K.OnPiece("Deepholm", "drop")
	and CollectorsCodexDB.realms.AeriePeak.streak.count == 1 and CollectorsCodexDB.streak == nil)
ns.Here.FillToday(here)
check("Here then says done", here.today.text:find("Commission: Deepholm (Cata, done)", 1, true), here.today.text)

-- ---------------------------------------------------------------- off, and Forever

C.SetOn(false)
check("turned off on Retail: nothing is sent", not C.IsOn() and C.Send("Bob-AeriePeak", "X") == false and #C.queue.items == 0)
C.SetOn(true)

-- WHAT: Back on Forever, names pass through as they are. WHY: Forever's community is unchanged.
GetBuildInfo = nil
GetUnitName = function() return "Me Myself" end
check("Forever's names are left alone", C.Self() == "Me Myself" and C.Qualify("Ann Other", "Zuljin") == "Ann Other"
	and C.FullName("Ann Other", "g-far") == "Ann Other" and V.MenuName({ name = "Ann", server = "Zuljin" }) == "Ann")
ns.Season, ns.Calendar = nil, nil
ns.Card.FillToday(cardPage)
check("a missing calendar leaves the Card's lines empty", cardPage.today.text == "" and cardPage.streak.text == "")

Test.Done()
