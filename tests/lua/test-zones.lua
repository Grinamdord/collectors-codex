-- Tests for Zones.lua: the level ranges and the zones suggested for each.
-- Usage: node tests/lua/run.js test-zones.lua addon/CollectorsCodex/Zones.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

local ns = Test.Namespace {}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local Z = ns.Zones
local function has(list, name) for _, n in ipairs(list) do if n == name then return true end end return false end

local R = Z.Ranges()
check("Forever: six ranges of ten levels, 1 to 60", #R == 6 and R[1][1] == 1 and R[1][2] == 10 and R[6][1] == 51
	and R[6][2] == 60)
local low = Z.ForRange(1, 10)
check("1-10: the starting zones", #low == 6 and has(low, "Elwynn Forest") and has(low, "Durotar"))
check("1-10: a zone only touching the edge is left out", not has(low, "Loch Modan"))
local mid = Z.ForRange(21, 30)
check("21-30: zones in range", has(mid, "Duskwood") and has(mid, "Ashenvale") and has(mid, "Wetlands"))
check("21-30: lowest zones first", mid[1] == "The Barrens" or mid[1] == "Stonetalon Mountains", mid[1])
local top = Z.ForRange(51, 60)
check("51-60: endgame zones", has(top, "Eastern Plaguelands") and has(top, "Silithus") and not has(top, "Tanaris"))
for i, r in ipairs(R) do check("every range suggests a zone (" .. i .. ")", #Z.ForRange(r[1], r[2]) > 0) end

-- WHAT: Retail's ranges follow its max level (PRD-003 #41). WHY: 90 today, and an expansion can raise it to a number
--       that isn't a multiple of ten.
function GetBuildInfo() return "12.1.7" end
function GetMaxLevelForPlayerExpansion() return 90 end
R = Z.Ranges()
check("Retail at 90: nine ranges, the last 81-90", #R == 9 and R[7][1] == 61 and R[7][2] == 70 and R[9][1] == 81
	and R[9][2] == 90)
function GetMaxLevelForPlayerExpansion() return 85 end
R = Z.Ranges()
check("a max level of 85 ends on a short range, 81-85", #R == 9 and R[9][1] == 81 and R[9][2] == 85)
GetBuildInfo, GetMaxLevelForPlayerExpansion = nil, nil

-- WHAT: A zone's range by name (issue #7's Here page).
local lo, hi = Z.Range("Westfall")
check("range by name", lo == 10 and hi == 20)
lo, hi = Z.Range("eastern plaguelands")
check("range ignores capitals", lo == 53 and hi == 60)
check("a city, dungeon or unknown zone has no range", Z.Range("Stormwind City") == nil and Z.Range("Scholomance") == nil
	and Z.Range("") == nil and Z.Range(nil) == nil)

Test.Done()
