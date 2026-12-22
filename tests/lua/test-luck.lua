-- Tests for Luck.lua: which paths name a rare or boss, matching the looted mob, loot-list sizes, kills taken, the
-- verdict and wording, the saved record, the loot window (which mob an item came from) and the item-tooltip line.
-- Usage: node tests/lua/run.js test-luck.lua addon/CollectorsCodex/Luck.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: Stand-in game: frames that keep their scripts, a clock, the loot window, the target, the tooltip hook.
local frames = {}
function CreateFrame()
	local f = { scripts = {} }
	frames[#frames + 1] = f
	return setmetatable(f, { __index = function(_, k)
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		return function() end
	end })
end
local clock = 100
function GetTime() return clock end
function date(_, t) return t == 1796608304 and "2026-12-08" or "?" end
local loot = {} -- WHAT: { { link, guid1, n1, guid2, n2, ... } } per slot.
function GetNumLootItems() return #loot end
function GetLootSlotLink(slot) return loot[slot][1] end
-- WHAT: table.unpack, not unpack. WHY: The tests run in Fengari's Lua 5.3, which has no global unpack.
function GetLootSourceInfo(slot) return select(2, table.unpack(loot[slot])) end
local target = { guid = nil, name = nil }
function UnitGUID(u) return u == "target" and target.guid or nil end
function UnitName(u) return u == "target" and target.name or nil end
local hookFn
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) if kind == "item" then hookFn = fn end end }
Enum = { TooltipDataType = { Item = "item" } }

local db = { created = 1796608304 }
local gah = { kills = { npc = { [1119] = { n = "Hammerspine", k = 7 }, [1853] = { n = "Darkmaster Gandling", k = 30 } } } }
local ns = { InitDB = function() return db end }
-- WHAT: The real GAH reader over a stand-in saved table (read-only), and the real grade engine and set page line.
GlobalAltHelper = gah
for _, f in ipairs({ "GahBridge.lua", "SetCatalogue.lua", "Grades.lua" }) do assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns) end
-- WHAT: The set page builds the tooltip text. WHY: The tooltip line and the set page's line must read the same.
ns.RegisterPage = function() end
assert(loadfile(ADDON_DIR .. "SetPage.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local L = ns.Luck

-- WHAT: Which paths name a rare or boss.
check("a named rare", L.MobOf("Eastern Kingdoms > Dun Morogh > Rare > Hammerspine") == "Hammerspine")
check("a rare path without a name: none", L.MobOf("Eastern Kingdoms > Dun Morogh > Rare") == nil)
check("a dungeon boss", L.MobOf("Dungeons & Raids > Scholomance > Darkmaster Gandling") == "Darkmaster Gandling")
check("zone drops and common boss drops name no mob", L.MobOf("Dungeons & Raids > Uldaman > Zone Drop") == nil
	and L.MobOf("Dungeons & Raids > Scholomance > Common Boss Drop") == nil)
check("a whole dungeon or a world drop names no mob", L.MobOf("Dungeons & Raids > Scholomance") == nil
	and L.MobOf("World Drop > Cloth") == nil and L.MobOf(nil) == nil)

-- WHAT: Matching the looted mob: only a path naming that mob counts.
local piece = { from = { "World Drop > Leather", "Eastern Kingdoms > Dun Morogh > Rare > Hammerspine" } }
check("the path naming the looted mob", L.Path(piece, "hammerspine") == "Eastern Kingdoms > Dun Morogh > Rare > Hammerspine")
check("looted from another mob: no path", L.Path(piece, "Trogg") == nil and L.Path(piece, nil) == nil and L.Path({}, "Hammerspine") == nil)
check("a wing isn't a mob unless it was looted", L.Path({ from = { "Dungeons & Raids > Stratholme > Service Entrance" } }, "Baron Rivendare") == nil)

-- WHAT: Loot-list sizes and the expected kills.
local items = {
	[1] = { from = { "Eastern Kingdoms > Dun Morogh > Rare > Hammerspine" } },
	[2] = { from = { "Eastern Kingdoms > Dun Morogh > Rare > Hammerspine", "World Drop > Mail" } },
	[3] = { from = { "World Drop > Cloth" } },
	[4] = { from = { "Dungeons & Raids > Scholomance > Darkmaster Gandling" } },
	[5] = {},
}
local sizes = L.ListSizes(items)
check("loot-list size per mob path", sizes["Eastern Kingdoms > Dun Morogh > Rare > Hammerspine"] == 2
	and sizes["Dungeons & Raids > Scholomance > Darkmaster Gandling"] == 1 and sizes["World Drop > Cloth"] == nil)
check("expected kills = the list size, at least 1", L.Expected("Eastern Kingdoms > Dun Morogh > Rare > Hammerspine", sizes) == 2
	and L.Expected("unknown", sizes) == 1 and L.Expected("x", nil) == 1)

-- WHAT: Kills taken.
check("first drop: every counted kill", L.KillsTaken(7, nil, 1119) == 7)
check("a later drop: kills since the last one", L.KillsTaken(12, { npc = 1119, k = 7 }, 1119) == 5)
check("a drop from another mob counts from its own total", L.KillsTaken(4, { npc = 99, k = 7 }, 1119) == 4)
check("no counted kills, or a count that hasn't moved: unknown", L.KillsTaken(0, nil, 1) == nil and L.KillsTaken(nil, nil, 1) == nil
	and L.KillsTaken(7, { npc = 1119, k = 7 }, 1119) == nil)

-- WHAT: Verdicts and wording (owner, 2026-12-21).
check("one kill is the first kill", L.Verdict(1, 20) == "first kill!" and L.Verdict(1, 1) == "first kill!")
check("half the expected or fewer is lucky", L.Verdict(3, 20) == "lucky" and L.Verdict(10, 20) == "lucky")
check("double or more is unlucky", L.Verdict(40, 20) == "unlucky" and L.Verdict(2, 1) == "unlucky")
check("in between is about as expected", L.Verdict(11, 20) == "about as expected" and L.Verdict(39, 20) == "about as expected")
check("the sentence", L.Text({ n = 3, e = 20, v = "lucky" }) == "dropped in 3 kills, expected 20: lucky")
check("one kill reads singular", L.Text({ n = 1, e = 2, v = "first kill!" }) == "dropped in 1 kill, expected 2: first kill!")
check("short word", L.Word({ v = "about as expected" }) == "as expected" and L.Word({ v = "lucky" }) == "lucky")
check("NPC number from a creature GUID", L.NpcOf("Creature-0-1-2-3-1119-0000ABCD") == 1119
	and L.NpcOf("Player-1-0ABC") == nil and L.NpcOf("GameObject-0-1-2-3-55-0") == nil and L.NpcOf(nil) == nil)

-- WHAT: The record at a drop: saved, with the next drop counted from it; nothing for other mobs.
local r = L.Record(201, piece, { npc = 1119, name = "Hammerspine", kills = 7 }, 1796608304, sizes)
check("a rare drop is recorded", r and r.n == 7 and r.e == 2 and r.v == "unlucky" and db.luck[201] == r and L.Of(201) == r)
r = L.Record(201, piece, { npc = 1119, name = "Hammerspine", kills = 8 }, 1796608305, sizes)
check("the next drop counts kills since the last", r and r.n == 1 and r.v == "first kill!" and L.Of(201).k == 8)
check("a drop from a mob the piece isn't listed under: no luck", L.Record(202, piece, { npc = 5, name = "Trogg", kills = 3 }, 1, sizes) == nil
	and L.Of(202) == nil)
check("no source: no luck", L.Record(202, piece, nil, 1, sizes) == nil)

-- WHAT: Loot-list sizes from GAH's own scan, cached by its scan time.
gah.itemDB = { scannedAt = 5, items = { [1] = { n = "A", from = { "Dungeons & Raids > Scholomance > Darkmaster Gandling" } },
	[2] = { n = "B", from = { "Dungeons & Raids > Scholomance > Darkmaster Gandling" } } } }
check("sizes from GAH's item scan", L.Sizes()["Dungeons & Raids > Scholomance > Darkmaster Gandling"] == 2)
gah.itemDB.items[3] = { n = "C", from = { "Dungeons & Raids > Scholomance > Darkmaster Gandling" } }
check("cached until GAH rescans", L.Sizes()["Dungeons & Raids > Scholomance > Darkmaster Gandling"] == 2)
gah.itemDB.scannedAt = 6
check("recounted after a rescan", L.Sizes()["Dungeons & Raids > Scholomance > Darkmaster Gandling"] == 3)

-- WHAT: The loot window: the item's mob, its name from the target, GAH's kills; forgotten after a minute.
local events = frames[#frames]
local link = "|cff1eff00|Hitem:301::::::::14:::::|h[Gandling's Cowl]|h|r"
loot = { { link, "Creature-0-1-2-3-1853-0000AAAA", 1 }, { nil, "Creature-0-1-2-3-1853-0000AAAA", 1 } }
target.guid, target.name = "Creature-0-1-2-3-1853-0000AAAA", "Darkmaster Gandling"
events.scripts.OnEvent(events, "LOOT_READY")
local c = L.Capture(301)
check("capture: mob, target's name, GAH's kills", c and c.npc == 1853 and c.name == "Darkmaster Gandling" and c.kills == 30)
target.guid = nil
loot = { { "|Hitem:302|h", "Player-1-0ABC", 1, "Creature-0-1-2-3-1119-0000BBBB", 1 } }
events.scripts.OnEvent(events, "LOOT_READY")
c = L.Capture(302)
check("capture: the first creature among the sources, GAH's name when not targeted", c and c.npc == 1119 and c.name == "Hammerspine")
check("an item not seen in a loot window: nothing", L.Capture(999) == nil)
clock = clock + 61
check("forgotten after a minute", L.Capture(301) == nil)
GetLootSourceInfo = function() error("boom") end
local ok = pcall(events.scripts.OnEvent, events, "LOOT_READY")
check("a loot-window error never escapes", ok)

-- WHAT: The item-tooltip line: grade, how obtained, date, then luck; nothing for ungraded items.
check("the tooltip hook is installed", hookFn ~= nil and L.hooked == true)
ns.Grades.DB().pieces[201] = { g = 82, mw = false, src = "drop", first = 1796608304, best = 1796608304 }
check("tooltip line with luck", L.TooltipLine(201) == "Collector's Codex: 82 Superb, drop, 2026-12-08 \194\183 dropped in 1 kill, expected 2: first kill!",
	L.TooltipLine(201))
ns.Grades.DB().pieces[203] = { g = 40, mw = true, src = "free", first = 1796608304, best = 1796608304 }
check("tooltip line without luck", L.TooltipLine(203) == "Collector's Codex: 40 Sturdy, Masterwork, free roll, 2026-12-08")
check("no line for an ungraded item", L.TooltipLine(999) == nil)
local lines = {}
local tip = { AddLine = function(_, text) lines[#lines + 1] = text end }
hookFn(tip, { id = 201 })
hookFn(tip, { id = 999 })
hookFn(tip, nil)
check("the hook adds one line for a graded item, none otherwise", #lines == 1 and lines[1]:find("first kill!", 1, true) ~= nil)
function issecretvalue() return true end
hookFn(tip, { id = 201 })
check("a secret item number is ignored", #lines == 1)
issecretvalue = nil

print(passes .. " passed, " .. fails .. " failed")
