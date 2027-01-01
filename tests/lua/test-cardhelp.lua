-- Tests for CardHelp.lua (#58): every rule is on the page, the way back, and nothing on Retail.
-- Usage: node tests/lua/run.js test-cardhelp.lua addon/CollectorsCodex/CardHelp.lua
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check
function CreateFrame() return Test.Frame() end
local page, shown
local ns = Test.Namespace { RegisterPage = function(p) page = p end }
ns.ShowPage = function(id) shown = id end
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "CardRules.lua", "CardMatch.lua", "CardOpponent.lua" }) do assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns) end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
check("a page without a tab", page.id == "cardrules" and page.noTab)

local frame = Test.Frame()
page.Build(frame)
-- WHAT: Everything the page prints. WHY: The checks ask for the rules' own texts, so a new rule can't be left out.
local all = {}
for _, s in ipairs(frame.sections) do all[#all + 1] = s.title.text .. "\n" .. s.text.text end
all = table.concat(all, "\n")
local function Has(text) return all:find(text, 1, true) ~= nil end
local missing = {}
for i, t in ipairs(ns.CardRules.TRAITS) do if not (Has(ns.SetCatalogue.ARMOR[i] .. ", " .. t[1]) and Has(t[2])) then missing[#missing + 1] = t[1] end end
check("each armour type with its rule", #missing == 0, table.concat(missing, ", "))
for _, z in ipairs(ns.CardMatch.ZONES) do if not (Has(z.name) and Has(z.text)) then missing[#missing + 1] = z.name end end
check("zones with the same rule share a line", Has("The Barrens (Mail), Dun Morogh (Mail), Teldrassil (Leather): Corner tiles") and select(2, all:gsub("Corner tiles", "")) == 1)
check("each zone with its rule", #missing == 0, table.concat(missing, ", "))
check("hand, turn, end, sudden death and marked tiles", Has("15 points") and Has("touching numbers") and Has("left in hand") and Has("after 2 of these") and Has("Marked tiles"))
check("how character cards are won and what differs", Has("Character cards") and Has("Beat an opponent") and Has("room for one"))

ns.CardHelp.Open("match"); page.Refresh(frame)
check("opened from a match, Back leads there", shown == "cardrules" and frame.back.text == "Back to match")
frame.back.scripts.OnClick(frame.back)
check("and does", shown == "match")
ns.CardHelp.Open("cards"); page.Refresh(frame); frame.back.scripts.OnClick(frame.back)
check("opened from the Cards tab, Back leads there", shown == "cards" and frame.back.text == "Back to cards")

-- WHAT: On Retail the file adds nothing.
local other
local retail = Test.Namespace { RegisterPage = function(p) other = p end }
retail.Game.IsRetail = function() return true end
assert(loadfile(ADDON_FILE))("CollectorsCodex", retail)
check("Retail: no rules page", other == nil and retail.CardHelp == nil)
Test.Done()
