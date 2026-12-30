-- Tests for the community's data per realm on Retail (PRD-003 #47): the realm key from the connected-realm list, two
-- realms kept apart, two connected realms sharing, and Forever's saved data unchanged.
-- Usage: node tests/lua/run.js test-realmdata.lua addon/CollectorsCodex/Core.lua
-- WHAT: Loads the real Core, Grades, Card, Comms, CardView, Records, Calendar, Community and Season files together.
-- WHY:  "Never mixes" is about all of them writing one saved table; each file's own tests cover its other behaviour.
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-ins for the game: frames, timers that never fire, clocks and chat.
CreateFrame = Test.Fake
C_Timer = { After = function() end, NewTicker = function() end }
function GetTime() return 0 end
local server = os.time({ year = 2026, month = 12, day = 20, hour = 12 })
function GetServerTime() return server end
function time() return server end
C_DateAndTime = { GetCurrentCalendarTime = function()
	return { year = 2026, month = 12, monthDay = 20, hour = 12, minute = 0 }
end }
Test.StubChat("Me Myself")

-- WHAT: The connected-realm groups: Zuljin, Aerie Peak and Area 52 are one group; Malganis has no connections, for
--       which the game gives an empty list. `realm` is the realm logged in to.
local GROUP = { "Zuljin", "AeriePeak", "Area52" }
local groups = { Zuljin = GROUP, AeriePeak = GROUP, Area52 = GROUP, Malganis = {} }
local realm = "Zuljin"
local function RealmList() return groups[realm] end

-- WHAT: Which game is running. WHY: The same files run as Retail and as Forever below.
local version
function GetBuildInfo() return version, "1", "Dec 1 2026", 1 end

-- ---------------------------------------------------------------------------------------------
-- The realm key
-- ---------------------------------------------------------------------------------------------

version = "12.1.7"
local G = Test.Namespace().Game
check("no realm known yet: no key and no realms", G.RealmKey() == nil and #G.Realms() == 0)
function GetNormalizedRealmName() return realm end
C_AutoComplete = { GetAutoCompleteRealms = RealmList }
check("the key is the group's lowest realm name", G.RealmKey() == "AeriePeak", G.RealmKey())
local same = true
for _, r in ipairs(GROUP) do realm = r; same = same and G.RealmKey() == "AeriePeak" end
check("every realm in the group gives the same key", same)
groups.Zuljin, realm = { "Area52", "Zuljin", "AeriePeak" }, "Zuljin"
check("the list's order doesn't matter, and no realm is listed twice", G.RealmKey() == "AeriePeak" and #G.Realms() == 3)
check("the game's own list isn't changed", groups.Zuljin[1] == "Area52")
groups.Zuljin = { "Area52", "AeriePeak" }
check("a list without the own realm still counts it", #G.Realms() == 3 and G.RealmKey() == "AeriePeak")
groups.Zuljin = GROUP
realm = "Malganis"
check("a realm with no connections is its own key", G.RealmKey() == "Malganis")

-- WHAT: The list call under its older global name. WHY: Patch 12.0.5 moved it into C_AutoComplete.
realm, C_AutoComplete, GetAutoCompleteRealms = "Zuljin", nil, RealmList
check("the older global call works too", G.RealmKey() == "AeriePeak")
GetAutoCompleteRealms = function() error("not on this client") end
check("a list call that errors leaves the own realm", G.RealmKey() == "Zuljin")
GetAutoCompleteRealms = nil
check("a missing list call leaves the own realm", G.RealmKey() == "Zuljin")
C_AutoComplete = { GetAutoCompleteRealms = RealmList }

-- WHAT: Before login only the display name is known. WHY: The group isn't known then either, so there's no key yet.
GetNormalizedRealmName = function() return nil end
GetRealmName = function() return "Zuljin" end
check("before login the display name isn't used as a key", G.RealmKey() == nil)
GetRealmName = nil

-- WHAT: Secret values are left out. WHY: PRD-003 story 40.
function issecretvalue(v) return v == "Secret" or v == GROUP end
GetNormalizedRealmName = function() return "Secret" end
check("a secret realm name gives no key", G.RealmKey() == nil)
function GetNormalizedRealmName() return realm end
check("a secret list leaves the own realm", G.RealmKey() == "Zuljin")
issecretvalue = nil

version = "1.60.1"
check("Forever has no realm key", G.RealmKey() == nil)

-- ---------------------------------------------------------------------------------------------
-- The community's data
-- ---------------------------------------------------------------------------------------------

-- WHAT: The real files in one namespace, with the community switched on and fresh saved data.
-- WHY:  Retail's community stays off until #48, so its files would stop at load; what they save is tested ahead of it.
local function Load()
	CollectorsCodexDB = nil
	local ns = Test.Namespace { Print = function() end, RefreshOpenPage = function() end, RegisterPage = function() end }
	ns.Game.Community = function() return true end
	for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Card.lua", "Comms.lua", "CardView.lua", "Records.lua",
		"Calendar.lua", "Community.lua", "Season.lua" }) do
		assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
	end
	return ns
end

-- WHAT: One of everything the community saves, through the same functions the game calls: a record, a standing and a
--       find from `who`, own points, a hunt, the Commission, and `who`'s card.
local function Play(ns, who, grade)
	local key = who:lower()
	ns.Records.OnRecords(who, { "set:1", "Alpha", grade, who, key, server })
	ns.Season.OnStanding(who, { key, who, "2026-12", grade, server })
	ns.Season.OnFind(who, { who, key, 7, "Gloves", server })
	ns.Season.OnRoll({ g = grade, src = "drop", at = server }, 9, "[Hat]")
	ns.Community.OnNotice(who, ns.Community.Fields({ poster = who, at = server, zone = "Westfall", text = "hunting" }))
	ns.Calendar.OnPiece(ns.Calendar.Today().commission, "drop")
	ns.CardView.state = { name = who, key = key, status = "asking" }
	ns.CardView.OnCard(who, { "1", 1, 2, 3, "X", 0, 0, 0, 0, 0, 0, 0, 0 }, key)
end

-- WHAT: What the community shows now, as one line: the record's holder, own place and points, the Hall's finds, the
--       hunts, the streak, and whose card is saved. WHY: One comparison covers every kind of data.
local function Shown(ns)
	local rec, place, of, points = ns.Records.For("set:1"), ns.Season.Standing()
	local finds, hunts, cards = {}, {}, {}
	for i, f in ipairs(ns.Season.DB().hall.finds) do finds[i] = f.name end
	for i, n in ipairs(ns.Community.List(ns.Community.DB(), server)) do hunts[i] = n.poster end
	for i, who in ipairs({ "Ann", "Bob" }) do
		local st = { key = who:lower() }
		ns.CardView.UseSavedCard(st)
		if st.status == "card" then cards[#cards + 1] = who end
	end
	return table.concat({ rec and rec.holder or "-", (rec and rec.g) or "-", tostring(place), of, points,
		table.concat(finds, "+"), table.concat(hunts, "+"), ns.Calendar.DB().count, table.concat(cards, "+") }, " ")
end

-- WHAT: The community's saved tables. WHY: Checked to be under the realm key on Retail and at the top on Forever.
local KINDS = { "records", "season", "standings", "hall", "board", "streak", "cards" }
local function Has(t, all)
	for _, k in ipairs(KINDS) do if (t[k] ~= nil) ~= all then return false, k end end
	return true
end

-- WHAT: Logs in to a realm: the files load again over the saved data. WHY: Changing realm always means a new login.
local function LogIn(to)
	local kept = CollectorsCodexDB
	realm = to
	local ns = Load()
	CollectorsCodexDB = kept
	return ns
end

-- WHAT: The line Shown gives with nothing saved, and after Ann's and Bob's Play.
local NOTHING = "- - nil 0 0   0 "
local ANN, BOB = "Ann 80 2 2 8 Ann Ann 1 Ann", "Bob 60 2 2 6 Bob Bob 1 Bob"

version = "12.1.7"
CollectorsCodexDB = nil
local ns = LogIn("Zuljin")
Play(ns, "Ann", 80)
check("Retail: a realm shows its own data", Shown(ns) == ANN, Shown(ns))
check("Retail: every kind is under the realm key", Has(CollectorsCodexDB.realms.AeriePeak, true))
check("Retail: none of it is at the top of the saved data", Has(CollectorsCodexDB, false))

ns = LogIn("Malganis")
check("Retail: another realm shows none of it", Shown(ns) == NOTHING, Shown(ns))
Play(ns, "Bob", 60)
check("Retail: the other realm then shows only its own", Shown(ns) == BOB, Shown(ns))

ns = LogIn("Area52")
check("Retail: a connected realm shares the first realm's data", Shown(ns) == ANN, Shown(ns))
check("Retail: one table per group", ns.Count(CollectorsCodexDB.realms) == 2)
check("Retail: grades stay account-wide", CollectorsCodexDB.grades ~= nil
	and CollectorsCodexDB.realms.AeriePeak.grades == nil)

-- WHAT: With the realm not known yet, nothing is saved. WHY: It would land under the wrong realm.
ns = LogIn(nil)
Play(ns, "Bob", 90)
check("Retail: nothing is saved while the realm isn't known", ns.Count(CollectorsCodexDB.realms) == 2
	and Has(CollectorsCodexDB, false))
ns = LogIn("Zuljin")
check("Retail: the realms' data is untouched by it", Shown(ns) == ANN, Shown(ns))

-- WHAT: Forever, with a realm and connected realms the game would name. WHY: They must make no difference there.
version = "1.60.1"
CollectorsCodexDB = nil
ns = LogIn("Zuljin")
Play(ns, "Ann", 80)
check("Forever: every kind stays at the top of the saved data", Has(CollectorsCodexDB, true))
check("Forever: no per-realm data is made", CollectorsCodexDB.realms == nil)
ns = LogIn("Malganis")
check("Forever: saved data is read back as before", Shown(ns) == ANN, Shown(ns))

-- ---------------------------------------------------------------------------------------------
-- The game report
-- ---------------------------------------------------------------------------------------------

-- WHAT: /codex gameinfo's realm line. WHY: The one way to see the key in game while Retail's community is off.
local function RealmLine()
	for _, line in ipairs(ns.Game.ReportLines(ns.Game.Report())) do if line:find("^Realm key") then return line end end
end
realm = "Zuljin"
check("the game report has no realm line on Forever", RealmLine() == nil)
version = "12.1.7"
check("the game report names the realm key and the group", RealmLine()
	== "Realm key: AeriePeak (realms: AeriePeak, Area52, Zuljin).", RealmLine())

Test.Done()
