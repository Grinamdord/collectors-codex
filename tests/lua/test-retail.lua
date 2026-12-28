-- Tests for Retail release-1 solo mode (PRD-003 #40): on a Retail client the community files stay unloaded, the
-- community can't be turned on, its settings leave the Settings list, and the pages say "Not on Retail yet".
-- Usage: node tests/lua/run.js test-retail.lua addon/CollectorsCodex/Community.lua
-- WHAT: Loads the real Comms, CardView, Records, Calendar, Season, Community, Card and Here files into one namespace.
-- WHY:  The behaviour is the files together on a Retail client; each file's own tests run as Forever.
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: A Retail client: a 12.x version. WHY: ns.Game reads it each time it's asked.
function GetBuildInfo() return "12.0.7", "1", "Dec 1 2026", 120007 end
GetMaxLevelForPlayerExpansion = function() return 80 end

-- WHAT: Stand-ins for the game: frames that keep text, timers that never fire, chat calls that count joins.
function CreateFrame() return Test.Frame() end
C_Timer = { After = function() end, NewTicker = function() end }
function GetTime() return 0 end
function GetServerTime() return 1800000000 end
time = os.time
Test.StubChat("Me Myself")
local joins = 0
JoinTemporaryChannel = function() joins = joins + 1 end

-- WHAT: Saved data with the community left on, as a Forever player's would be. WHY: Retail must ignore it.
CollectorsCodexDB = { community = { on = true } }
local pages = {}
local ns = Test.Namespace {
	Print = function() end,
	RefreshOpenPage = function() end,
	RegisterPage = function(p) pages[p.id] = p end,
}
for _, f in ipairs({ "Comms.lua", "CardView.lua", "Records.lua", "Calendar.lua", "Community.lua", "Season.lua",
	"Card.lua", "Here.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end

check("the game is Retail with no community", ns.Game.IsRetail() and not ns.Game.Community())

-- WHAT: Records, the calendar, seasons and the noticeboard stop at load. WHY: Nothing is counted on Retail (#40).
check("records, calendar, seasons and the noticeboard don't load", ns.Records == nil and ns.Calendar == nil
	and ns.Season == nil and ns.Community == nil)

-- WHAT: The community is off whatever the saved choice says, and turning it on does nothing.
check("community is off on Retail despite the saved choice", ns.Comms.IsOn() == false)
ns.ChangeSetting("community.on", true)
ns.Comms.Start()
check("turning it on joins no channel", ns.Comms.IsOn() == false and joins == 0 and ns.Comms.channel == nil)
check("the saved choice is kept for later", CollectorsCodexDB.community.on == true)

-- WHAT: The Settings list has no community rows; the set size stays. WHY: They'd do nothing on Retail.
local keys = {}
for _, s in ipairs(ns.Settings()) do keys[s.key] = true end
check("community settings are left off the Settings list", not keys["community.on"] and not keys["card.hidden"]
	and keys["sets.minPieces"])

-- WHAT: The Community tab is still there, with one line saying it isn't on Retail yet.
local tab = pages.community
check("the Community tab is registered", tab and tab.title == "Community" and type(tab.Build) == "function")
local frame = Test.Frame()
tab.Build(frame)
tab.Refresh(frame)
check("the Community tab says it isn't on Retail yet", frame.notYet and frame.notYet.text
	and frame.notYet.text:find("isn't on Retail yet", 1, true), frame.notYet and frame.notYet.text)

-- WHAT: The Card's and Here's Commission line say "Not on Retail yet"; the Card's streak line is empty.
local card = { streak = Test.Frame(), today = Test.Frame() }
ns.Card.FillToday(card)
check("the Card's Commission line says Not on Retail yet", card.today.text == "Daily Commission: Not on Retail yet."
	and card.streak.text == "", card.today.text)
local here = { today = Test.Frame() }
ns.Here.FillToday(here)
check("Here's Commission line says Not on Retail yet", here.today.text == "Daily Commission: Not on Retail yet.",
	here.today.text)

-- WHAT: Back on Forever (no version), the same calls keep the old behaviour. WHY: A missing file stays silent there.
GetBuildInfo = nil
ns.Card.FillToday(card)
check("on Forever a missing calendar leaves the Card's line empty", card.today.text == "")
check("on Forever the community follows the saved choice again", ns.Comms.IsOn() == true)

Test.Done()
