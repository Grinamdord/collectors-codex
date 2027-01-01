-- Collector's Codex: enemies that drop their card (PRD-004 #64), and the window that shows a new card.
-- WHAT: Notices that a listed enemy was defeated, saves its character card the first time, and shows the card in a small
--       window of its own. The card of a set finished just now is shown there too (#74; Toast.lua notices those).
-- WHY:  The card can't be an item in the loot window. The combat log is forbidden in 12.x, so a defeat is noticed by the
--       game's kill message and by looting the body (ADR-037); either one is enough.
local _, ns = ...

-- WHAT: Nothing here on Retail. WHY: No card game there.
if ns.Game.IsRetail() then return end

local Drop = {}
ns.CardDrop = Drop

-- ---------------------------------------------------------------------------------------------
-- The window
-- ---------------------------------------------------------------------------------------------

-- WHAT: The card's width, the space around it, and the room above it for the two lines of text.
local CARD_W, EDGE, HEAD = 300, 14, 58

local window
local waiting = {} -- WHAT: Cards to show as { card, title, text }, oldest first.
-- WHY:  One can come during a fight, or while another is on show.

-- WHAT: Builds the window (once): two lines, the whole card and the game's own X.
-- WHY:  Without a name it adds no global. It takes the mouse, so a click on the card doesn't hit the world behind it.
local function Build()
	local w = CreateFrame("Frame", nil, UIParent)
	w:SetFrameStrata("HIGH")
	w:EnableMouse(true)
	w:Hide()
	w.back = w:CreateTexture(nil, "BACKGROUND")
	w.back:SetAllPoints()
	w.back:SetColorTexture(0.08, 0.07, 0.06, 0.95)
	ns.UI.Paint(ns.UI.Border(w), ns.C.GOLD)
	w.title = w:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	w.title:SetPoint("TOP", w, "TOP", 0, -12)
	-- WHAT: One line, cut off where it would reach the X. WHY: A set's name can be long.
	w.title:SetWidth(CARD_W - 20)
	w.title:SetWordWrap(false)
	w.text = w:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	w.text:SetPoint("TOP", w, "TOP", 0, -36)
	w.card = ns.Cards.New(w, CARD_W)
	w.card:SetPoint("TOPLEFT", w, "TOPLEFT", EDGE, -HEAD)
	-- WHAT: The card is as high as its design (880 for a width of 630).
	w:SetSize(CARD_W + 2 * EDGE, HEAD + CARD_W * 880 / 630 + EDGE)
	w.close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
	w.close:SetSize(24, 24)
	w.close:SetPoint("TOPRIGHT", 0, 0)
	w.close:SetScript("OnClick", function() w:Hide(); Drop.Next() end)
	return w
end

-- WHAT: Puts the window left of the set-progress popup while that is open, else in the middle of the screen.
-- WHY:  Both would be in the middle, one over the other, and a finished set opens both (#74). Toast.lua calls this too, as
--       the popup can open while a card is on show.
function Drop.Place()
	if not window then return end
	local popup = ns.Toast and ns.Toast.Shown()
	window:ClearAllPoints()
	if popup then window:SetPoint("TOPRIGHT", popup, "TOPLEFT", -10, 0)
	else window:SetPoint("CENTER", UIParent, "CENTER", 0, 60) end
end

-- WHAT: Shows one card with the two lines above it.
local function Show(card, title, text)
	window = window or Build()
	Drop.Place()
	window.title:SetText(title)
	window.text:SetText(text)
	ns.Cards.Fill(window.card, card)
	window:Show()
end

-- WHAT: Shows the next waiting card, unless one is on show or the player is fighting. With the card messages off the
--       waiting cards are let go. An open Cards tab is drawn again, so the new card is there.
-- WHY:  The window covers the middle of the screen, and nothing may do that in a fight. The card itself is saved already.
function Drop.Next()
	if #waiting == 0 or ns.InCombat() or (window and window:IsShown()) then return end
	local new = table.remove(waiting, 1)
	if ns.CurrentPage and ns.CurrentPage() == "cards" then ns.RefreshOpenPage() end
	if not ns.Cards.MessagesOn() then waiting = {}; return end
	Show(new.card, new.title, new.text)
end

-- WHAT: The card a set gives, with its edition; `mode` is the Album's counting mode.
-- WHY:  The same card as on the Cards tab.
local function SetCard(s, mode)
	local g = ns.Album.GradeOf(s, mode)
	return ns.Cards.Of(s, g and g.edition, g and g.grade)
end

-- WHAT: A set was finished just now and gives a card: shows it, after any card already waiting.
-- WHY:  #74: a new card gets a proper reveal, like an enemy's. Toast.lua decides which sets, and tells each one once.
function Drop.FromSet(s, mode)
	waiting[#waiting + 1] = { card = SetCard(s, mode), title = "You finished " .. s.name .. "!",
		text = "It gave you this card. It's on the Cards tab." }
	Drop.Next()
end

-- WHAT: "/codex testcard set": the window with the card of the set closest to giving one. Nothing is saved.
-- WHY:  Its look can be checked without finishing a set.
function Drop.PreviewSet()
	local cat, why = ns.Album.Data(true)
	if not cat then ns.Print(why); return end
	local s = ns.Cards.Closest(cat.sets, 1)[1]
	if not s then ns.Print("no unfinished set that gives a card."); return end
	Show(SetCard(s, cat.mode), "You finished " .. s.name .. "!", "Only a sample: this set isn't finished yet.")
end

-- WHAT: "/codex testcard": the window with the first enemy's card. Nothing is saved.
-- WHY:  Its look can be checked without a defeat, which gives the card only once.
function Drop.Preview()
	for _, e in ipairs(ns.CardNpcs.LIST) do
		if e.enemy then return Show(ns.CardOpponent.Own(e), "You defeated " .. e.name .. "!", "Only a sample: no card was won.") end
	end
end

-- ---------------------------------------------------------------------------------------------
-- Noticing a defeat
-- ---------------------------------------------------------------------------------------------

-- WHAT: The creature with this ID was defeated: a listed enemy gives its card the first time; anything else does nothing.
-- WHY:  The hidden-value check comes first, as nothing else may touch such a value.
function Drop.Defeated(guid)
	if ns.IsSecret(guid) then return end
	local card = ns.CardNpcs.Defeat(ns.Luck.NpcOf(guid))
	if not card then return end
	waiting[#waiting + 1] = { card = card, title = "You defeated " .. ns.Cards.Title(card) .. "!",
		text = "You won this card. It's on the Cards tab." }
	Drop.Next()
end

-- WHAT: True when the creature with this ID is the player's target and still alive.
-- WHY:  A rogue's Pick Pocket also opens a loot window, on a living enemy. That is no defeat.
local function Alive(guid)
	local target = UnitGUID and UnitGUID("target")
	if ns.IsSecret(target) or target ~= guid or not UnitIsDead then return false end
	local dead = UnitIsDead("target")
	return not ns.IsSecret(dead) and not dead
end

-- WHAT: Every body the open loot window's items come from. The game lists them per item as creature, amount, creature ...
-- WHY:  One window can hold the loot of several bodies.
local function Looted()
	if not (GetNumLootItems and GetLootSourceInfo) then return end
	for slot = 1, GetNumLootItems() do
		local from = { GetLootSourceInfo(slot) }
		for i = 1, #from, 2 do
			if not ns.IsSecret(from[i]) and not Alive(from[i]) then Drop.Defeated(from[i]) end
		end
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("LOOT_READY")
-- WHAT: In pcall. WHY: Registering a message the game doesn't have is an error; looting still works without it.
pcall(events.RegisterEvent, events, "PARTY_KILL")
-- WHAT: PARTY_KILL names who made the kill and who was killed. ns.Safe turns an error into one chat line.
events:SetScript("OnEvent", function(_, event, _, killed)
	if event == "PARTY_KILL" then ns.Safe("card drop", Drop.Defeated, killed)
	elseif event == "LOOT_READY" then ns.Safe("card drop", Looted)
	else ns.Safe("card drop", Drop.Next) end
end)
