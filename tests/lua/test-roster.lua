-- Tests for Roster.lua: the text of each row and the summary line.
-- Usage: node tests/lua/run.js test-roster.lua addon/CollectorsCodex/Roster.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Window.lua's page registration, recorded. WHY: Roster.lua registers itself when it loads.
local registered
local ns = Test.Namespace { RegisterPage = function(p) registered = p end }
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local R = ns.Roster

check("page registered", registered and registered.id == "roster" and registered.title == "Roster"
	and type(registered.Build) == "function" and type(registered.Refresh) == "function")

local c = R.Cells({ name = "Alpha", classColor = "3fc7eb", level = 60, class = "Mage", armor = "Cloth", realm = "Realm" })
check("name in class colour", c.name == "|cff3fc7ebAlpha|r", c.name)
check("level, class, armour", c.level == "60" and c.class == "Mage" and c.armor == "Cloth")
check("no realm column (blank on Forever)", c.realm == nil)
local d = R.Cells({ name = "Old", level = 0 })
check("missing values don't break a row", d.name == "Old" and d.level == "0" and d.class == "?" and d.armor == "?")

check("summary: GAH has nothing", R.Summary(0, false):find("Log out once", 1, true))
check("summary: all hidden", R.Summary(0, true):find("hidden", 1, true))
check("summary: one", R.Summary(1, true) == "1 alt")
check("summary: several", R.Summary(7, true) == "7 alts")

Test.Done()
