-- Tests for CardNpcs.lua (#62, #63, #64): the list's entries, every answer an asked target can give, what is remembered, the way into a
-- match, the Opponents view, and nothing on Retail.
-- Usage: node tests/lua/run.js test-cardnpcs.lua addon/CollectorsCodex/CardNpcs.lua
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check
local Frame = Test.CardFrame
function CreateFrame() return Frame() end
C_Timer = { After = function() end }

-- WHAT: The player's target and what the game says about it. HIDDEN stands for a value 12.x hides: any use of it but the
--       game's own check is an error. WHY: A hidden value may not be compared or read, and the test must notice if it is.
local target, combat = nil, false
local HIDDEN = Test.Hidden()
function issecretvalue(v) return rawequal(v, HIDDEN) end
function UnitGUID(unit) assert(unit == "target"); return target and target.guid end
function UnitName() return target and target.name end
function UnitIsEnemy() return target ~= nil and target.enemy end
function InCombatLockdown() return combat end
local function Npc(id, name, more)
	target = { guid = "Creature-0-1-0-1-" .. id .. "-00001", name = name }
	for k, v in pairs(more or {}) do target[k] = v end
end

-- WHAT: Six finished leather sets for the player and six cloth sets for William Pestle.
local function Set(name, armor, level, have) return Test.CardSet("stem:" .. name .. ":" .. armor .. ":" .. level, name, armor, level, have) end
local sets = {}
for i = 1, 6 do sets[i] = Set("Mine" .. i, 2, 5, 5) end
for _, k in ipairs({ { "Flax", 5 }, { "Frayed", 2 }, { "Knitted", 10 }, { "Tattered Cloth", 5 }, { "Thin Cloth", 5 }, { "Patchwork", 7 } }) do sets[#sets + 1] = Set(k[1], 1, k[2], 0) end
local cat = { sets = sets, mode = "looks" }

local db, pages, frames, shown, open, printed = {}, {}, {}, nil, false, {}
local ns = Test.Namespace { InitDB = function() return db end, RegisterPage = function(p) pages[p.id] = p end, Print = function(t) printed[#printed + 1] = t end, Need = function(x) return x ~= nil end }
ns.ShowPage = function(id)
	shown = id
	if not frames[id] then frames[id] = Frame(); pages[id].Build(frames[id]) end
	pages[id].Refresh(frames[id])
end
ns.OpenPage = function(id) open = true; ns.ShowPage(id) end
ns.CurrentPage = function() if open then return shown end end
ns.RefreshOpenPage = function() if open then ns.ShowPage(shown) end end
local before, after = { "SetCatalogue", "Grades", "Zones", "Album", "People", "CardRules", "CardMatch", "CardOpponent" }, { "Cards", "CardTable", "CardHand", "CardHelp", "Luck" }
-- WHAT: Loads the card files anew, as after /reload.
local function Load()
	frames = {}
	for _, f in ipairs(before) do assert(loadfile(ADDON_DIR .. f .. ".lua"))("CollectorsCodex", ns) end
	assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
	for _, f in ipairs(after) do assert(loadfile(ADDON_DIR .. f .. ".lua"))("CollectorsCodex", ns) end
	ns.Album.Data = function() if cat then return cat end return nil, "Building your sets..." end
	ns.Album.GradeOf = function() return { grade = 60, edition = "Silver" } end
	ns.Album.ItemIcon = function(id) return "icon" .. tostring(id) end
end
Load()
local function Ask() printed = {}; ns.CardNpcs.Ask(); return table.concat(printed, "\n") end
local function Count(t) local n = 0; for _ in pairs(t or {}) do n = n + 1 end return n end

-- WHAT: The list. A bad entry must fail here and not reach players (PRD story 55).
local numbers, ids, bad = {}, {}, {}
for _, e in ipairs(ns.CardNpcs.LIST) do
	if e.id then if ids[e.id] then bad[#bad + 1] = "id twice: " .. e.id end; ids[e.id] = e end
end
for _, e in ipairs(ns.CardNpcs.LIST) do
	local who = tostring(e.name)
	local function Need(ok, what) if not ok then bad[#bad + 1] = who .. ": " .. what end end
	Need(type(e.npc) == "number" and e.npc > 0 and e.npc % 1 == 0 and not numbers[e.npc], "number")
	numbers[e.npc or 0] = true
	for _, k in ipairs(e.enemy and { "name", "zone", "place" } or { "name", "zone", "place", "say" }) do Need(type(e[k]) == "string" and #e[k] > 2, k) end
	Need(e.side == "Alliance" or e.side == "Horde" or e.side == "Both", "side")
	Need((e.budget and 1 or 0) + (e.hint and 1 or 0) + (e.enemy and 1 or 0) == 1, "plays, hints or is an enemy, one of the three")
	if e.famous ~= nil then Need(e.famous == true and e.budget and type(e.refuse) == "string" and #e.refuse > 10, "a famous one plays, and has a line for refusing") end
	if e.budget then
		Need(type(e.id) == "string" and ns.CardOpponent.Find(e.id) == e, "id")
		Need(e.budget >= 5 and e.budget <= 30 and ns.SetCatalogue.ARMOR[e.armor] and e.tries >= 1 and type(e.hard) == "boolean", "playing style")
		Need(ns.CardOpponent.Zone(e), "a zone with a board")
		Need(e.card and e.card.cost + 4 <= e.budget, "a card he can afford")
	end
	if e.budget or e.enemy then
		-- WHAT: The character card. The painting itself is checked by run-all.js.
		local c = e.card or {}
		Need(type(e.group) == "number" and e.group >= 1 and e.group <= 6 and e.group % 1 == 0, "level group")
		Need(type(e.id) == "string" and ns.CardOpponent.CardOf("npc:" .. e.id), "a card found by its key")
		Need(type(c.cost) == "number" and c.cost >= 1 and c.cost <= 6 and c.cost % 1 == 0, "cost")
		Need(type(c.sides) == "table" and #c.sides == 4, "four numbers")
		for _, s in ipairs(c.sides or {}) do Need(s >= 1 and s <= 10 and s % 1 == 0, "a number from 1 to 10") end
		Need(ns.CardRules.ABILITIES[c.ability], "ability")
		Need(type(c.line) == "string" and #c.line > 5 and #c.line <= 60 and type(c.art) == "string", "the card's line and painting")
	else
		Need(type(e.hint) == "string" and #e.hint > 10, "hint")
		-- WHAT: A hint leads to one who plays, or to an enemy in the list (#64), and never to another hint.
		Need(ids[e.leads] and not ids[e.leads].hint, "a hint that leads nowhere")
	end
end
check("every entry is complete, and every hint leads to someone in the list", #bad == 0, table.concat(bad, "; "))
-- WHAT: The make-up of levels 1-10: who can be met by each side. WHY: PRD-004: both factions get the same.
local HOME = { ["Elwynn Forest"] = "Alliance", ["Dun Morogh"] = "Alliance", ["Stormwind City"] = "Alliance", Durotar = "Horde", ["Tirisfal Glades"] = "Horde", Orgrimmar = "Horde",
	Westfall = "Alliance", Duskwood = "Alliance", Ironforge = "Alliance", ["The Barrens"] = "Horde", ["Thunder Bluff"] = "Horde", ["Hillsbrad Foothills"] = "Horde", ["Silverpine Forest"] = "Horde" }
local made, led = {}, { Alliance = 0, Horde = 0 }
for _, e in ipairs(ns.CardNpcs.LIST) do
	local home = HOME[e.zone]
	-- WHAT: From level 31 on most are met by both sides, so nobody is near a home there.
	if e.group and e.group <= 3 then
		local at, k = home .. e.group, e.famous and 1 or e.enemy and 3 or 2
		made[at] = made[at] or { 0, 0, 0 }
		made[at][k] = made[at][k] + 1
	end
	for side in pairs(led) do if e.hint and (e.side == side or e.side == "Both") then led[side] = led[side] + 1 end end
end
for group, want in ipairs({ "1,2,1", "1,0,1", "1,1,1" }) do
	local a, h = table.concat(made["Alliance" .. group] or {}, ","), table.concat(made["Horde" .. group] or {}, ",")
	check("level group " .. group .. ": each side has the same famous, lesser-known and dropped ones near home", a == want and h == want, a .. " " .. h)
end
local even, drops = {}, {}
for _, e in ipairs(ns.CardNpcs.LIST) do
	if e.group then
		even[e.group] = (even[e.group] or 0) + (e.side == "Alliance" and 1 or e.side == "Horde" and -1 or 0)
		drops[e.group] = (drops[e.group] or 0) + (e.enemy and 1 or 0)
	end
end
check("in every level group both sides can meet the same number, and at least two drop their card", table.concat(even, ",") == "0,0,0,0,0,0" and table.concat(drops, ",") == "2,2,2,2,3,7", table.concat(even, ",") .. " " .. table.concat(drops, ","))
check("each side has hints", led.Alliance >= 1 and led.Horde >= 1)
check("loading the files again adds nobody twice, and an enemy is no opponent", #ns.CardOpponent.LIST == 34 and #ns.CardOpponent.OWNERS == 52 and ns.CardOpponent.Find("hogger") == nil)

-- WHAT: Before anyone is found.
ns.OpenPage("cards")
local cards = frames.cards
cards.switch.scripts.OnClick(cards.switch)
local panel = cards.npcs
-- WHAT: Every text now on the view. WHY: A name anywhere on it would give the surprise away.
local function Texts()
	local out = { panel.answer.text or "" }
	for _, c in ipairs({ panel.found, panel.hints }) do
		if c.empty.shown then out[#out + 1] = c.empty.text end
		for _, r in ipairs(c.rows) do if r.shown then for _, k in ipairs({ "name", "record", "style", "text", "from" }) do if r[k] then out[#out + 1] = r[k].text end end end end
	end
	return table.concat(out, "\n")
end
check("the switch shows the opponents in place of the cards", panel.shown and cards.switch.text == "Cards" and not cards.whole.shown and not cards.scroll.shown and not cards.sort.shown and not cards.chips[1].shown)
check("nobody found: nothing about who there is to find", not Texts():match("Pestle") and not Texts():match("Goldshire") and not Texts():match("%d") and panel.found.empty.shown and panel.hints.empty.shown, Texts())

-- WHAT: Targets that can't be asked.
target = nil
check("no target: says to target an NPC", Ask():match("^target an NPC first") and #printed == 1, printed[1])
check("the answer is on the page too", panel.answer.text == printed[1])
target = { guid = "Player-1-00000001", name = "Somebody" }
check("a player: only NPCs can be asked", Ask():match("^only NPCs"), printed[1])
target = { guid = "Pet-0-1-0-1-253-00001", name = "Cat" }
check("a pet with a listed number is no NPC", Ask():match("^only NPCs"), printed[1])
target = { guid = HIDDEN, name = HIDDEN, enemy = HIDDEN }
check("a hidden ID: the player is told", Ask():match("hides who your target is") and #printed == 1, printed[1])
combat = true
Npc(253, "William Pestle")
check("in combat it only says so", Ask():match("^you're in a fight") and #printed == 1 and shown == "cards" and Count(db.setCards.found) == 0, printed[1])
combat = false

-- WHAT: A short no.
Npc(9999, "Some Guard")
local no = Ask()
check("an NPC who isn't in the list: a short no", no:match('^Some Guard: "[^"]+"$') and #no < 40 and #printed == 1, no)
check("the same one every time", Ask() == no)
Npc(9999, "William Pestle")
check("the name alone makes nobody an opponent", Ask():match('^William Pestle: "') and shown == "cards" and Count(db.setCards.found) == 0, printed[1])
Npc(9999, HIDDEN)
check("a hidden name isn't touched", Ask():match('^They: "'), printed[1])
Npc(253, "William Pestle", { enemy = true })
check("an enemy won't play, also a listed one", Ask():match("would rather fight") and Count(db.setCards.found) == 0, printed[1])
Npc(448, "Hogger")
check("nor one that drops its card, whatever the game says of it", Ask():match("^Hogger would rather fight") and #printed == 1, printed[1])
UnitIsEnemy = nil
Npc(9999, "Some Guard")
check("a missing game function does no harm", Ask() == no)
function UnitIsEnemy() return target ~= nil and target.enemy end

-- WHAT: A hint.
Npc(240, "Marschall")
check("a hint, in character and under the game's own name", Ask():match('^Marschall: "No, I have kobolds.*candle wax') and #printed == 1, printed[1])
check("it is kept and shown, still without the name of the one it's about", db.setCards.hints[240] == true and Texts():match("candle wax") and Texts():match("Marshal Dughan, Goldshire") and not Texts():match("Pestle") and not Texts():match("found$"), Texts())
Ask()
check("asked twice, it's there once", panel.hints.rows[1].shown and not panel.hints.rows[2])

-- WHAT: One who plays, asked with too few cards, before the sets are ready, and then for real.
for i = 1, 3 do sets[i].collected = 4 end
Npc(253, "Wilhelm")
local line = Ask()
check("too few cards: the answer, found, and how many are missing", line:match('^Wilhelm: "Mind the candles') and line:match("you found an opponent") and line:match("You need 2 more cards to play") and shown == "cards", line)
local row = panel.found.rows[1]
check("found, but Play is grey and the view says why", row.shown and row.play.disabled and panel.answer.text:match("2 more cards"), panel.answer.text)
for i = 1, 3 do sets[i].collected = 5 end
local keep = cat; cat = nil
check("sets not ready: says so", Ask():match("Building your sets") and shown == "cards", printed[2])
cat = keep
open, shown = false, "album"
line = Ask()
check("with five cards the hand page opens against him, also from a closed window", open and shown == "hand" and frames.hand.foe.text == "Against William Pestle" and #printed == 1, line)
check("he plays in his own zone", frames.hand.zone.text == "Elwynn Forest", frames.hand.zone.text)

-- WHAT: Replaying from the Cards tab, after a reload and far away.
target = nil
Load()
ns.OpenPage("cards"); cards = frames.cards
cards.switch.scripts.OnClick(cards.switch); panel = cards.npcs; row = panel.found.rows[1]
check("found opponents and hints are there after a reload", row.shown and row.name.text == "William Pestle" and row.record.text == "0 won, 0 lost" and row.style.text:match("Goldshire.*Elwynn Forest.*Cloth.*5 points") and panel.hints.rows[1].shown, row.style.text)
check("a hint about someone found is marked", panel.hints.rows[1].from.text:match("found$"), panel.hints.rows[1].from.text)
row.play.scripts.OnClick(row.play)
check("Play leads to the hand page without a target", shown == "hand" and frames.hand.foe.text == "Against William Pestle")
frames.hand.suggest.scripts.OnClick(frames.hand.suggest); frames.hand.play.scripts.OnClick(frames.hand.play)
check("and a match starts", shown == "match" and ns.CardTable.Current() ~= nil)
ns.ShowPage("cards")
check("back on the tab the opponents are still on show, with Continue", cards.npcs.shown and cards.going.shown and row.play.disabled and panel.answer.text:match("Finish the match"), panel.answer.text)
Npc(253, "William Pestle")
check("asking during a match says to finish it first", Ask():match("Finish the match you're in") and shown == "cards", printed[2])
cards.going.scripts.OnClick(cards.going)
check("Continue leads back to the match", shown == "match")
ns.ShowPage("cards")
cards.switch.scripts.OnClick(cards.switch)
check("the switch brings the cards back", not cards.npcs.shown and cards.whole.shown and cards.scroll.shown and cards.sort.shown and cards.chips[1].shown and cards.summary.shown and cards.switch.text == "Opponents")
Npc(295, "Innkeeper Farley")
printed = {}
cards.ask.scripts.OnClick(cards.ask)
check("the Ask button shows the answer on the opponents' view", cards.npcs.shown and panel.answer.text:match("gnoll tracks") and panel.hints.rows[2].shown and #printed == 1, panel.answer.text)

-- WHAT: Character cards (#63).
local N, pestle, keep = ns.CardNpcs, ns.CardOpponent.Find("pestle"), db.setCards.won
db.setCards.won = nil
check("nothing won: no character card", #N.Won() == 0)
local first = N.Win(pestle)
check("the first win gives his card, the second gives nothing", first and first.key == "npc:pestle" and N.Win(pestle) == nil and #N.Won() == 1 and N.Won()[1].key == "npc:pestle")
check("only his id is saved", Count(db.setCards.won) == 1 and db.setCards.won.pestle == true)
check("an opponent without a card gives none", N.Win({ id = "nocard" }) == nil and Count(db.setCards.won) == 1)
local text, art = ns.Cards.Texts(first), ns.Cards.Art(first)
check("the card shows his name, place, ability and line", text.title == "William Pestle" and text.set:match("Goldshire.*Elwynn") and text.rule == "Candlelight" and text.ruleText:match("get %+1") and text.line:match("^Never cheats"), text.set)
for _, k in ipairs({ "body", "badge", "frame", "tile", "coin", "stone" }) do check("a picture of its own: " .. k, art[k]:match("%-character%.%a+$"), art[k]) end
check("and his painting", art.painting:match("william%-pestle%.jpg$"), art.painting)
check("a card's key leads back to it, others to nothing", ns.CardOpponent.CardOf("npc:pestle").char == "pestle" and ns.CardOpponent.CardOf("npc:nobody") == nil and ns.CardOpponent.CardOf("stem:Flax:1:5") == nil)
Load()
ns.Cards.opponents = false
ns.OpenPage("cards"); cards = frames.cards
check("after a reload it is on the Cards tab, before the sets of its cost", cards.tiles[1].card.key == "npc:pestle" and cards.tiles[2].card.set and cards.whole.title.text == "William Pestle" and cards.whole.rule.text == "Candlelight" and cards.summary.text:match("^6 cards from your finished sets and 1 won"), cards.summary.text)
cards.tiles[1].scripts.OnClick(cards.tiles[1])
panel = cards.npcs; row = panel.found.rows[1]
check("a click on it shows the opponents", panel.shown and row.shown)
db.setCards.won = 5
check("damaged wins start empty", #ns.CardNpcs.Won() == 0)
db.setCards.won = { nobody = true }
check("an unknown one shows nothing", #ns.CardNpcs.Won() == 0)

-- WHAT: An enemy's card (#64). How a defeat is noticed is in test-carddrop.lua.
db.setCards.won = nil
ns.ShowPage("cards")
check("a hint about an enemy says nothing more before the defeat", panel.hints.rows[2].text.text:match("gnoll") and not panel.hints.rows[2].from.text:match("defeated"), panel.hints.rows[2].from.text)
check("numbers of nobody, a stranger or an opponent give nothing", ns.CardNpcs.Defeat(nil) == nil and ns.CardNpcs.Defeat(1) == nil and ns.CardNpcs.Defeat(253) == nil and Count(db.setCards.won) == 0)
local hog = ns.CardNpcs.Defeat(448)
check("the first defeat gives the card, the second nothing", hog and hog.key == "npc:hogger" and ns.CardNpcs.Defeat(448) == nil and db.setCards.won.hogger == true)
local ht = ns.Cards.Texts(hog)
check("his card shows name, place, ability and line", ht.title == "Hogger" and ht.set:match("South%-west.*Elwynn") and ht.rule == "Rampage" and ht.line:match("^Grrr"), ht.set)
ns.ShowPage("cards")
check("he is no opponent, and the hint about him is marked", #ns.CardNpcs.Found() == 1 and panel.hints.rows[2].from.text:match("defeated$"), panel.hints.rows[2].from.text)
ns.Cards.View(false)
check("his card is on the Cards tab", cards.tiles[1].card.key == "npc:hogger")
cards.tiles[1].scripts.OnClick(cards.tiles[1])
check("a click on it leads nowhere", not panel.shown and shown == "cards")
-- WHAT: A match with his card in the player's hand, read back from the saved data.
ns.CardTable.Current().over = 0
local mine = { hog }
for _, c in ipairs(ns.Cards.Mine(cat)) do if c.set and #mine < 5 then mine[#mine + 1] = c end end
ns.CardTable.Play(mine, ns.CardTable.Setup(ns.CardOpponent.Find("pestle")))
Load(); ns.OpenPage("match")
local again = ns.CardTable.Current()
check("a saved match with his card comes back", again and again.start[1][1].key == "npc:hogger" and again.start[1][1].ability == "rampage")
again.over = 0
ns.Cards.View(true); cards = frames.cards; panel = cards.npcs; row = panel.found.rows[1]

-- WHAT: A famous opponent (#65), asked with nobody beaten, then after each kind of win.
db.setCards.won, db.setCards.found, db.setCards.results = nil, {}, nil
Npc(1402, "Topper")
line = Ask()
check("a famous one refuses, is remembered, and the reason is given", line:match('^Topper: "Shine yer') and line:match("you found an opponent") and line:match("Beat another of levels 1%-10 first, at cards or in a fight, then ask Topper McNabb again") and shown == "cards" and db.setCards.found.topper, line)
check("on the view Play is grey, with the reason", row.shown and row.name.text == "Topper McNabb" and row.play.disabled and row.style.text == "Beat another of levels 1-10 first, at cards or in a fight", row.style.text)
check("asking about others adds nothing to the results", db.setCards.results == nil or Count(db.setCards.results) <= 1)
db.setCards.won = { topper = true, gamon = true }
check("famous ones don't count for each other or themselves", N.Refuses ~= nil and ns.CardNpcs.Refuses(ns.CardOpponent.Find("topper")) ~= nil)
db.setCards.won, db.setCards.results = nil, { pestle = { won = 0, lost = 3 }, marleth = "x" }
check("nor do losses or damaged results", ns.CardNpcs.Refuses(ns.CardOpponent.Find("topper")) ~= nil)
db.setCards.results = { winters = { won = 1, lost = 0 } }
check("a win at cards is enough, also from before wins gave cards", ns.CardNpcs.Refuses(ns.CardOpponent.Find("topper")) == nil)
db.setCards.results, db.setCards.won = nil, { zalazane = true }
check("so is a defeated enemy", ns.CardNpcs.Refuses(ns.CardOpponent.Find("gamon")) == nil)
line = Ask()
check("then he plays, on the board outside his city", line:match('^Topper: "Spare a copper') and shown == "hand" and frames.hand.zone.text == "Elwynn Forest" and #printed == 1, line)
ns.ShowPage("cards")
check("and Play works", not row.play.disabled and row.style.text:match("^The streets.*Stormwind City"), row.style.text)
-- WHAT: The next groups (#67). WHY: In levels 11-20 nobody but the drops opens the famous ones.
local function Refuses(id) return ns.CardNpcs.Refuses(ns.CardOpponent.Find(id)) end
check("a win in one group opens no other", Refuses("shaw") == "Beat another of levels 11-20 first, at cards or in a fight" and Refuses("magni") == "Beat another of levels 21-30 first, at cards or in a fight")
ns.CardNpcs.Defeat(3438)
check("a drop of levels 11-20 opens both famous ones there, for either side", Refuses("shaw") == nil and Refuses("mankrik") == nil and Refuses("cairne") ~= nil)
ns.CardNpcs.Defeat(522)
check("and one of levels 21-30 those of that group", Refuses("magni") == nil and Refuses("cairne") == nil)
Npc(3057, "Cairne")
check("Cairne plays on the plains below his city", Ask():match('^Cairne: "Sit, young one') and shown == "hand" and frames.hand.zone.text == "The Barrens", frames.hand.zone.text)
ns.ShowPage("cards")
check("a lesser-known one never refuses", ns.CardNpcs.Refuses(ns.CardOpponent.Find("pestle")) == nil)

-- WHAT: Damaged saved data, and names the list doesn't know.
db.setCards.found, db.setCards.hints = "x", 7
ns.ShowPage("cards")
check("damaged finds and hints start empty", panel.found.empty.shown and panel.hints.empty.shown and not row.shown)
db.setCards.found, db.setCards.hints = { nobody = true }, { [1] = true, [253] = true }
ns.ShowPage("cards")
check("unknown ones show nothing", panel.found.empty.shown and panel.hints.empty.shown)

-- WHAT: A practice match: no target, the player's own zone, and nothing kept of it whoever wins.
-- WHY:  The owner's rule: a way to play anywhere that never gives a card.
local here = "Duskwood"
function GetRealZoneText() return here end
target = nil
if ns.CardTable.Current() then ns.CardTable.Current().over = 0 end
db.setCards.found, db.setCards.won, db.setCards.results, db.setCards.match = nil, nil, nil, nil
ns.ShowPage("cards")
check("with nobody found the practice button is there", panel.found.empty.shown and not panel.practice.disabled)
panel.practice.scripts.OnClick(panel.practice)
check("it opens the hand page on the board of the zone the player is in", shown == "hand" and frames.hand.foe.text == "Against Practice partner" and frames.hand.zone.text == "Duskwood" and frames.hand.record.text:match("^Practice"), frames.hand.zone.text)
here = "Westfall"
ns.CardNpcs.Practice()
check("in another zone it is that one's board", frames.hand.zone.text == "Westfall", frames.hand.zone.text)
for _, z in ipairs({ "Stormwind City", HIDDEN }) do
	here = z
	ns.CardNpcs.Practice()
	check("a zone without a board, or a hidden one, gets some board", shown == "hand" and #frames.hand.zone.text > 3, frames.hand.zone.text)
end
here = "Duskwood"
combat, shown, printed = true, "cards", {}
ns.CardNpcs.Practice()
check("not in a fight", shown == "cards" and printed[1]:match("^you're in a fight"), printed[1])
combat = false
for winner = 1, 2 do
	ns.CardNpcs.Practice()
	frames.hand.suggest.scripts.OnClick(frames.hand.suggest); frames.hand.play.scripts.OnClick(frames.hand.play)
	local m = ns.CardTable.Current()
	check("the match starts, their hand costs no more than the player's", shown == "match" and not m.over and m.cost[2] <= m.cost[1], m.cost[2] .. " to " .. m.cost[1])
	check("it is saved like any match", db.setCards.match and db.setCards.match.foe == "practice")
	-- WHAT: Ends it by giving up; for a win the other side gives up. WHY: The page's own button, so the real end of a match runs.
	local giveUp = ns.CardMatch.GiveUp
	ns.CardMatch.GiveUp = function(x) giveUp(x, 3 - winner) end
	frames.match.giveUp.scripts.OnClick(frames.match.giveUp); frames.match.giveUp.scripts.OnClick(frames.match.giveUp)
	ns.CardMatch.GiveUp = giveUp
	check("side " .. winner .. " wins: no card, no result, no opponent", m.over == winner and not m.prize and Count(db.setCards.won) == 0 and Count(db.setCards.results) == 0 and Count(db.setCards.found) == 0 and db.setCards.match == nil)
	check("and no famous one plays because of it", Refuses("topper") ~= nil)
end
frames.match.again.scripts.OnClick(frames.match.again)
check("Play again leads to more practice", shown == "hand" and frames.hand.foe.text == "Against Practice partner")
frames.hand.suggest.scripts.OnClick(frames.hand.suggest); frames.hand.play.scripts.OnClick(frames.hand.play)
Load(); ns.OpenPage("match")
check("a practice match comes back after a reload", ns.CardTable.Current() and ns.CardTable.Current().zone.name == "Duskwood")
frames.match.giveUp.scripts.OnClick(frames.match.giveUp); frames.match.giveUp.scripts.OnClick(frames.match.giveUp)
frames.match.again.scripts.OnClick(frames.match.again)
check("and can be followed by another", shown == "hand" and frames.hand.zone.text == "Duskwood")
for i = 1, 3 do sets[i].collected = 4 end
shown = "cards"; ns.OpenPage("cards"); ns.Cards.View(true); panel = frames.cards.npcs
check("with too few cards it is grey, and the view says why", panel.practice.disabled and panel.answer.text:match("more cards? to play"), panel.answer.text)
for i = 1, 3 do sets[i].collected = 5 end

-- WHAT: On Retail the file adds nothing. /codex ask itself is in test-core.lua.
local retail = Test.Namespace { RegisterPage = function() end }
retail.Game.IsRetail = function() return true end
assert(loadfile(ADDON_FILE))("CollectorsCodex", retail)
check("Retail: no card NPCs", retail.CardNpcs == nil)
Test.Done()
