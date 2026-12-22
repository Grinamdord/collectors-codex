-- Tests for GahBridge.lua: reading Global Alt Helper's saved characters.
-- Usage: node tests/lua/run.js test-gahbridge.lua addon/CollectorsCodex/GahBridge.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: Writes any value as text with sorted keys. WHY: Compares GAH's data before and after reading it.
local function dump(v)
	if type(v) ~= "table" then return tostring(v) end
	local keys = {}
	for k in pairs(v) do keys[#keys + 1] = tostring(k) end
	table.sort(keys)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. dump(v[k] ~= nil and v[k] or v[tonumber(k)]) end
	return "{" .. table.concat(out, ",") .. "}"
end

local ns = {}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local B = ns.GahBridge

-- WHAT: A made-up GAH saved table: four characters, one hidden, one very old entry with no name.
local gah = {
	characters = {
		["Alpha-Realm"] = { name = "Alpha", realm = "Realm", class = "Mage", classFile = "MAGE", classColor = "3fc7eb",
			level = 60, faction = "Alliance", lastUpdated = 100, zones = { [1] = { 1, 2 } } },
		["Bravo-Realm"] = { name = "Bravo", realm = "Realm", class = "Paladin", classFile = "PALADIN", level = 25 },
		["Charlie-Realm"] = { name = "Charlie", realm = "Realm", class = "Hunter", classFile = "HUNTER", level = 60 },
		["Delta-Realm"] = { name = "Delta", class = "Rogue", classFile = "ROGUE", level = 10 },
		["Old-Realm"] = { classFile = "WARRIOR" },
		["Broken-Realm"] = "not a table",
	},
	ignored = { ["Delta-Realm"] = "Delta" },
}
local before = dump(gah)

local alts, found = B.Alts(gah)
check("GAH data found", found == true)
check("hidden and broken entries left out", #alts == 4, #alts)
local names = {}
for i, a in ipairs(alts) do names[i] = a.name end
check("sorted by level, then name", table.concat(names, ",") == "Alpha,Charlie,Bravo,Old", table.concat(names, ","))
check("no hidden alt", not table.concat(names, ","):find("Delta"))
check("armour: cloth", alts[1].armor == "Cloth")
check("armour: mail (no level rule)", alts[2].armor == "Mail")
check("armour: plate at level 25", alts[3].armor == "Plate")
check("fields copied", alts[1].realm == "Realm" and alts[1].class == "Mage" and alts[1].classColor == "3fc7eb"
	and alts[1].faction == "Alliance" and alts[1].level == 60 and alts[1].lastUpdated == 100 and alts[1].key == "Alpha-Realm")
check("old entry: name from the key, level 0", alts[4].name == "Old" and alts[4].level == 0)
check("only plain values handed out", alts[1].zones == nil)

-- WHAT: Changing what the Codex got must not change GAH's data.
alts[1].name = "Changed"; alts[1].level = 1
check("GAH's data unchanged after reading", dump(gah) == before)

-- WHAT: Missing or empty GAH data.
local none, f2 = B.Alts({})
check("no characters table: empty, not found", #none == 0 and f2 == false)
local empty, f3 = B.Alts({ characters = {} })
check("empty characters: found", #empty == 0 and f3 == true)
check("every class has an armour type", B.ARMOR.DEATHKNIGHT == "Plate" and B.ARMOR.DEMONHUNTER == "Leather"
	and B.ARMOR.EVOKER == "Mail" and B.ARMOR.MONK == "Leather" and B.ARMOR.SHAMAN == "Mail" and B.ARMOR.PRIEST == "Cloth")

-- WHAT: In game the bridge reads the GlobalAltHelper global.
GlobalAltHelper = gah
local g = B.Alts()
check("reads GAH's global when no data is passed", #g == 4)
GlobalAltHelper = nil
local _, f4 = B.Alts()
check("no GAH global: not found", f4 == false)

-- WHAT: GAH's item database (from /gah scanitems): copies of the set fields only, and the scan's info.
local withItems = { itemDB = { scannedAt = 500, attCompletionist = true, items = {
	[101] = { n = "Disciple's Gloves", q = 2, e = "HAND", c = 4, sc = 1, il = 10, rl = 10, ap = 11, k = 2,
		from = { "World Drop > Cloth" }, hunt = { { m = 1 } }, ic = 12345 },
	[102] = { q = 1 },          -- no name: left out
	[103] = "not a table",
} } }
local beforeItems = dump(withItems)
local items, info = B.Items(withItems)
check("items copied with their set fields", items and items[101] and items[101].n == "Disciple's Gloves"
	and items[101].k == 2 and items[101].ap == 11 and items[101].sc == 1 and items[101].e == "HAND")
check("big and unused fields left out", items[101].hunt == nil and items[101].ic == nil)
-- WHAT: Source paths are copied as a new list of strings (the set page shows them).
check("source paths copied as a new list", items[101].from and items[101].from[1] == "World Drop > Cloth"
	and items[101].from ~= withItems.itemDB.items[101].from)
check("unnamed and broken records left out", items[102] == nil and items[103] == nil)
check("scan info: ATT mode and scan time", info.attCompletionist == true and info.scannedAt == 500)
items[101].k = 0
check("GAH's items unchanged after reading", dump(withItems) == beforeItems)
check("scan time read cheaply", B.ItemsScannedAt(withItems) == 500)
local noItems, noInfo = B.Items({ characters = {} })
check("no item scan: nil", noItems == nil and type(noInfo) == "table" and B.ItemsScannedAt({}) == nil)
check("item scan with no named items: nil", B.Items({ itemDB = { items = { [1] = { q = 1 } } } }) == nil)

-- WHAT: One mob's looted kills and name from GAH's kill counts (issue #9's luck score), read-only.
local withKills = { kills = { since = 1, npc = { [1119] = { n = "Hammerspine", k = 7, d = { [101] = 1 } }, [5] = { k = "x" } } } }
local beforeKills = dump(withKills)
local k, n = B.MobKills(1119, withKills)
check("mob kills and name", k == 7 and n == "Hammerspine")
check("a mob GAH hasn't counted: 0 kills, no name", B.MobKills(42, withKills) == 0 and select(2, B.MobKills(42, withKills)) == nil)
check("a broken count reads as 0", B.MobKills(5, withKills) == 0)
check("no kill data or no mob: 0", B.MobKills(1119, { characters = {} }) == 0 and B.MobKills(nil, withKills) == 0)
check("GAH's kill counts unchanged after reading", dump(withKills) == beforeKills)

print(passes .. " passed, " .. fails .. " failed")
