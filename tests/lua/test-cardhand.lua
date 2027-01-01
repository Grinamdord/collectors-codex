-- Tests for CardHand.lua (#60): what may join a hand, the last hand and lost cards, the zone shown before choosing, the
-- suggested hand, and starting a match only with a legal hand.
-- Usage: node tests/lua/run.js test-cardhand.lua addon/CollectorsCodex/CardHand.lua
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-in frames that keep pictures, colours and how pale they are. WHY: The page shows by those what can be chosen.
local function Frame()
	local f = Test.Frame()
	rawset(f, "SetTexture", function(self, t) self.texture = t end)
	rawset(f, "SetColorTexture", function(self, r, g, b) self.colour = r .. "," .. g .. "," .. b end)
	rawset(f, "SetAlpha", function(self, a) self.alpha = a end)
	rawset(f, "CreateTexture", function() return Frame() end)
	rawset(f, "CreateFontString", function() return Frame() end)
	return f
end
function CreateFrame() return Frame() end
C_Timer = { After = function() end }

local function Set(name, armor, level, have)
	local s = { key = "stem:" .. name .. ":" .. armor .. ":" .. level, name = name, total = 5, collected = have, armor = armor, minLevel = level, maxLevel = level, pieces = {} }
	for i = 1, 5 do s.pieces[i] = { id = level * 100 + i, e = "CHEST", ap = i, rl = level, c = 4, sc = armor } end
	return s
end
-- WHAT: Thirteen finished sets: eight that cost 1, two of 3, one of 4, 5 and 6 each; and six cloth sets for William Pestle.
local sets, cat = {}, nil
for i = 1, 8 do sets[i] = Set("Low" .. i, 2, 5, 5) end
for _, x in ipairs({ { "Mid1", 25 }, { "Mid2", 26 }, { "Four", 35 }, { "Five", 45 }, { "Six", 55 } }) do sets[#sets + 1] = Set(x[1], 4, x[2], 5) end
for _, k in ipairs({ { "Flax", 5 }, { "Frayed", 2 }, { "Knitted", 10 }, { "Tattered Cloth", 5 }, { "Thin Cloth", 5 }, { "Patchwork", 7 } }) do sets[#sets + 1] = Set(k[1], 1, k[2], 0) end
cat = { sets = sets, mode = "looks" }

local db, pages, frames, shown = {}, {}, {}, nil
local ns = Test.Namespace { InitDB = function() return db end, RegisterPage = function(p) pages[p.id] = p end, Need = function(x) return x ~= nil end }
ns.ShowPage = function(id)
	shown = id
	if not frames[id] then frames[id] = Frame(); pages[id].Build(frames[id]) end
	pages[id].Refresh(frames[id])
end
ns.OpenPage = ns.ShowPage
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "People.lua", "CardRules.lua", "CardMatch.lua", "CardOpponent.lua", "CardNpcs.lua", "Cards.lua", "CardTable.lua", "CardHelp.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
-- WHAT: Loads the page anew, as after /reload. WHY: What is remembered must come from the saved data.
local function Load() assert(loadfile(ADDON_FILE))("CollectorsCodex", ns); frames.hand = nil end
Load()
ns.Album.Data = function() if cat then return cat end return nil, "Building your sets..." end
ns.Album.GradeOf = function() return { grade = 60, edition = "Silver" } end
ns.Album.ItemIcon = function(id) return "icon" .. tostring(id) end
local M, T = ns.CardMatch, ns.CardTable
local pestle = ns.CardOpponent.Find("pestle")
local list = T.MyCards()
local byName = {}
for _, c in ipairs(list) do byName[c.set.name] = c end
local function Of(...) local out = {}; for i, n in ipairs({ ... }) do out[i] = byName[n] end return out end
check("the test's cards cost what they should", #list == 13 and byName.Low1.cost == 1 and byName.Mid1.cost == 3 and byName.Six.cost == 6)

-- WHAT: The rules of a hand.
check("five different cards within 15 points are a hand", M.CheckHand(Of("Low1", "Low2", "Low3", "Low4", "Low5"), 15) == true and M.CheckHand(Of("Six", "Mid1", "Mid2", "Low1", "Low2"), 15) == true)
local function Why(...) local ok, why = M.CheckHand(Of(...), 15); return not ok and why or "" end
check("four cards, one twice, or 16 points are not", Why("Low1", "Low2", "Low3", "Low4"):match("has 4") and Why("Low1", "Low1", "Low2", "Low3", "Low4"):match("twice")
	and Why("Six", "Five", "Mid1", "Low1", "Low2"):match("costs 16"), Why("Six", "Five", "Mid1", "Low1", "Low2"))
local H = ns.CardHand
local function No(hand, name) local ok, why = H.CanAdd(hand, byName[name]); return not ok and why or "" end
check("can join: yes, while points are left for the rest", H.CanAdd({}, byName.Six) == true and H.CanAdd(Of("Six", "Mid1"), byName.Four) == true)
check("can't: in it already, too dear, too little left for the rest, full", No(Of("Low1"), "Low1"):match("already") and No(Of("Six", "Five", "Low1"), "Four") == "Costs 4, but you have 3 points left."
	and No(Of("Six", "Five"), "Mid1") == "Costs 3. Your 4 points must also pay for 2 more cards." and No(Of("Low1", "Low2", "Low3", "Low4", "Low5"), "Low6"):match("full"), No(Of("Six", "Five"), "Mid1"))

-- WHAT: Character cards (#63).
local bob, eve = ns.CardRules.Character("bob", { cost = 1, sides = { 1, 1, 1, 1 }, ability = "candlelight" }), ns.CardOpponent.Own(pestle)
bob.person = { role = "Bob" }
do
	local ok, why = H.CanAdd({ bob, byName.Low1 }, eve)
	check("a second character card can't join, and it says which one is in", not ok and why:match("room for one character card") and why:match("Take Bob out") and H.CanAdd(Of("Low1"), eve) == true, why)
end

-- WHAT: The page before anything is chosen.
H.Open(pestle)
local f = frames.hand
check("a page without a tab opens", shown == "hand" and pages.hand.noTab)
check("wins and losses against him show before a match", f.record.text == "0 won, 0 lost", f.record.text)
local zone; for _, z in ipairs(M.ZONES) do if z.name == f.zone.text then zone = z end end
local marks = 0; for _, t in ipairs(f.mini) do if t.badge.shown then marks = marks + 1 end end
check("opponent, zone, rule and three marked tiles show before choosing", f.foe.text == "Against William Pestle" and zone and f.zoneText.text == zone.text and marks == 3, f.zone.text)
check("no last hand: empty places, all points, no Play", f.slots[1].card == nil and f.budget.text == "Points left: 15 of 15" and f.play.disabled, f.budget.text)
f.play.scripts.OnClick(f.play)
check("Play without a hand starts nothing and says why", shown == "hand" and T.Current() == nil and f.message.text == "A hand is 5 cards; this one has 0.", f.message.text)
check("all cards are offered, cheapest first, with their cost", f.pool[1].card.set == list[1].set and f.pool[13].shown and not f.pool[14].shown and f.pool[13].cost.text == 6)

-- WHAT: Choosing by clicks.
local function Square(name) for _, b in ipairs(f.pool) do if b.shown and b.card.set and b.card.set.name == name then return b end end end
local function Click(name) local b = Square(name); b.scripts.OnClick(b) end
local GOLD = "1,0.85,0.2"
Click("Six"); Click("Five")
check("clicked cards are in the hand and marked", f.slots[1].card.set == byName.Six.set and f.slots[2].card.set == byName.Five.set and Square("Six").edge.colour == GOLD and f.budget.text == "Points left: 4 of 15", f.budget.text)
check("cards that no longer fit are pale", Square("Mid1").alpha == 0.4 and Square("Low1").alpha == 1 and Square("Six").alpha == 1)
Click("Mid1")
check("a click on one says why", f.slots[3].card == nil and f.message.text:match("^Costs 3%. Your 4 points"), f.message.text)
Square("Four").scripts.OnEnter(Square("Four"))
check("so does pointing at it, with the whole card", f.whole.title.text == "Four" and f.message.text:match("^Costs 4"), f.message.text)
Click("Six")
check("a second click takes a card out", f.slots[1].card.set == byName.Five.set and f.slots[2].card == nil)
f.slots[1].scripts.OnClick(f.slots[1])
check("so does a click in the hand", f.slots[1].card == nil and f.play.disabled)
for i = 1, 4 do Click("Low" .. i) end
check("four cards: still no Play", f.play.disabled)
Click("Low5")
check("five: Play", not f.play.disabled)
f.clear.scripts.OnClick(f.clear)
check("Clear empties it", f.slots[1].card == nil and f.play.disabled)

-- WHAT: Suggesting.
local legal, fits = true, 0
for _ = 1, 30 do
	f.suggest.scripts.OnClick(f.suggest)
	local hand = {}; for i, b in ipairs(f.slots) do hand[i] = b.card end
	if not M.CheckHand(hand, 15) or f.play.disabled then legal = false end
end
check("one click fills in a legal hand, every time", legal)
local Z = {}; for _, z in ipairs(M.ZONES) do Z[z.name] = z end
-- WHAT: How many low cards the suggestions hold in 40 hands. WHY: Westfall gives them +1 on every side.
local function Lows(z) local n = 0; for _ = 1, 40 do for _, c in ipairs(ns.CardOpponent.Hand(list, 15, 40, math.random, z)) do if c.cost <= 2 then n = n + 1 end end end return n end
local west, plain = Lows(Z.Westfall), Lows(nil)
check("the suggestion suits the zone: more low cards in Westfall", west > plain, west .. " against " .. plain)
-- WHAT: Seven cards of which one costs 4. Its numbers add up to 2 less, so only Tanaris, +1 on every side for a cost of 4 or
--       more, makes the hand with it the better one. WHY: With the cards above, dear ones fill the hand in any zone.
local seven = {}
for i, cost in ipairs({ 3, 3, 3, 3, 3, 2, 4 }) do seven[i] = { key = "k" .. i, cost = cost, sides = { 5, 5, 5, cost == 4 and 3 or 5 } } end
local function Dear(z) for _, c in ipairs(ns.CardOpponent.Hand(seven, 15, 300, math.random, z)) do if c.cost == 4 then return true end end return false end
check("and the dear card in Tanaris only", Dear(Z.Tanaris) and not Dear(nil) and not Dear(Z.Westfall))

-- WHAT: Leaving and coming back changes neither zone nor choice.
local before, first = f.zone.text, f.slots[1].card.set.key
f.rules.scripts.OnClick(f.rules)
check("the rules lead back to the hand", shown == "cardrules" and frames.cardrules.back.text == "Back to your hand")
frames.cardrules.back.scripts.OnClick(frames.cardrules.back)
local same = true
for _ = 1, 20 do f.back.scripts.OnClick(f.back); H.Open(pestle); if f.zone.text ~= before then same = false end end
check("the zone and the choice stay", same and shown == "hand" and f.slots[1].card.set.key == first)
check("nothing is saved before a match", db.setCards.hand == nil)
-- WHAT: The marked tiles as text. WHY: Only they come by chance now, so they are what a player might try to change.
local function Marks() local t = {}; for i, x in ipairs(f.mini) do t[i] = x.badge.shown and x.badge.texture or "-" end return table.concat(t, " ") end
local tiles, other, kept = Marks(), {}, true
for k, v in pairs(pestle) do other[k] = v end
other.id, other.name, other.zone = "other", "Somebody Else", "Westfall"
for _ = 1, 10 do
	H.Open(other)
	if f.foe.text ~= "Against Somebody Else" or f.zone.text ~= "Westfall" then kept = false end
	H.Open(pestle)
	if Marks() ~= tiles then kept = false end
end
check("each opponent has a zone of their own, and asking another in between changes no tiles", kept and f.zone.text == "Elwynn Forest")

-- WHAT: Starting, and the last hand.
f.clear.scripts.OnClick(f.clear)
for i = 1, 5 do Click("Low" .. i) end
f.play.scripts.OnClick(f.play)
local m = T.Current()
check("Play starts the match with that hand in that zone", shown == "match" and m.zone.name == before and m.hands[1][1].set.name == "Low1" and m.hands[1][5].set.name == "Low5")
local saved = db.setCards.hand
local plainKeys = #saved == 5
for _, k in ipairs(saved) do if type(k) ~= "string" then plainKeys = false end end
check("the hand is saved for the account, as set keys only", plainKeys and saved[1] == "stem:Low1:2:5", saved[1])
Load(); ns.CardHand.Open(pestle); f = frames.hand
check("after a reload the last hand is filled in and can be played", f.slots[1].card.set.name == "Low1" and f.slots[5].card.set.name == "Low5" and not f.play.disabled and f.budget.text == "Points left: 10 of 15", f.budget.text)

-- WHAT: A set that lost its card.
sets[2].collected = 4
Load(); ns.CardHand.Open(pestle); f = frames.hand
check("a card that is gone is left out, and the page says so", f.slots[4].card.set.name == "Low5" and f.slots[5].card == nil and f.play.disabled
	and f.budget.text == "Points left: 11 of 15. 1 of your chosen cards can't be used any more.", f.budget.text)
ns.ShowPage("hand")
check("it still says so on the next showing", f.budget.text:match("any more"))
Click("Low6")
check("until the hand changes", f.budget.text == "Points left: 10 of 15" and not f.play.disabled, f.budget.text)
sets[2].collected = 5
db.setCards.hand = { "stem:Low1:2:5", "stem:Low1:2:5", 7, "stem:Six:4:55", "stem:Five:4:45", "stem:Four:4:35" }
Load(); ns.CardHand.Open(pestle); f = frames.hand
check("a damaged or too dear saved hand gives what still fits", f.slots[3].card.set.name == "Five" and f.slots[4].card == nil and f.budget.text:match("3 of your"), f.budget.text)
db.setCards.hand = "x"
Load(); ns.CardHand.Open(pestle); f = frames.hand
check("saved nonsense is no hand", f.slots[1].card == nil and f.budget.text == "Points left: 15 of 15", f.budget.text)

-- WHAT: Sets not ready: the page says so, and the choice isn't lost.
for i = 1, 5 do Click("Low" .. i) end
local keep = cat
cat = nil; ns.ShowPage("hand")
check("while the sets are built it says so", f.message.text == "Building your sets..." and f.play.disabled and not f.whole.shown, f.message.text)
cat = keep; ns.ShowPage("hand")
check("and the choice is back afterwards", f.slots[5].card.set.name == "Low5" and not f.play.disabled and f.whole.shown)
db.setCards.won = { pestle = true }
ns.ShowPage("hand"); f.clear.scripts.OnClick(f.clear)
check("a card won is offered with the others", f.pool[1].card.key == "npc:pestle" and f.pool[14].shown and not f.pool[15].shown)
f.pool[1].scripts.OnClick(f.pool[1])
for i = 1, 4 do Click("Low" .. i) end
check("and can be chosen", f.slots[1].card.key == "npc:pestle" and f.slots[5].card and not f.play.disabled)
ns.ShowPage("hand")
check("it stays chosen", f.slots[1].card.key == "npc:pestle")
db.setCards.won = nil
ns.ShowPage("hand")
check("a hand can't keep one that isn't won", f.slots[1].card.set and f.slots[5].card == nil and f.budget.text:match("1 of your chosen cards can't"), f.budget.text)
for i = 5, 13 do sets[i].collected = 0 end
ns.ShowPage("hand"); f.suggest.scripts.OnClick(f.suggest)
check("fewer than five cards: no suggestion, and why", f.message.text == "You need 5 cards to play.", f.message.text)

-- WHAT: On Retail the file adds nothing.
local page
local retail = Test.Namespace { RegisterPage = function(p) page = p end }
retail.Game.IsRetail = function() return true end
assert(loadfile(ADDON_FILE))("CollectorsCodex", retail)
check("Retail: no hand page", page == nil and retail.CardHand == nil)
Test.Done()
