-- Tests for Zones.lua: the level ranges and the zones suggested for each.
-- Usage: node tests/lua/run.js test-zones.lua addon/CollectorsCodex/Zones.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

local ns = {}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local Z = ns.Zones
local function has(list, name) for _, n in ipairs(list) do if n == name then return true end end return false end

check("six ranges of ten levels, 1 to 60", #Z.RANGES == 6 and Z.RANGES[1][1] == 1 and Z.RANGES[6][2] == 60)
local low = Z.ForRange(1, 10)
check("1-10: the starting zones", #low == 6 and has(low, "Elwynn Forest") and has(low, "Durotar"))
check("1-10: a zone only touching the edge is left out", not has(low, "Loch Modan"))
local mid = Z.ForRange(21, 30)
check("21-30: zones in range", has(mid, "Duskwood") and has(mid, "Ashenvale") and has(mid, "Wetlands"))
check("21-30: lowest zones first", mid[1] == "The Barrens" or mid[1] == "Stonetalon Mountains", mid[1])
local top = Z.ForRange(51, 60)
check("51-60: endgame zones", has(top, "Eastern Plaguelands") and has(top, "Silithus") and not has(top, "Tanaris"))
for i, r in ipairs(Z.RANGES) do check("every range suggests a zone (" .. i .. ")", #Z.ForRange(r[1], r[2]) > 0) end

-- WHAT: A zone's range by name (issue #7's Here page).
local lo, hi = Z.Range("Westfall")
check("range by name", lo == 10 and hi == 20)
lo, hi = Z.Range("eastern plaguelands")
check("range ignores capitals", lo == 53 and hi == 60)
check("a city, dungeon or unknown zone has no range", Z.Range("Stormwind City") == nil and Z.Range("Scholomance") == nil
	and Z.Range("") == nil and Z.Range(nil) == nil)

print(passes .. " passed, " .. fails .. " failed")
