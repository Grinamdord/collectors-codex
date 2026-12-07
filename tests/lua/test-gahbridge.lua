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

print(passes .. " passed, " .. fails .. " failed")
