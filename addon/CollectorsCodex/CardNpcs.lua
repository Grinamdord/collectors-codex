-- Collector's Codex: the NPCs who play cards, know who does, or drop their card (PRD-004 #62, #63, #64).
-- WHAT: One list of NPCs, with the opponents' character cards; asking the targeted one (/codex ask, or the button on the Cards tab); which opponents were found,
--       which hints were given and which character cards were won; and the Opponents view of the Cards tab.
-- WHY:  PRD-004: opponents are found by exploring. An NPC is known by its number, so this works in every language. Adding
--       one takes one entry here (story 54).
local _, ns = ...

-- WHAT: Nothing here on Retail. WHY: No card game there, and the NPCs are Forever's.
if ns.Game.IsRetail() then return end

local Npcs = {}
ns.CardNpcs = Npcs

-- WHAT: The list. Everyone has `npc` (the number in the game's own ID), `name`, `zone`, `place`, `side` ("Alliance", "Horde"
--       or "Both") and `say`, the answer in character. Then either
--       - a player of cards: `id` (results and finds are saved under it, so never change it), `budget` for a hand, `armor`
--         (favourite type), `tries` (hands tried before the best is taken) and `hard` (looks at replies);
--         and `card`, the character card for beating them: `cost`, `sides`, `ability` (CardRules.ABILITIES), `line` and `art`,
--         the painting's file name (media/cards/<art>.jpg);
--       - an `enemy`: `id` and `card` as above and no `say`, as enemies aren't asked. Its first defeat gives the card
--         (CardDrop.lua); or
--       - someone with a `hint`, and `leads`, the id of the one it is about.
--       A player's zone must be one of CardMatch.ZONES: the match is played there.
-- WHY:  The numbers are from ATT's Forever data: the first three give quests in Goldshire, 448 is the target of quest 176. PRD-004: five points means five cards of level 1-10 sets,
--       so a new player's cards can beat William Pestle.
Npcs.LIST = {
	{ npc = 253, name = "William Pestle", zone = "Elwynn Forest", place = "Goldshire", side = "Alliance",
		say = "Mind the candles. Cards first, wax later.", id = "pestle", budget = 5, armor = 1, tries = 1, hard = false,
		card = { cost = 1, sides = { 4, 4, 4, 4 }, ability = "candlelight", art = "william-pestle", line = "Never cheats. The candles just flicker a lot." } },
	{ npc = 240, name = "Marshal Dughan", zone = "Elwynn Forest", place = "Goldshire", side = "Alliance",
		say = "No, I have kobolds in my mine.", hint = "Follow the smell of candle wax at the inn. That one always has a deck out.", leads = "pestle" },
	{ npc = 295, name = "Innkeeper Farley", zone = "Elwynn Forest", place = "Goldshire", side = "Alliance",
		say = "I pour drinks. I don't play.", hint = "A deck was stolen from my bar last week. The tracks went south-west, and they were gnoll tracks.", leads = "hogger" },
	{ npc = 448, name = "Hogger", zone = "Elwynn Forest", place = "South-west", side = "Both", id = "hogger", enemy = true,
		card = { cost = 1, sides = { 5, 3, 5, 3 }, ability = "rampage", art = "hogger", line = "Grrr! Hogger flip! Hogger flip EVERYTHING!" } },
}

-- WHAT: The entries by NPC number, the players of cards added to the opponents, and everybody with a card to the owners.
-- WHY:  CardOpponent.lua loads before this file, so without this one (no full restart yet) there are just no opponents.
local byNumber = {}
for _, e in ipairs(Npcs.LIST) do
	byNumber[e.npc] = e
	if e.budget then table.insert(ns.CardOpponent.LIST, e) end
	if e.card then table.insert(ns.CardOpponent.OWNERS, e) end
end

-- WHAT: What everybody else says. WHY: PRD story 38: asking always gets an answer. A few, so that a town isn't one voice.
local NO = { "No.", "Cards? Not me.", "I don't play.", "Not today." }

-- ---------------------------------------------------------------------------------------------
-- What is remembered
-- ---------------------------------------------------------------------------------------------

-- WHAT: The saved table `key` ("found" and "won" by opponent id, "hints" by NPC number), made when missing or damaged.
-- WHY:  In the card game's part of the account's data, so all alts share it (PRD story 50).
local function Saved(key)
	local s = ns.Cards.Settings()
	if type(s[key]) ~= "table" then s[key] = {} end
	return s[key]
end

-- WHAT: The opponents found so far, and the NPCs whose hints were heard, both in the list's order.
-- WHY:  Taken from the list, so an unknown name in the saved data shows nothing.
function Npcs.Found()
	local out, found = {}, Saved("found")
	for _, e in ipairs(Npcs.LIST) do if e.budget and found[e.id] then out[#out + 1] = e end end
	return out
end
function Npcs.Hints()
	local out, heard = {}, Saved("hints")
	for _, e in ipairs(Npcs.LIST) do if e.hint and heard[e.npc] then out[#out + 1] = e end end
	return out
end

-- WHAT: The character cards the account has won, as cards, in the list's order.
function Npcs.Won()
	local out, won = {}, Saved("won")
	for _, e in ipairs(Npcs.LIST) do if e.card and won[e.id] then out[#out + 1] = ns.CardOpponent.Own(e) end end
	return out
end

-- WHAT: Gives the player the card of `foe`, who was just beaten at cards or, an enemy, defeated. Returns the card, or nil when they had it already.
-- WHY:  The only thing a win ever gives (PRD-004): never a set card. Only the opponent's id is saved.
function Npcs.Win(foe)
	local won = Saved("won")
	if not foe.card or won[foe.id] then return nil end
	won[foe.id] = true
	return ns.CardOpponent.Own(foe)
end

-- WHAT: The NPC with that number (nil for none) was defeated. Returns the card it gives, or nil: not a listed enemy, or
--       the player had the card already. WHY: Defeating someone who plays cards must not give their card.
function Npcs.Defeat(npc)
	local e = npc and byNumber[npc]
	return e and e.enemy and Npcs.Win(e) or nil
end

-- ---------------------------------------------------------------------------------------------
-- Asking
-- ---------------------------------------------------------------------------------------------

-- WHAT: What a game function says about the target, or nil when it's missing, fails or gives a hidden value.
-- WHY:  12.x can hide what the player's target is; such a value must not even be compared.
local function Tell(fn, ...)
	if not fn then return nil end
	local ok, value = pcall(fn, ...)
	if not ok or ns.IsSecret(value) then return nil end
	return value
end

-- WHAT: The answer of the player's target: what it is ("plays", "hint", "no", or "none" when nobody could be asked), the
--       line to show, and the entry of an NPC in the list. Changes nothing.
-- WHY:  The number comes from the target's ID. The hidden-value check comes first, as nothing else may touch such a value.
function Npcs.Answer()
	if ns.InCombat() then return "none", "you're in a fight. Ask when it's over." end
	local guid = UnitGUID and UnitGUID("target")
	if ns.IsSecret(guid) then return "none", "the game hides who your target is here, so I can't tell if they play cards." end
	if not guid then return "none", "target an NPC first, then ask if they play cards." end
	local npc = ns.Luck.NpcOf(guid)
	if not npc then return "none", "only NPCs can be asked. Target one and try again." end
	local e = byNumber[npc]
	-- WHAT: The game's own name for the target. WHY: Only to show; on another language's client it is the one the player sees.
	local name = Tell(UnitName, "target") or (e and e.name) or "They"
	-- WHAT: An enemy always says no. WHY: PRD-004: enemies aren't asked. Neutral ones may be, though they can be attacked.
	if (e and e.enemy) or Tell(UnitIsEnemy, "player", "target") then return "no", name .. " would rather fight than play cards." end
	if not e then return "no", name .. ': "' .. NO[npc % #NO + 1] .. '"' end
	if e.budget then return "plays", name .. ': "' .. e.say .. '"', e end
	return "hint", name .. ': "' .. e.say .. " " .. e.hint .. '"', e
end

-- WHAT: Why no match can be started now, or nil when one can. WHY: Told when asking and on the Opponents view (story 51).
function Npcs.CantPlay()
	if ns.Cards.MatchGoing() then return "Finish the match you're in first: click Continue on the Cards tab." end
	local cards, _, why = ns.CardTable.MyCards()
	if why then return why end
	local short = ns.CardMatch.Missing(cards)
	if short > 0 then
		return "You need " .. short .. " more card" .. (short == 1 and "" or "s") .. " to play. Every finished set of " .. ns.People.MIN_ITEMS .. " or more items gives one."
	end
end

-- WHAT: Asks the target and shows the answer in the chat. A player of cards is remembered and the hand page opens, unless no
--       match can be started now; then it says why. A hint is remembered.
function Npcs.Ask()
	local kind, line, e = Npcs.Answer()
	ns.Print(line)
	Npcs.last = line -- WHAT: Also shown on the Opponents view. WHY: Its button is clicked there, and the chat may be hidden.
	if kind == "hint" then Saved("hints")[e.npc] = true end
	if kind == "plays" then
		local found = Saved("found")
		if not found[e.id] then ns.Print("you found an opponent! From now on you can also play them from the Cards tab.") end
		found[e.id] = true
		local why = Npcs.CantPlay()
		if not why then ns.CardHand.Open(e); return end
		ns.Print(why)
	end
	if ns.CurrentPage() == "cards" then ns.RefreshOpenPage() end
end

-- ---------------------------------------------------------------------------------------------
-- The Opponents view of the Cards tab
-- ---------------------------------------------------------------------------------------------

-- WHAT: The two columns' places and widths, their top, and the height of an opponent's row and a hint's.
local LEFT_W, RIGHT_X, RIGHT_W, TOP, ROW_H, HINT_H = 432, 470, 306, 92, 52, 66

-- WHAT: A line of text, left-aligned, at (x, y) below the top left corner of `parent`.
local function Line(parent, font, x, y, width)
	local t = parent:CreateFontString(nil, "OVERLAY", font)
	t:SetPoint("TOPLEFT", x, -y)
	t:SetWidth(width)
	t:SetJustifyH("LEFT")
	return t
end

-- WHAT: A column that scrolls: a heading, a text for when it is empty, and rows made when needed.
local function Column(panel, x, width, heading, empty)
	local c = { rows = {} }
	c.heading = Line(panel, "GameFontNormalLarge", x, TOP - 24, width)
	c.heading:SetText(heading)
	c.empty = Line(panel, "GameFontHighlight", x, TOP + 4, width)
	c.empty:SetText(empty)
	c.scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
	c.scroll:SetPoint("TOPLEFT", x, -TOP)
	c.scroll:SetPoint("BOTTOMLEFT", x, 0)
	c.scroll:SetWidth(width)
	c.content = CreateFrame("Frame", nil, c.scroll)
	c.content:SetSize(width, 1)
	c.scroll:SetScrollChild(c.content)
	return c
end

-- WHAT: Shows `list` in a column: makes missing rows with new(content, y), fills each with fill(row, entry), hides the rest.
local function FillColumn(c, list, height, new, fill)
	c.empty:SetShown(#list == 0)
	c.scroll:SetShown(#list > 0)
	c.content:SetHeight(math.max(1, #list * height))
	for i = 1, math.max(#list, #c.rows) do
		c.rows[i] = c.rows[i] or new(c.content, (i - 1) * height)
		c.rows[i]:SetShown(list[i] ~= nil)
		if list[i] then fill(c.rows[i], list[i]) end
	end
end

-- WHAT: An opponent's row: name, where they are and how they play, wins and losses, and the Play button.
local function NewOpponent(content, y)
	local r = CreateFrame("Frame", nil, content)
	r:SetPoint("TOPLEFT", 0, -y)
	r:SetSize(LEFT_W, ROW_H - 4)
	r.back = r:CreateTexture(nil, "BACKGROUND")
	r.back:SetAllPoints()
	r.back:SetColorTexture(0.16, 0.15, 0.13, 1)
	r.name = Line(r, "GameFontNormal", 8, 7, 200)
	r.record = Line(r, "GameFontHighlight", 210, 7, 120)
	r.style = Line(r, "GameFontHighlightSmall", 8, 27, 330)
	r.play = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
	r.play:SetSize(76, 22)
	r.play:SetPoint("TOPRIGHT", -8, -13)
	r.play:SetText("Play")
	r.play:SetScript("OnClick", function() ns.CardHand.Open(r.foe) end)
	return r
end

-- WHAT: A hint's row: the hint, and who gave it.
local function NewHint(content, y)
	local r = CreateFrame("Frame", nil, content)
	r:SetPoint("TOPLEFT", 0, -y)
	r:SetSize(RIGHT_W, HINT_H - 4)
	r.text = Line(r, "GameFontHighlight", 0, 4, RIGHT_W)
	r.from = Line(r, "GameFontNormalSmall", 0, 42, RIGHT_W)
	return r
end

-- WHAT: Builds the view on the Cards tab's page `frame` (once).
function Npcs.Build(frame)
	local panel = CreateFrame("Frame", nil, frame)
	panel:SetPoint("TOPLEFT", 4, 0)
	panel:SetPoint("BOTTOMRIGHT", 0, 0)
	panel.answer = Line(panel, "GameFontHighlight", 0, 32, 780)
	-- WHAT: The empty texts tell how to go on. WHY: PRD story 40: nothing may tell how many there are or where.
	panel.found = Column(panel, 0, LEFT_W, "Opponents you have found", "Nobody yet. Some people in the world play cards. Target an NPC and click \"Ask your target\", or type /codex ask.")
	panel.hints = Column(panel, RIGHT_X, RIGHT_W, "Hints you were given", "None yet. Some who don't play know someone who does.")
	return panel
end

-- WHAT: Fills the view. The line on top is why no match can be started, else the last answer.
function Npcs.Refresh(panel)
	local why, found = Npcs.CantPlay(), Npcs.Found()
	local lines = { Npcs.last }
	if why and #found > 0 then lines[#lines + 1] = why end
	panel.answer:SetText(table.concat(lines, "\n"))
	FillColumn(panel.found, found, ROW_H, NewOpponent, function(r, e)
		r.foe = e
		r.name:SetText(e.name)
		r.record:SetText(ns.CardTable.RecordText(e))
		r.style:SetText(e.place .. ns.C.DOT .. e.zone .. ns.C.DOT .. ns.SetCatalogue.ARMOR[e.armor] .. ns.C.DOT .. e.budget .. " points" .. (e.hard and ns.C.DOT .. "thinks ahead" or ""))
		r.play:SetEnabled(not why)
	end)
	FillColumn(panel.hints, Npcs.Hints(), HINT_H, NewHint, function(r, e)
		-- WHAT: Marked once the one it's about is found, or, an enemy, has given its card. WHY: The player sees which trails are still open.
		r.text:SetText('"' .. e.hint .. '"')
		r.from:SetText(e.name .. ", " .. e.place .. (Saved("found")[e.leads] and ns.C.DOT .. "found" or Saved("won")[e.leads] and ns.C.DOT .. "defeated" or ""))
	end)
end
