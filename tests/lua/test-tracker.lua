-- Tests for Tracker.lua: patterns from the game's loot strings, reading lines (including "x3"), the source rules
-- (drop, craft, quest, vendor, skipped), pairing signals within the window, the chat lines, and the event flow:
-- grading set pieces only, the vendor cap, a second copy, and waiting out combat.
-- Usage: node tests/lua/run.js test-tracker.lua addon/CollectorsCodex/Tracker.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: The English client's loot strings. WHY: The tracker builds its patterns from these globals.
LOOT_ITEM_SELF = "You receive loot: %s."
LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d."
LOOT_ITEM_CREATED_SELF = "You create: %s."
LOOT_ITEM_CREATED_SELF_MULTIPLE = "You create: %sx%d."

-- WHAT: Stand-in game: frames that keep their scripts, a clock, timers run by hand, combat, the vendor hook.
local frames = {}
function CreateFrame()
	local f = { scripts = {} }
	frames[#frames + 1] = f
	return setmetatable(f, { __index = function(_, k)
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		return function() end
	end })
end
local clock, epoch = 100, 1800000000
function GetTime() return clock end
function time() return epoch end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function RunTimers() local t = timers; timers = {}; for _, fn in ipairs(t) do fn() end end
local combat = false
function InCombatLockdown() return combat end
local buyHook
function hooksecurefunc(name, fn) if name == "BuyMerchantItem" then buyHook = fn end end
local merchant = {}
function GetMerchantItemLink(i) return merchant[i] end

-- WHAT: The saved data, a set list with three pieces (one without a look), and printed lines.
local db = { created = 1796608304 }
local printed = {}
local cat = { sets = { { key = "a", pieces = { { id = 101, ap = 1 }, { id = 102, ap = 2 }, { id = 103 } } } } }
local ns = Test.Namespace {
	InitDB = function() return db end,
	Print = function(s) printed[#printed + 1] = s end,
	Album = { Data = function(skip) assert(skip == true, "the tracker must not ask for a fresh ATT check"); return cat end },
}
assert(loadfile(ADDON_DIR .. "SetCatalogue.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_DIR .. "Grades.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local T, G = ns.Tracker, ns.Grades
local events = frames[#frames]
local function fire(e, ...) events.scripts.OnEvent(events, e, ...) end
local function link(id, name) return "|cffffffff|Hitem:" .. id .. "::::::::14:::::|h[" .. name .. "]|h|r" end

-- WHAT: Patterns and reading lines.
check("pattern from a format string", T.ToPattern("You receive loot: %s.") == "^You receive loot: (.+)%.$", T.ToPattern("You receive loot: %s."))
check("positional %1$s and %2$d", ("Beute: [X]x3."):match(T.ToPattern("Beute: %1$sx%2$d.")) == "[X]")
check("magic characters escaped", ("(a+b) [X]"):match(T.ToPattern("(a+b) %s")) == "[X]")
local kind, id, l = T.Parse("You receive loot: " .. link(101, "Boots") .. ".")
check("a loot line", kind == "loot" and id == 101 and l == link(101, "Boots"))
kind, id, l = T.Parse("You receive loot: " .. link(101, "Boots") .. "x3.")
check("x3 isn't swallowed into the link", kind == "loot" and id == 101 and l == link(101, "Boots"), l)
check("an item line", (T.Parse("You receive item: " .. link(5, "Cap") .. ".")) == "item")
check("a create line", (T.Parse("You create: " .. link(6, "Robe") .. "x2.")) == "create")
check("other players' loot and money are ignored", T.Parse("Someone receives loot: " .. link(7, "Hat") .. ".") == nil
	and T.Parse("You loot 3 Copper") == nil and T.Parse(nil) == nil)
check("item numbers from links", T.ItemID(link(42, "X")) == 42 and T.ItemID("item:7") == 7 and T.ItemID(nil) == nil)

-- WHAT: The source rules and pairing.
local marks = { quest = {}, vendor = {} }
check("loot is a drop, create is crafted", T.Classify("loot", 1, 0, marks) == "drop" and T.Classify("create", 1, 0, marks) == "craft")
check("an item line without a signal is skipped", T.Classify("item", 1, 0, marks) == nil)
T.Mark(marks, "quest", 1, 10)
check("a quest signal within 2 s makes a quest reward", T.Classify("item", 1, 11.5, marks) == "quest")
check("each signal pairs once", T.Classify("item", 1, 11.5, marks) == nil)
T.Mark(marks, "vendor", 2, 10)
check("a vendor signal 3 s away doesn't pair", T.Classify("item", 2, 13, marks) == nil)
check("a vendor signal within 2 s makes a vendor buy", T.Classify("item", 2, 10.6, marks) == "vendor")
T.Mark(marks, "vendor", 3, 10); T.Mark(marks, "vendor", 3, 10.2)
check("two quick buys pair one to one", T.Classify("item", 3, 10.5, marks) == "vendor" and T.Classify("item", 3, 10.8, marks) == "vendor"
	and T.Classify("item", 3, 10.9, marks) == nil)
T.Mark(marks, "vendor", 4, 0); T.Mark(marks, "vendor", 4, 20)
check("old signals are dropped", #marks.vendor[4] == 1)

-- WHAT: Chat lines.
check("first copy line", T.ChatLine("[B]", { g = 82, src = "drop" }, nil) == "[B] 82 Superb (Drop)")
check("Masterwork line", T.ChatLine("[B]", { g = 82, mw = true, src = "craft" }, nil) == "[B] 82 Superb, Masterwork (Crafted)")
check("a better copy says what it beat", T.ChatLine("[B]", { g = 82, src = "quest" }, { g = 40 }) == "[B] 82 Superb (Quest reward), up from 40 Sturdy")
check("a worse copy says what was kept", T.ChatLine("[B]", { g = 40, src = "vendor" }, { g = 82 }) == "[B] rolled 40 Sturdy (Vendor), kept 82 Superb")

-- WHAT: The event flow. A drop of a set piece is graded at once with its chat line.
local d = G.DB()
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(101, "Boots") .. ".")
local want = G.Roll(d.account, 101, "drop", epoch)
check("a dropped set piece is graded and announced", d.pieces[101] and d.pieces[101].g == want.g and d.pieces[101].src == "drop"
	and #printed == 1 and printed[1] == T.ChatLine(link(101, "Boots"), want, nil), printed[1])
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(999, "Rag") .. ".")
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(103, "Ring") .. ".")
check("items outside the sets and pieces without a look aren't graded", d.pieces[999] == nil and d.pieces[103] == nil and #printed == 1)

-- WHAT: Quest reward with QUEST_LOOT_RECEIVED arriving after the line (it waits PUSH_WAIT first).
printed = {}
fire("CHAT_MSG_LOOT", "You receive item: " .. link(102, "Gloves") .. ".")
check("an item line waits for its signal", d.pieces[102] == nil and #timers == 1)
fire("QUEST_LOOT_RECEIVED", 555, link(102, "Gloves"), 1)
clock = clock + 1
RunTimers()
check("a quest reward after the line is graded as a quest reward", d.pieces[102] and d.pieces[102].src == "quest" and #printed == 1)

-- WHAT: An NPC hand-over (no signal) is skipped.
printed = {}
fire("CHAT_MSG_LOOT", "You receive item: " .. link(101, "Boots") .. ".")
RunTimers()
check("an item line with no signal is skipped", #printed == 0)

-- WHAT: A vendor buy through the hook, 0.5 s before the line; the vendor rule applies to the saved roll.
printed = {}
merchant[3] = link(101, "Boots")
check("the buy hook is installed", buyHook ~= nil)
epoch = epoch + 3600
buyHook(3, 1)
clock = clock + 0.5
local before = d.pieces[101]
fire("CHAT_MSG_LOOT", "You receive item: " .. link(101, "Boots") .. ".")
RunTimers()
local vroll = G.Roll(d.account, 101, "vendor", epoch)
check("a bought set piece rolls as a vendor buy", #printed == 1 and printed[1] == T.ChatLine(link(101, "Boots"), vroll, before), printed[1])
check("a vendor roll is capped with no Masterwork", vroll.g <= G.TABLE.vendorCap and not vroll.mw)
check("the second copy kept the better grade", d.pieces[101].g == math.max(before.g, vroll.g) and d.pieces[101].first == before.first)

-- WHAT: In combat: noted with the time it happened, graded and announced only when combat ends.
printed = {}
combat = true
local fightAt = epoch + 60
epoch = fightAt
fire("CHAT_MSG_LOOT", "You create: " .. link(102, "Gloves") .. ".")
local old102 = d.pieces[102]
check("nothing is graded or printed in combat", #printed == 0 and d.pieces[102] == old102)
epoch = fightAt + 500
combat = false
fire("PLAYER_REGEN_ENABLED")
local croll = G.Roll(d.account, 102, "craft", fightAt)
check("after combat it's graded with the time it was obtained", #printed == 1 and printed[1] == T.ChatLine(link(102, "Gloves"), croll, old102), printed[1])

-- WHAT: Secret values are ignored. WHY: The 12.x client can hand addons values they mustn't read.
printed = {}
function issecretvalue() return true end
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(101, "Boots") .. ".")
check("a secret line is ignored", #printed == 0)
issecretvalue = nil

-- WHAT: Test mode: other items name their source and aren't saved; a skipped item line says so; it switches off.
printed = {}
T.ToggleTest()
check("test mode switches on", T.test and printed[1]:find("tracker test on", 1, true) ~= nil)
printed = {}
fire("CHAT_MSG_LOOT", "You create: " .. link(999, "Rag") .. ".")
check("test mode names the source of other items, not saved", printed[1] == link(999, "Rag") .. ": Crafted (test: not a set piece, not graded)"
	and d.pieces[999] == nil, printed[1])
printed = {}
fire("CHAT_MSG_LOOT", "You receive item: " .. link(999, "Rag") .. ".")
RunTimers()
check("test mode says when an item line is skipped", printed[1] == link(999, "Rag") .. ": no quest or vendor signal (test: skipped)", printed[1])
T.ToggleTest()
printed = {}
fire("CHAT_MSG_LOOT", "You create: " .. link(999, "Rag") .. ".")
check("test mode switches off", not T.test and #printed == 0)

-- WHAT: The luck score's wiring (#9), with a stand-in Luck: the mob and kills are read when the loot line arrives,
--       the record is made when the piece is graded (with the piece's own record), and its text ends the chat line.
local captured, recorded = {}, {}
local mob = { npc = 1119, name = "Hammerspine", kills = 7 }
ns.Luck = {
	Capture = function(itemID) captured[#captured + 1] = itemID; return { npc = mob.npc, name = mob.name, kills = mob.kills } end,
	Record = function(itemID, p, src, at)
		recorded[#recorded + 1] = { id = itemID, p = p, src = src, at = at }
		return p.lucky and { n = src.kills, e = 20, v = "lucky" } or nil
	end,
	Text = function(r) return "dropped in " .. r.n .. " kills, expected " .. r.e .. ": " .. r.v end,
}
cat.sets[1].pieces[2].lucky = true
printed = {}
combat = true
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(102, "Gloves") .. ".")
mob.kills = 9 -- WHAT: More kills before combat ends must not change the count read at the drop.
check("a drop's mob is read at the loot line, even in combat", #captured == 1 and captured[1] == 102 and #recorded == 0)
combat = false
fire("PLAYER_REGEN_ENABLED")
check("the luck record gets the piece and the kills read at the drop", #recorded == 1 and recorded[1].id == 102
	and recorded[1].p == cat.sets[1].pieces[2] and recorded[1].src.kills == 7 and recorded[1].at == epoch)
check("the chat line ends with the luck", printed[1]:find(", dropped in 7 kills, expected 20: lucky$") ~= nil, printed[1])
printed = {}
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(101, "Boots") .. ".")
check("a drop that isn't a rare or boss drop: no luck in the line", #recorded == 2 and not printed[1]:find("dropped in", 1, true), printed[1])
captured, recorded, printed = {}, {}, {}
fire("CHAT_MSG_LOOT", "You create: " .. link(101, "Boots") .. ".")
check("other sources aren't asked for luck", #captured == 0 and #recorded == 0 and #printed == 1)
check("chat line with luck on a kept roll", T.ChatLine("[B]", { g = 40, src = "drop" }, { g = 82 }, { n = 3, e = 20, v = "lucky" })
	== "[B] rolled 40 Sturdy (Drop), kept 82 Superb, dropped in 3 kills, expected 20: lucky")
T.ToggleTest()
printed = {}
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(999, "Rag") .. ".")
check("test mode names a drop's mob and GAH's kills", printed[1] == link(999, "Rag") .. ": Drop from Hammerspine (NPC 1119, GAH has 9 kills) (test: not a set piece, not graded)",
	printed[1])
T.ToggleTest()

-- WHAT: A graded set piece asks Records to work out realm records a few seconds later (#12); other items don't.
RunTimers()
local updates = 0
ns.Records = { Update = function() updates = updates + 1 end }
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(999, "Rag") .. ".")
RunTimers()
check("a non-set item doesn't update records", updates == 0)
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(101, "Boots") .. ".")
check("records wait for the timer", updates == 0)
RunTimers()
check("a graded set piece updates records", updates == 1)
ns.Records = { Update = function() error("boom") end }
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(101, "Boots") .. ".")
check("a records error prints a line instead of breaking", pcall(RunTimers) and printed[#printed]:find("records error", 1, true))
ns.Records = nil

-- WHAT: The Daily Commission's wiring (#13): a graded set piece tells the calendar the zone it was looted in, even
--       when grading waits for combat to end somewhere else; other items don't; a calendar error doesn't break grading.
local told = {}
ns.Calendar = { OnPiece = function(zone, src) told[#told + 1] = { zone = zone, src = src } end }
local where = "Duskwood"
function GetRealZoneText() return where end
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(999, "Rag") .. ".")
check("a non-set item isn't told to the calendar", #told == 0)
fire("CHAT_MSG_LOOT", "You create: " .. link(101, "Boots") .. ".")
check("a graded piece tells the calendar its zone and source", #told == 1 and told[1].zone == "Duskwood" and told[1].src == "craft")
combat = true
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(102, "Gloves") .. ".")
where = "Westfall"
combat = false
fire("PLAYER_REGEN_ENABLED")
check("a piece graded after combat counts where it was looted", #told == 2 and told[2].zone == "Duskwood", told[2] and told[2].zone)
ns.Calendar = { OnPiece = function() error("boom") end }
printed = {}
fire("CHAT_MSG_LOOT", "You create: " .. link(101, "Boots") .. ".")
check("a calendar error prints a line, the piece is still graded", printed[1]:find("Boots", 1, true) ~= nil
	and printed[2]:find("calendar error", 1, true) ~= nil, printed[2])
ns.Calendar, GetRealZoneText = nil, nil

-- WHAT: The season's wiring (#15): a graded set piece's roll, item and link go to the season; an error doesn't break
--       grading.
local rolls = {}
ns.Season = { OnRoll = function(roll, id, l) rolls[#rolls + 1] = { roll = roll, id = id, link = l } end }
fire("CHAT_MSG_LOOT", "You receive loot: " .. link(999, "Rag") .. ".")
check("a non-set item isn't told to the season", #rolls == 0)
fire("CHAT_MSG_LOOT", "You create: " .. link(101, "Boots") .. ".")
check("a graded piece tells the season its roll, item and link", #rolls == 1 and rolls[1].id == 101
	and rolls[1].link == link(101, "Boots") and type(rolls[1].roll.g) == "number" and rolls[1].roll.src == "craft")
ns.Season = { OnRoll = function() error("boom") end }
printed = {}
fire("CHAT_MSG_LOOT", "You create: " .. link(101, "Boots") .. ".")
check("a season error prints a line, the piece is still graded", printed[1]:find("Boots", 1, true) ~= nil
	and printed[2]:find("season error", 1, true) ~= nil, printed[2])
ns.Season = nil

-- WHAT: Loot during a set build (#45) is graded when the sets are ready, not lost.
-- WHAT: The Album while its sets are being built: no sets, and the waiting work kept as in the real one.
local waiting
local function Building(on)
	waiting = {}
	ns.Album.Data = function() if on then return nil, "Building sets" end return cat end
	ns.Album.WhenReady = function(_, fn) if on then waiting[#waiting + 1] = fn end return on end
end
Building(true)
printed = {}
fire("CHAT_MSG_LOOT", "You create: " .. link(101, "Boots") .. ".")
fire("CHAT_MSG_LOOT", "You create: " .. link(102, "Gloves") .. ".")
check("loot during a build waits", #printed == 0 and #waiting > 0)
local go = waiting[1]
Building(false)
go()
check("and is graded once the sets are ready", #printed == 2 and printed[1]:find("Boots", 1, true) ~= nil
	and printed[2]:find("Gloves", 1, true) ~= nil, #printed)

Test.Done()
