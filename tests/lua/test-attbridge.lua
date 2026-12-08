-- Tests for AttBridge.lua: ATT's counting mode and the collected check (game answer, ATT's source numbers).
-- Usage: node tests/lua/run.js test-attbridge.lua addon/CollectorsCodex/AttBridge.lua
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

local ns = {}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local Att = ns.AttBridge

-- WHAT: Mode without ATT: GAH's saved mode, else looks.
check("no ATT, nothing saved: looks", Att.Mode(nil) == "looks")
check("no ATT: GAH's saved Completionist = items", Att.Mode(true) == "items" and Att.Mode(false) == "looks")
-- WHAT: Mode asked live from ATT's settings, which win over the saved one.
local completionist = true
AllTheThings = { Settings = { Get = function(_, k) if k == "Completionist" then return completionist end end } }
check("live ATT Completionist = items", Att.Mode(false) == "items")
completionist = false
check("live ATT Unique = looks", Att.Mode(true) == "looks")
AllTheThings.Settings.Get = function() error("ATT changed") end
check("an ATT error falls back to the saved mode", Att.Mode(true) == "items")

-- WHAT: The collected check. Item 10: game says its source 510 is collected. Item 20: game says no, but ATT lists it
--       with Forever source 9020, in ATT's saved account collection. Item 30: ATT source 9030 stored as 0 (not collected).
--       Item 40: ATT source 9040 the game says is collected. Item 50: nothing.
local gameHas = { [510] = true, [9040] = true }
C_TransmogCollection = {
	GetItemInfo = function(id) return id + 1000, id + 500 end,
	PlayerHasTransmogItemModifiedAppearance = function(sid) return gameHas[sid] == true end,
}
ATTAccountWideData = { Sources = { [9020] = 1, [9030] = 0 } }
local lookups = 0
AllTheThings = { SearchForFieldContainer = function(field)
	lookups = lookups + 1
	if field ~= "itemID" then return nil end
	return { [20] = { { sourceID = 9020 } }, [30] = { { sourceID = 9030 } }, [40] = { { sourceID = 9040 } },
		[60] = { setmetatable({}, { __index = function() error("lazy field failed") end }) } }
end }
local owned = Att.Checker()
check("game's own answer", owned(10) == true)
check("ATT's Forever source in its saved collection", owned(20) == true)
check("a stored 0 is not collected", owned(30) == false)
check("ATT's source the game says is collected", owned(40) == true)
check("nothing says collected", owned(50) == false)
check("an ATT group that errors is skipped", owned(60) == false)
check("ATT's item list fetched once per checker", lookups == 1)

-- WHAT: No ATT and no transmog API at all: never collected, never an error.
AllTheThings, ATTAccountWideData, C_TransmogCollection = nil, nil, nil
local bare = Att.Checker()
check("no ATT, no game API: not collected", bare(10) == false)

print(passes .. " passed, " .. fails .. " failed")
