-- Tests for CardTable.lua (#57 to #61, #63): starting from the Cards tab, the preview, the whole card's explanation, the pause before
-- the opponent moves, a whole match played by clicking through the window, combat, reloads, giving up and the results.
-- Usage: node tests/lua/run.js test-cardtable.lua addon/CollectorsCodex/CardTable.lua
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-in frames that keep pictures and colours. WHY: Owner, preview and raised numbers are shown by colour.
-- WHAT: The frame listening to each game event. WHY: The test starts combat through it.
local listening = {}
local function Frame()
	local f = Test.Frame()
	rawset(f, "RegisterEvent", function(self, e) listening[e] = self end)
	rawset(f, "SetTexture", function(self, t) self.texture = t end)
	rawset(f, "SetColorTexture", function(self, r, g, b) self.colour = r .. "," .. g .. "," .. b end)
	rawset(f, "SetTextColor", function(self, r, g, b) self.colour = r .. "," .. g .. "," .. b end)
	rawset(f, "CreateTexture", function() return Frame() end)
	rawset(f, "CreateFontString", function() return Frame() end)
	return f
end
function CreateFrame() return Frame() end
-- WHAT: Timers wait until the test runs them. WHY: The pause before the opponent's move is checked.
local timers = {}
C_Timer = { After = function(wait, fn) timers[#timers + 1] = { wait, fn } end }
local function RunTimers() local t = timers; timers = {}; for _, x in ipairs(t) do x[2]() end end

local function Set(key, name, armor, level, have)
	local s = { key = key, name = name, total = 5, collected = have, armor = armor, minLevel = level, maxLevel = level, pieces = {} }
	for i = 1, 5 do s.pieces[i] = { id = level * 100 + i, e = "CHEST", ap = i, rl = level, c = 4, sc = armor } end
	return s
end
-- WHAT: Five finished leather and mail sets for the player, and six unfinished cloth sets for William Pestle.
local mineSets, sets = {}, {}
for i, k in ipairs({ { "Burnt Leather:2:8", 2, 8 }, { "Dirty Leather:2:5", 2, 5 }, { "Light Mail:3:10", 3, 10 }, { "Rusted Chain:3:5", 3, 5 }, { "Worn Leather:2:6", 2, 6 } }) do
	mineSets[i] = Set("stem:" .. k[1], k[1]:match("^[^:]+"), k[2], k[3], 5)
	sets[#sets + 1] = mineSets[i]
end
for _, k in ipairs({ { "Flax:1:5", 5 }, { "Frayed:1:2", 2 }, { "Knitted:1:10", 10 }, { "Tattered Cloth:1:5", 5 }, { "Thin Cloth:1:5", 5 }, { "Patchwork:1:7", 7 } }) do
	sets[#sets + 1] = Set("stem:" .. k[1], k[1]:match("^[^:]+"), 1, k[2], 0)
end

local db, pages, shown, frames, printed = {}, {}, nil, {}, {}
local cat = { sets = sets, mode = "looks" }
local ns = Test.Namespace {
	InitDB = function() return db end,
	RegisterPage = function(p) pages[p.id] = p end,
	Print = function(t) printed[#printed + 1] = t end,
	Need = function(x) return x ~= nil end,
}
-- WHAT: The window: open or closed. Closing hides the page on it, which runs its OnHide.
local open = true
ns.CurrentPage = function() if open then return shown end end
ns.CloseWindow = function() open = false; local s = frames[shown].scripts.OnHide; if s then s() end end
ns.ShowPage = function(id)
	if shown and shown ~= id and frames[shown] and frames[shown].scripts.OnHide then frames[shown].scripts.OnHide() end
	shown, open = id, true
	if not frames[id] then frames[id] = Frame(); pages[id].Build(frames[id]) end
	pages[id].Refresh(frames[id])
end
ns.OpenPage = ns.ShowPage
for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "People.lua", "CardRules.lua", "CardMatch.lua", "CardOpponent.lua", "CardNpcs.lua", "Cards.lua", "CardHand.lua", "CardHelp.lua" }) do
	assert(loadfile(ADDON_DIR .. f))("CollectorsCodex", ns)
end
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
ns.Album.Data = function() return cat end
ns.Album.GradeOf = function() return { grade = 60, edition = "Silver" } end
ns.Album.ItemIcon = function(id) return "icon" .. tostring(id) end
local T, M = ns.CardTable, ns.CardMatch
local pestle = ns.CardOpponent.Find("pestle")
check("the match page has no tab", pages.match and pages.match.noTab)

-- WHAT: The way in from the Cards tab.
ns.ShowPage("cards")
local cards = frames.cards
check("without a match there is nothing to continue", not cards.going.shown)
mineSets[1].collected, mineSets[2].collected = 4, 4
ns.ShowPage("cards")
check("with three cards it says two are missing", cards.summary.text:match("2 more needed to play$"), cards.summary.text)
-- WHAT: A legal hand of the player's cards.
local function Mine() return ns.CardOpponent.Hand((T.MyCards()), 15, 40, math.random) end
local ok, reason = T.Play((T.MyCards()), T.Setup(pestle))
check("and no match can start", not ok and reason == "A hand is 5 cards; this one has 3." and T.Current() == nil and shown == "cards", reason)
mineSets[1].collected, mineSets[2].collected = 5, 5
local five = Mine()
cat = nil
ok, reason = T.Play(five, T.Setup(pestle))
check("sets not ready: no match, and why", not ok and reason == "Your sets aren't ready yet.", reason)
cat = { sets = mineSets, mode = "looks" }
ok, reason = T.Play(five, T.Setup(pestle))
check("no cards for him: says so", not ok and reason:match("^William Pestle has no cards"), reason)
cat = { sets = sets, mode = "looks" }

-- WHAT: A match that the player starts. `first` is fixed by trying until the wanted side starts.
local function StartWith(first)
	repeat
		timers = {}
		-- WHAT: No character card yet. WHY: These checks are about hands of set cards; #63's come at the end.
		ns.Cards.Settings().won = nil
		ns.CardHand.Open(pestle)
		assert(shown == "hand", "asking leads to the hand page")
		local h = frames.hand
		h.suggest.scripts.OnClick(h.suggest); h.play.scripts.OnClick(h.play)
		local m = T.Current()
		if m.turn ~= first then m.over = 0 end
	until m.turn == first and not m.over
	return T.Current(), frames.match
end
local m, f = StartWith(1)
check("the button, a hand and Play open the match with two hands of five", shown == "match" and #m.hands[1] == 5 and #m.hands[2] == 5 and f.mine[5].shown and f.theirs[5].shown)
check("the first card is shown whole, with printed numbers", f.whole.title.text == ns.Cards.Title(m.hands[1][1]) and f.explain.text:match("^In hand"), f.explain.text)
check("your turn, 5-5, nothing to play again", f.status.text:match("^Your turn") and f.scoreMine.text == "You 5" and f.scoreTheirs.text == "Them 5" and not f.again.shown, f.status.text)
check("no opponent's card is the player's", (function() for _, c in ipairs(m.hands[2]) do if c.set and ns.People.GivesCard(c.set) then return false end end return true end)())
local n = 0; for _, t in pairs(m.tiles) do n = n + 1 end
check("three marked tiles", n == 3)
f.theirs[2].scripts.OnEnter(f.theirs[2])
check("his card is shown whole too, without a grade", f.whole.title.text == ns.Cards.Title(m.hands[2][2]) and f.whole.grade.text == "Bronze: adds nothing", f.whole.grade.text)

-- WHAT: A board set up by hand for the preview: a weak enemy above the middle, and a leather tile in the middle.
local BLUE, REDC, GOLD = "0.2,0.5,1", "0.95,0.25,0.2", "1,0.85,0.2"
m.tiles, m.zone = { [5] = 2, [1] = 1 }, M.ZONES[1]
m.board[2] = { owner = 2 }
m.board[2].card = { key = "weak", sides = { 1, 1, 1, 1 }, up = {}, cost = 1, armor = 1, set = m.hands[2][2].set, person = m.hands[2][2].person, edition = "Bronze" }
local li; for i, c in ipairs(m.hands[1]) do if c.armor == 2 then li = i end end
local leather = m.hands[1][li]
f.board[5].scripts.OnClick(f.board[5])
check("a tile without a picked card does nothing", not m.board[5])
f.mine[li].scripts.OnClick(f.mine[li])
check("a click picks a card and marks it", f.mine[li].edge.colour == GOLD and f.status.text == "Now click a tile", f.status.text)
f.board[5].scripts.OnEnter(f.board[5])
check("pointing at a tile shows what would flip", f.board[2].edge.colour == GOLD and f.board[5].edge.colour == BLUE and f.explain.text:match("it flips 1 card%.") and not m.board[5] and m.board[2].owner == 2, f.explain.text)
check("with the numbers it would have, raised ones gold", f.board[5].sides[1].text == leather.sides[1] + 1 and f.board[5].sides[1].colour == GOLD)
f.board[5].scripts.OnLeave(f.board[5])
check("leaving the tile ends the preview", f.board[2].edge.colour == REDC and not f.board[5].sides[1].shown)
f.mine[li].scripts.OnClick(f.mine[li])
check("a second click puts the card back", f.mine[li].edge.colour == BLUE)
f.mine[li].scripts.OnClick(f.mine[li])
f.board[5].scripts.OnClick(f.board[5])
check("card, then tile: placed and flipped", m.board[5].card == leather and m.board[2].owner == 1 and f.board[5].new.shown and #m.hands[1] == 4 and not f.mine[5].shown)
f.board[5].scripts.OnEnter(f.board[5])
check("pointing at a card on the board: whole card, numbers now and why", f.whole.title.text == ns.Cards.Title(leather)
	and f.whole.sides[1].text == leather.sides[1] and f.explain.text:match("top " .. (leather.sides[1] + 1) .. ",") and f.explain.text:match("Leather tile"), f.explain.text)
m.tiles[2] = 4
f.board[2].scripts.OnEnter(f.board[2])
check("a lowered number is red", f.board[2].sides[1].text == 0 and f.board[2].sides[1].colour == "1,0.4,0.35" and f.explain.text:match("%-1 for the Plate tile"), f.board[2].sides[1].colour)
check("the log says what happened", f.log.text:match("^You placed .*: 1 flipped"), f.log.text)

-- WHAT: The pause.
check("he thinks first, and the page says so", f.status.text == "William Pestle is thinking..." and #timers == 1 and timers[1][1] == T.WAIT and m.turn == 2, f.status.text)
f.mine[1].scripts.OnClick(f.mine[1])
check("no card can be picked meanwhile", f.mine[1].edge.colour == BLUE)
RunTimers()
check("then his card lands", m.turn == 1 and #m.hands[2] == 4 and f.log.text:match("^They placed"), f.log.text)
f.back.scripts.OnClick(f.back)
check("back on the Cards tab the match can be continued", shown == "cards" and cards.going.shown)
cards.going.scripts.OnClick(cards.going)
check("and is the same one", shown == "match" and T.Current() == m)

-- WHAT: The zone on the page: its name and rule, the marks on empty tiles, and the numbers with their reason.
m.zone = M.ZONES[6]; m.tiles[5] = nil
f.board[5].scripts.OnEnter(f.board[5])
check("the zone's name and rule are shown", f.zone.text == "Burning Steppes" and f.zoneText.text == M.ZONES[6].text)
-- WHAT: `lit` is what Candlelight adds. WHY: The opponent chooses at random; his own card may lie next to this one after
--       taking it, and then rightly adds 1.
local lit = select(4, M.Effects(m, leather, 5, m.board[5].owner))
check("its bonus is in the numbers and explained", f.board[5].sides[1].text == leather.sides[1] + 2 + lit and f.explain.text:match("Every side: %+2 for the centre[%.,]"), f.explain.text)
m.zone = M.ZONES[3]
f.board[5].scripts.OnEnter(f.board[5])
local corner; for _, i in ipairs({ 1, 3, 7, 9 }) do if not m.board[i] then corner = i end end
check("an empty corner says what it gives, a card covers the mark", f.board[corner].bonus.text == "Any card +1" and f.board[5].bonus.text == "", f.board[corner].bonus.text)
f.board[5].scripts.OnLeave(f.board[5])

-- WHAT: The rules page and back.
f.rules.scripts.OnClick(f.rules)
check("the rules open from the match, and Back returns to it", shown == "cardrules" and frames.cardrules.back.text == "Back to match")
frames.cardrules.back.scripts.OnClick(frames.cardrules.back)
check("the match is still the same one", shown == "match" and T.Current() == m)
ns.ShowPage("cards")
cards.rules.scripts.OnClick(cards.rules)
check("they open from the Cards tab too", shown == "cardrules" and frames.cardrules.back.text == "Back to cards")
frames.cardrules.back.scripts.OnClick(frames.cardrules.back)
check("and go back there", shown == "cards")

-- WHAT: Sudden death through the window. The last tile is set up so that the match stands at 5-5.
T.Current().over = 0
m, f = StartWith(1)
local function Level()
	local c = { key = "level", sides = { 1, 1, 1, 1 }, up = {}, cost = 1, set = mineSets[1], edition = "Bronze" }
	m.zone, m.tiles = M.ZONES[1], {}
	-- WHAT: Tile 9 is emptied. WHY: His first card may have landed there, and the last move below needs it.
	m.board[9] = nil
	for i = 1, 8 do m.board[i] = { card = c, owner = i <= 4 and 1 or 2 } end
	m.hands, m.placed, m.turn = { { c }, { c } }, 8, 1
	f.mine[1].scripts.OnClick(f.mine[1]); f.board[9].scripts.OnClick(f.board[9])
end
Level()
check("at 5-5 the page offers to play on", m.tie and f.status.text:match("^5%-5!") and f.again.shown and f.again.text == "Play on" and #timers == 0, f.status.text)
ns.ShowPage("cards")
check("and the Cards tab leads back to it", cards.going.shown)
cards.going.scripts.OnClick(cards.going)
f.again.scripts.OnClick(f.again)
check("a click clears the board, hands are full, and he starts this time", T.Current() == m and next(m.board) == nil and f.mine[5].shown and f.theirs[5].shown
	and not f.again.shown and #timers == 1 and m.turn == 2 and f.log.text:match("^5%-5: sudden death 1 of 2"), f.log.text)
RunTimers()
check("he places his first card", m.placed == 1 and m.turn == 1)
Level(); f.again.scripts.OnClick(f.again); timers = {}
m.cost = { 9, 5 }
Level()
check("after the second one the cheaper hand wins, and the page says why", m.over == 2 and f.status.text == "You lose: still 5-5, and their hand cost less" and f.again.text == "Play again", f.status.text)

-- WHAT: Whole matches through the window, from both starting sides.
for first = 1, 2 do
	T.Current().over = 0
	m, f = StartWith(first)
	for _ = 1, 30 do
		if m.over then break end
		if m.tie then f.again.scripts.OnClick(f.again)
		elseif m.turn == 2 then RunTimers()
		elseif not m.over then
			local tile; for i = 1, 9 do if not m.board[i] then tile = i end end
			f.mine[1].scripts.OnClick(f.mine[1]); f.board[tile].scripts.OnClick(f.board[tile])
		end
	end
	local a, b = M.Score(m, 1), M.Score(m, 2)
	check("a whole match by clicks, side " .. first .. " first", m.over and #m.log == 9 + 10 * m.replays and a + b == 10 and #timers == 0 and f.scoreMine.text == "You " .. a
		and f.status.text:match(m.over == 1 and "^You win" or m.over == 2 and "^You lose" or "^A draw") and (a == b or m.over == (a > b and 1 or 2)) and f.again.shown, f.status.text)
end
f.again.scripts.OnClick(f.again)
check("Play again leads to the hand page, with the last hand", shown == "hand" and T.Current() == m and frames.hand.slots[5].card and not frames.hand.play.disabled)
frames.hand.play.scripts.OnClick(frames.hand.play)
check("and one click starts a new match", shown == "match" and T.Current() ~= m and not T.Current().over and #T.Current().log == 0)
timers = {}
m = T.Current(); m.turn = 1; f.mine[1].scripts.OnClick(f.mine[1]); f.board[1].scripts.OnClick(f.board[1])
ok, reason = T.Play(Mine(), T.Setup(pestle))
check("no new match over one in progress", not ok and reason:match("in progress") and T.Current() == m, reason)
f.giveUp.scripts.OnClick(f.giveUp); f.giveUp.scripts.OnClick(f.giveUp)
T.Play(Mine(), T.Setup(pestle))
local new, placed = T.Current(), T.Current().placed
new.turn = 1
RunTimers()
check("an answer meant for the old match doesn't touch the new one", new.placed == placed and new ~= m)
check("no errors were printed", #printed == 0, printed[1])

-- WHAT: From here on: combat, reloads, giving up and the results (#61).
local function Results() local r = db.setCards.results.pestle; return r.won .. "-" .. r.lost end
local function Copy(x) if type(x) ~= "table" then return x end; local c = {}; for k, v in pairs(x) do c[k] = Copy(v) end return c end
-- WHAT: A reload: the saved data goes to disk and back, the page's file is loaded anew, timers are gone.
local function Reload()
	db, frames.match, timers = Copy(db), nil, {}
	assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
	T = ns.CardTable
	ns.ShowPage("cards")
end
local function Continue() cards.going.scripts.OnClick(cards.going); m, f = T.Current(), frames.match end
local function PlaceFirst() local t; for i = 9, 1, -1 do if not m.board[i] then t = i end end; f.mine[1].scripts.OnClick(f.mine[1]); f.board[t].scripts.OnClick(f.board[t]) end
local function Look(x) local t = { x.turn, x.placed, x.zone.name }; for i = 1, 9 do local b = x.board[i]; t[#t + 1] = b and b.card.key .. b.owner .. table.concat(b.card.sides, ",") or "-" end return table.concat(t, " ") end

T.Current().over = 0
db.setCards.results = nil
m, f = StartWith(1)
check("while a match goes on it can be given up, not played again", f.giveUp.shown and f.giveUp.text == "Give up" and not f.again.shown)
PlaceFirst()
local combat = listening.PLAYER_REGEN_DISABLED
combat.scripts.OnEvent(combat, "PLAYER_REGEN_DISABLED")
check("combat closes the match", not open)
RunTimers()
check("his card doesn't land while the window is closed", m.placed == 1 and m.turn == 2 and not open and #timers == 0)
ns.ShowPage("cards")
check("afterwards the Cards tab continues it", cards.going.shown)
combat.scripts.OnEvent(combat, "PLAYER_REGEN_DISABLED")
check("combat leaves other pages open", open and shown == "cards")
Continue()
check("it is the same match, and he starts thinking again", shown == "match" and m.placed == 1 and m.turn == 2 and #timers == 1)
ns.ShowPage("match")
check("a redraw doesn't start a second turn", #timers == 1)
RunTimers()
check("then his card lands", m.placed == 2 and m.turn == 1)

-- WHAT: Reloads.
local before = Look(m)
Reload()
check("after a reload the Cards tab still continues it", cards.going.shown)
Continue()
check("the match is as it was, log included", Look(m) == before and f.log.text:match("^They placed") and f.status.text:match("^Your turn") and #timers == 0, f.log.text)
check("your cards keep edition and grade", m.hands[1][1].edition == "Silver" and m.hands[1][1].grade == 60)
ns.Album.GradeOf = function() return { grade = 99, edition = "Masterwork" } end
before = Look(m); Reload(); Continue()
check("a better edition since then doesn't change the match", Look(m) == before and m.hands[1][1].edition == "Silver")
ns.Album.GradeOf = function() return { grade = 60, edition = "Silver" } end
PlaceFirst()
Reload(); Continue()
check("a reload while he thinks: he moves after reopening", m.turn == 2 and #timers == 1)
RunTimers()
check("once", m.turn == 1 and m.placed == 4)
local npcs = ns.CardNpcs
ns.CardNpcs = nil
Reload()
check("without the opponents' file the save waits too", T.Current() == nil and db.setCards.match ~= nil and #printed == 0)
ns.CardNpcs = npcs
cat = nil
Reload()
check("while the sets are being built the save waits", T.Current() == nil and db.setCards.match ~= nil and #printed == 0)
cat = { sets = sets, mode = "looks" }
mineSets[1].collected = 4
ns.ShowPage("cards")
check("and is there when they are ready, also with fewer than five cards by now", cards.going.shown and T.Current().placed == 4)
mineSets[1].collected = 5

-- WHAT: 5-5 across a reload.
T.Current().over = 0
repeat
	T.Current().over = 0
	m, f = StartWith(1)
	while not m.over and not m.tie do if m.turn == 2 then RunTimers() else PlaceFirst() end end
until m.tie
Reload(); Continue()
check("a reload at 5-5 comes back to Play on, with a card shown", m.tie and f.again.shown and f.again.text == "Play on" and not f.giveUp.shown and f.whole.title.text and #printed == 0, printed[1])
f.again.scripts.OnClick(f.again)
Reload(); Continue()
check("and one after it to sudden death", m.replays == 1 and m.placed == 0 and not m.tie)

-- WHAT: Giving up.
m.turn = 1; timers = {}
db.setCards.results = { pestle = { won = 2, lost = "x" } }
f.giveUp.scripts.OnClick(f.giveUp)
check("Give up asks first", not m.over and f.giveUp.text == "Really give up?" and f.status.text == "Giving up counts as a loss", f.status.text)
ns.ShowPage("cards"); Continue()
check("leaving the page takes the question back", f.giveUp.text == "Give up")
f.giveUp.scripts.OnClick(f.giveUp); f.mine[1].scripts.OnClick(f.mine[1])
check("so does picking a card", f.giveUp.text == "Give up" and not m.over)
f.giveUp.scripts.OnClick(f.giveUp); f.giveUp.scripts.OnClick(f.giveUp)
check("a second click gives up: a loss, shown, damaged count mended", m.over == 2 and f.status.text == "You gave up" and Results() == "2-1" and f.log.text:match("^Against them: 2 won, 1 lost") and f.again.shown and not f.giveUp.shown, f.log.text)
f.giveUp.scripts.OnClick(f.giveUp); ns.ShowPage("match")
check("it counts once", Results() == "2-1")
Reload()
check("a finished match isn't saved, its result is", db.setCards.match == nil and T.Current() == nil and not cards.going.shown and Results() == "2-1")
ns.CardHand.Open(pestle)
check("the hand page shows wins and losses", frames.hand.record.text == "2 won, 1 lost", frames.hand.record.text)

-- WHAT: Results of matches played to the end.
db.setCards.results = nil
local want, setsBefore, given = { [0] = 0, 0, 0 }, #(T.MyCards()), true
for _ = 1, 12 do
	m, f = StartWith(1)
	while not m.over do if m.tie then f.again.scripts.OnClick(f.again) elseif m.turn == 2 then RunTimers() else PlaceFirst() end end
	want[m.over] = want[m.over] + 1
	-- WHAT: The cards by now are the sets' cards and, after a win only, his. WHY: No win may ever give a set card.
	local cardsNow, sets = T.MyCards(), 0
	for _, c in ipairs(cardsNow) do if c.set then sets = sets + 1; if not ns.People.GivesCard(c.set) then given = false end end end
	if sets ~= setsBefore or #cardsNow - sets ~= (m.over == 1 and 1 or 0) or (m.prize ~= nil) ~= (m.over == 1) then given = false end
end
check("a win gives his card and never a set card; a loss or draw gives nothing", given)
check("every match played counts as won or lost, a draw as neither", Results() == want[1] .. "-" .. want[2] and want[1] + want[2] > 0, Results())

-- WHAT: A hard opponent on a slow computer (#59): each look at the clock is 1 ms later, and every card tried is counted.
local ms, tried = 0, 0
local preview = M.Preview
M.Preview = function(...) tried = tried + 1; return preview(...) end
debugprofilestop = function() ms = ms + 1; return ms end
pestle.hard = true
local function HisTurn() m, f = StartWith(1); tried = 0; PlaceFirst() end
local function MyKeys() local k = {}; for _, c in ipairs((T.MyCards())) do if c.set then k[#k + 1] = c.set.key end end; table.sort(k); return table.concat(k, " ") end
local mineBefore = MyKeys()
HisTurn()
check("a hard search doesn't end in its first frame", m.turn == 2 and #timers == 2 and tried > 0 and tried <= 16 * (T.THINK_MS + 1), tried)
RunTimers()
check("after the pause it still thinks, and no card has landed", m.placed == 1 and f.status.text == "William Pestle is thinking..." and #timers == 1 and timers[1][1] == 0)
-- WHAT: At least one more frame. WHY: With 8 empty tiles and five cards even the shortest search tries 151 cards, and the two
--       frames so far tried 128; how many more it takes depends on the cards.
local turns, most = 0, 0
while m.turn == 2 and turns < 1000 do local t = tried; RunTimers(); turns = turns + 1; most = math.max(most, tried - t) end
check("then one card lands, after short frames only", m.placed == 2 and #timers == 0 and turns >= 1 and most <= 16 * (T.THINK_MS + 1), turns .. " frames, " .. most .. " tries")

-- WHAT: The search stops when the match is closed, left, given up or replaced. Each way: closed halfway, then all timers run.
for name, stop in pairs({
	["closed by combat"] = function() combat.scripts.OnEvent(combat, "PLAYER_REGEN_DISABLED") end,
	["another page"] = function() ns.ShowPage("cards") end,
	["given up"] = function() f.giveUp.scripts.OnClick(f.giveUp); f.giveUp.scripts.OnClick(f.giveUp) end,
}) do
	T.Current().over = 0
	HisTurn()
	RunTimers()
	stop()
	local t, placed = tried, m.placed
	for _ = 1, 5 do RunTimers() end
	check("the search stops: " .. name, t > 0 and tried == t and m.placed == placed and #timers == 0, tried - t)
	if not m.over then
		ns.ShowPage("cards"); Continue()
		for _ = 1, 1000 do if m.turn == 1 then break end; RunTimers() end
		check("and starts again when the match is reopened: " .. name, m.placed == placed + 1 and #timers == 0)
	end
end

-- WHAT: A whole match against him, spread over frames.
T.Current().over = 0
m, f = StartWith(2)
for _ = 1, 5000 do
	if m.over then break end
	if m.tie then f.again.scripts.OnClick(f.again) elseif m.turn == 2 then RunTimers() else PlaceFirst() end
end
check("a whole match against a hard opponent ends", m.over and #m.log == 9 + 10 * m.replays and #timers == 0)
check("his hands never gave the player a card", MyKeys() == mineBefore)

-- WHAT: Winning his card (#63). The last move is set up: side 1 owns all but one tile, so it wins; side 2 loses that way.
local function EndWith(winner)
	if T.Current() then T.Current().over = 0 end
	m, f = StartWith(1)
	local c = { key = "end", sides = { 1, 1, 1, 1 }, up = {}, cost = 1, set = mineSets[1], edition = "Bronze" }
	m.zone, m.tiles = M.ZONES[1], {}
	m.board[9] = nil
	for i = 1, 8 do m.board[i] = { card = c, owner = winner } end
	m.hands, m.placed, m.turn = { { c }, { c } }, 8, 1
end
local function LastMove() f.mine[1].scripts.OnClick(f.mine[1]); f.board[9].scripts.OnEnter(f.board[9]); f.board[9].scripts.OnClick(f.board[9]) end
local function Has() for _, c in ipairs((T.MyCards())) do if c.key == "npc:pestle" then return true end end return false end
check("his own card is in his hand", (function() EndWith(2); return ns.CardMatch.Save(m).hands[2][1].key == "npc:pestle" end)())
LastMove()
check("a loss gives no card", m.over == 2 and not m.prize and not Has())
EndWith(1); LastMove()
check("the first win gives his card and shows it whole, with the mouse still on the board", m.over == 1 and Has() and f.whole.title.text == "William Pestle" and f.whole.rule.text == "Candlelight" and f.explain.text:match("^You won William Pestle's card!"), f.explain.text)
f.board[1].scripts.OnEnter(f.board[1])
check("other cards can still be looked at", f.whole.title.text ~= "William Pestle")
f.board[1].scripts.OnLeave(f.board[1])
check("and then his is back", f.whole.title.text == "William Pestle")
check("it is saved for the account by id", db.setCards.won.pestle == true)
Reload()
check("and there after a reload", Has())
-- WHAT: The second win: StartWith forgets the card, so it is put back before the last move.
EndWith(1); db.setCards.won = { pestle = true }; LastMove()
check("a second win gives nothing new", m.over == 1 and not m.prize and Has() and not (f.explain.text or ""):match("You won"), f.explain.text)

-- WHAT: Playing with it, also across a reload; both sides may have one.
repeat
	T.Current().over = 0; timers = {}
	ns.CardHand.Open(pestle)
	local h = frames.hand
	h.clear.scripts.OnClick(h.clear)
	for i = 1, 5 do h.pool[i].scripts.OnClick(h.pool[i]) end
	h.play.scripts.OnClick(h.play)
	m, f = T.Current(), frames.match
until m.turn == 1 and not m.over
check("a hand with it can be played", m.hands[1][1].key == "npc:pestle" and m.hands[2][1].key == "npc:pestle")
m.tiles = { [1] = 2, [5] = 4, [9] = 2 }; m.start = { m.start[1], m.start[2], first = m.first }
PlaceFirst(); RunTimers()
before = Look(m); Reload(); Continue()
check("a match with it is the same after a reload", Look(m) == before and m.board[1].card.char == "pestle" and #printed == 0, printed[1])
f.board[1].scripts.OnEnter(f.board[1])
check("the marked tile under it changes nothing", f.whole.title.text == "William Pestle" and not f.explain.text:match("tile"), f.explain.text)

-- WHAT: A bug in the search: one chat line, and the page can be opened again.
-- WHAT: Broken only once the match has started. WHY: StartWith may start several, and he moves in some.
m, f = StartWith(1)
printed = {}
local move = ns.CardOpponent.Move
ns.CardOpponent.Move = function() error("broken") end
PlaceFirst(); RunTimers()
check("an error in the search is printed once", #printed == 1 and printed[1]:match("broken") and m.turn == 2, printed[1])
ns.CardOpponent.Move = move
ns.ShowPage("cards"); Continue()
for _ = 1, 1000 do if m.turn == 1 then break end; RunTimers() end
check("and reopening the match tries again", m.placed == 2)
m.over = 0
M.Preview, debugprofilestop, pestle.hard, printed = preview, nil, false, {}

-- WHAT: Damaged saves in the saved data.
for name, spoil in pairs({ ["text"] = function() return "x" end, ["unknown opponent"] = function(d) d.foe = "nobody" return d end, ["unknown edition"] = function(d) d.hands[1][1].edition = "Paper" return d end,
	["a set that is gone"] = function(d) d.hands[2][1].key = "stem:Gone:1:1" return d end, ["a move that isn't allowed"] = function(d) d.moves = { { 1, 5 }, { 1, 5 } } return d end }) do
	StartWith(1)
	local results = Results()
	db.setCards.match = spoil(db.setCards.match)
	printed = {}
	Reload()
	check("damaged save (" .. name .. ") is dropped, one line, no loss", T.Current() == nil and db.setCards.match == nil and #printed == 1 and printed[1]:match("dropped") and Results() == results
		and not cards.going.shown, printed[1])
end

-- WHAT: On Retail the file adds nothing.
local page
local retail = Test.Namespace { RegisterPage = function(p) page = p end }
retail.Game.IsRetail = function() return true end
assert(loadfile(ADDON_FILE))("CollectorsCodex", retail)
check("Retail: no match page", page == nil and retail.CardTable == nil)
Test.Done()
