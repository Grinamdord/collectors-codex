-- Tests for CardDrop.lua (#64): which defeats give a card, by the kill message and by looting; its window, in and out of a
-- fight; the card messages setting; the card in saved hands and matches; and nothing on Retail.
-- Usage: node tests/lua/run.js test-carddrop.lua addon/CollectorsCodex/CardDrop.lua
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Frames that remember their events; `missing` is a message this game doesn't have, which is an error to register.
local listening, built, missing = {}, {}, nil
local function Frame()
	local f = Test.Frame()
	built[#built + 1] = f
	rawset(f, "RegisterEvent", function(self, e) if e == missing then error("unknown event " .. e) end; listening[e] = self end)
	return f
end
CreateFrame, UIParent, C_Timer = Frame, Test.Frame(), { After = function() end }

-- WHAT: The game's side: the fight, the target, the loot window. HIDDEN is a value 12.x hides: any use of it but the
--       game's own check is an error. WHY: A hidden value may not be compared or read.
local combat, target, dead, loot = false, nil, true, {}
local HIDDEN = setmetatable({}, { __eq = function() error("compared a hidden value") end, __index = function() error("read a hidden value") end,
	__concat = function() error("joined a hidden value") end, __tostring = function() error("printed a hidden value") end })
function issecretvalue(v) return rawequal(v, HIDDEN) end
function InCombatLockdown() return combat end
function UnitGUID() return target end
function UnitIsDead() return dead end
function GetNumLootItems() return #loot end
function GetLootSourceInfo(slot) return (unpack or table.unpack)(loot[slot]) end
local function Id(npc, n) return "Creature-0-1-0-1-" .. npc .. "-" .. (n or "00001") end
local HOGGER = Id(448)

local db, printed, drawn, page = {}, {}, 0, "album"
local ns
-- WHAT: Loads the card files anew, as after /reload; the saved data stays.
local function Load()
	ns = Test.Namespace { InitDB = function() return db end, RegisterPage = function() end, Print = function(t) printed[#printed + 1] = t end,
		CurrentPage = function() return page end, RefreshOpenPage = function() drawn = drawn + 1 end }
	for _, f in ipairs({ "SetCatalogue", "Grades", "Zones", "Album", "People", "CardRules", "CardMatch", "CardOpponent", "CardNpcs", "Cards" }) do
		assert(loadfile(ADDON_DIR .. f .. ".lua"))("CollectorsCodex", ns)
	end
	built = {}
	assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
	-- WHAT: Luck.lua after it, as in the .toc.
	assert(loadfile(ADDON_DIR .. "Luck.lua"))("CollectorsCodex", ns)
end
Load()
-- WHAT: The drop file's own frame: the first one it makes. WHY: Luck.lua listens to looting as well.
local function Fire(event, ...) local events = built[1]; events.scripts.OnEvent(events, event, ...) end
local function Kill(guid) Fire("PARTY_KILL", "Player-1-00000001", guid) end
local function Loot(...) loot = { ... }; Fire("LOOT_READY") end
-- WHAT: The window: the frame with an X. It's made when the first card is shown, so nil before that.
local function Window() for _, f in ipairs(built) do if rawget(f, "close") then return f end end end
local function Shown() local w = Window(); return w ~= nil and w.shown end
local function Close() local c = Window().close; c.scripts.OnClick(c) end
local function Won() local n = 0; for _ in pairs(db.setCards and db.setCards.won or {}) do n = n + 1 end return n end
-- WHAT: Starts again with nothing won and no window. WHY: Each check below stands alone.
local function Fresh() db, printed, loot, combat, target, dead, page, drawn = {}, {}, {}, false, nil, true, "album", 0; Load() end

-- WHAT: Enemies that give nothing.
Kill(Id(1689)); Loot({ Id(1689), 1 })
check("an enemy that isn't in the list does nothing", Won() == 0 and not Shown() and #printed == 0)
Kill(Id(253)); Loot({ Id(253), 1 })
check("killing someone who plays cards gives nothing", Won() == 0 and not Shown())
Kill("Player-1-00000002"); Kill("Pet-0-1-0-1-448-00001"); Kill(nil); Kill("nonsense"); Loot({ "GameObject-0-1-0-1-448-00001", 1 }); Loot({})
check("players, pets, chests, nothing and nonsense do nothing", Won() == 0 and not Shown() and #printed == 0, printed[1])
Kill(HIDDEN); Loot({ HIDDEN, 1 })
check("a hidden creature is left alone, without an error", Won() == 0 and not Shown() and #printed == 0, printed[1])

-- WHAT: The kill message.
page = "cards"
Kill(HOGGER)
local w = Window()
check("the first defeat gives the card and shows it", Won() == 1 and db.setCards.won.hogger == true and Shown() and w.title.text == "You defeated Hogger!" and w.text.text:match("^You won this card"), w and w.title.text)
check("the window holds the whole card", w.card.title.text == "Hogger" and w.card.rule.text == "Rampage" and w.card.line.text:match("flip EVERYTHING") and w.card.painting.shown)
check("an open Cards tab is drawn again", drawn == 1)
Close()
check("X closes it", not Shown())
Kill(HOGGER); Loot({ HOGGER, 1 }); Kill(Id(448, "00002"))
check("later defeats give nothing", Won() == 1 and not Shown() and #printed == 0)
Load(); Kill(HOGGER)
check("also after a reload", Won() == 1 and not Shown())

-- WHAT: Looting, as when somebody outside the group struck last or the kill message is missing.
Fresh(); Loot({ Id(1689), 2 }, { Id(1689), 1, HOGGER, 1 })
check("looting the body gives it too, also among other bodies", Won() == 1 and Shown())
Fresh(); Loot({ HIDDEN, 1, HOGGER, 1 })
check("a hidden body beside it does no harm", Won() == 1 and #printed == 0, printed[1])
Fresh(); target, dead = HOGGER, false; Loot({ HOGGER, 1 })
check("picking a living enemy's pocket is no defeat", Won() == 0 and not Shown())
dead = true; Loot({ HOGGER, 1 })
check("the dead one is", Won() == 1)
Fresh(); target = HIDDEN; Loot({ HOGGER, 1 })
check("a hidden target doesn't get in the way", Won() == 1 and #printed == 0, printed[1])
Fresh(); target, dead = HOGGER, HIDDEN; Loot({ HOGGER, 1 })
check("nor a hidden state of the target", Won() == 1 and #printed == 0, printed[1])
missing = "PARTY_KILL"; Fresh(); Loot({ HOGGER, 1 })
check("a game without the kill message: looting still works", Won() == 1 and Shown())
missing = nil

-- WHAT: In a fight.
Fresh(); page, combat = "cards", true; Kill(HOGGER)
check("in a fight the card is saved, but nothing is shown or drawn", Won() == 1 and not Shown() and drawn == 0)
Loot({ HOGGER, 1 })
combat = false; Fire("PLAYER_REGEN_ENABLED")
check("the window comes after the fight, once", Shown() and drawn == 1)
Close(); Fire("PLAYER_REGEN_ENABLED")
check("and doesn't come back", not Shown())

-- WHAT: Two enemies with a card. The second is made up, so the check doesn't depend on the list.
Fresh()
local first = ns.CardOpponent.Find("pestle")
local defeat = ns.CardNpcs.Defeat
ns.CardNpcs.Defeat = function(npc) if npc == 999999 then return ns.CardOpponent.Own(first) end return defeat(npc) end
Kill(HOGGER); Kill(Id(999999))
check("a second card waits for the first to be closed", Window().title.text == "You defeated Hogger!")
Close()
check("then it is shown", Shown() and Window().title.text == "You defeated William Pestle!")
Close()
check("then none is left", not Shown())

-- WHAT: The card messages setting.
Fresh()
local setting
for _, s in ipairs(ns.Settings()) do if s.key == "cards.messages" then setting = s end end
check("card messages are a setting, on by default", setting and setting.group == "Cards" and setting.get() == true)
ns.ChangeSetting("cards.messages", false)
Load()
check("off is remembered", ns.Cards.MessagesOn() == false)
page = "cards"; Kill(HOGGER)
check("off: the card is won without a window", Won() == 1 and not Shown() and drawn == 1)
ns.ChangeSetting("cards.messages", true)
Fire("PLAYER_REGEN_ENABLED")
check("turned on again, the old one doesn't pop up", ns.Cards.MessagesOn() and not Shown())

-- WHAT: The sample.
Fresh(); ns.CardDrop.Preview()
check("the sample shows a card, says so and saves nothing", Shown() and Window().card.title.text == "Hogger" and Window().text.text:match("sample") and Won() == 0)

-- WHAT: The card of a finished set (#74). Toast.lua decides which sets; a stand-in for it has only the popup's frame.
Fresh()
local popup
ns.Toast = { Shown = function() return popup end }
-- WHAT: A set of five pieces, `have` of them owned. WHY: Enough for a card.
local function Set(key, name, have)
	local s = { key = key, name = name, armor = 2, collected = have, total = 5, pieces = {} }
	for i = 1, 5 do s.pieces[i] = { id = i, slot = i, level = 20 } end
	return s
end
ns.Album.GradeOf = function(_, mode) return mode == "looks" and { edition = "Gold", grade = 80 } or nil end
-- WHAT: Where the window was put last: its point, and what it hangs on.
local spot
local function Watch() rawset(Window(), "SetPoint", function(_, point, to) spot = { point, to } end) end
local leather, cloth = Set("x1", "Dirty Leather", 5), Set("x2", "Old Cloth", 5)
ns.CardDrop.FromSet(leather, "looks")
check("a finished set's card is shown, naming the set and the tab", Shown() and Window().title.text == "You finished Dirty Leather!" and Window().text.text:match("Cards tab"), Window() and Window().title.text)
check("it is that set's card", Window().card.title.text == ns.Cards.Title(ns.Cards.Of(leather)), Window().card.title.text)
check("nothing about it is saved", Won() == 0)
Watch()
Kill(HOGGER); ns.CardDrop.FromSet(cloth, "looks")
check("other cards wait, an enemy's too", Window().title.text == "You finished Dirty Leather!")
Close()
check("the enemy's came first", Shown() and Window().title.text == "You defeated Hogger!")
check("without the popup it opens in the middle", spot[1] == "CENTER" and spot[2] == UIParent)
popup = Test.Frame(); Close()
check("then the next set's, left of the popup", Shown() and Window().title.text == "You finished Old Cloth!" and spot[1] == "TOPRIGHT" and spot[2] == popup, spot[1])
popup = nil; ns.CardDrop.Place(); popup = Test.Frame(); ns.CardDrop.Place()
check("a popup that opens later moves it aside", spot[2] == popup)
Close()
check("then none is left here either", not Shown())
combat = true; ns.CardDrop.FromSet(leather, "looks")
check("in a fight a set's card waits", not Shown())
combat = false; Fire("PLAYER_REGEN_ENABLED")
check("and is shown after it", Shown() and Window().title.text == "You finished Dirty Leather!")
-- WHAT: The card's edition is the one the Cards tab shows.
local filled
local fill = ns.Cards.Fill
ns.Cards.Fill = function(f, card) filled = card; return fill(f, card) end
Close(); ns.CardDrop.FromSet(leather, "looks")
check("the card has the set's edition and grade", filled.edition == "Gold" and filled.grade == 80 and filled.key == "x1")

-- WHAT: The sample of a set's card.
Fresh()
local sets, why = { Set("x1", "Dirty Leather", 2), Set("x2", "Old Cloth", 4), Set("x3", "Done", 5) }, nil
ns.Album.GradeOf = function() end
ns.Album.Data = function() if why then return nil, why end return { sets = sets, mode = "looks" } end
ns.CardDrop.PreviewSet()
check("the set sample: the closest unfinished set, says so, saves nothing", Shown() and Window().title.text == "You finished Old Cloth!" and Window().text.text:match("sample") and Won() == 0 and #printed == 0, Window() and Window().title.text)
Fresh(); sets = { sets[3] }
ns.Album.Data = function() if why then return nil, why end return { sets = sets, mode = "looks" } end
ns.CardDrop.PreviewSet()
check("no unfinished set: a line in the chat", not Shown() and #printed == 1 and printed[1]:match("no unfinished set"))
why = "not ready"; ns.CardDrop.PreviewSet()
check("sets not ready: says why", not Shown() and printed[2] == "not ready")

-- WHAT: An error in the card game while looting.
Fresh(); ns.CardNpcs.Defeat = function() error("boom") end; Loot({ HOGGER, 1 })
check("an error is one line in the chat", #printed == 1 and printed[1]:match("^card drop error"), printed[1])

-- WHAT: On Retail the file adds nothing.
local retail = Test.Namespace {}
retail.Game.IsRetail = function() return true end
built = {}
assert(loadfile(ADDON_FILE))("CollectorsCodex", retail)
check("Retail: no card drops", retail.CardDrop == nil and #built == 0)
Test.Done()
