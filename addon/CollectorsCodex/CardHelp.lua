-- Collector's Codex: the card game's rules page (PRD-004 #58, #63).
-- WHAT: One page of text: the game, sudden death, marked tiles, the armour types, character cards and the zones. A page without a tab, opened
--       from the Cards tab, the hand page and a match; "Back" returns to whichever it was.
-- WHY:  PRD-004 story 31: look something up in the middle of a match without losing it.
local _, ns = ...

-- WHAT: Nothing here on Retail. WHY: No card game there.
if ns.Game.IsRetail() then return end

local Help = { back = "cards" }
ns.CardHelp = Help

-- WHAT: The page's texts: two columns of { title, text } sections. The right one is nearly full: a new section goes left.
-- WHY:  Numbers, armour rules and zone rules are read from the rules themselves, so the page can't disagree with the game.
function Help.Columns()
	local M, R, armors, zones = ns.CardMatch, ns.CardRules, {}, {}
	for i, t in ipairs(R.TRAITS) do armors[i] = ns.SetCatalogue.ARMOR[i] .. ", " .. t[1] .. ": " .. t[2] end
	-- WHAT: Zones with the same rule share a line: "The Barrens (Mail), Dun Morogh (Mail): Corner tiles give +1 on every side."
	-- WHY:  One line each no longer fits the page.
	local at = {}
	for _, z in ipairs(M.ZONES) do
		if not at[z.text] then at[z.text] = #zones + 1; zones[#zones + 1] = { text = z.text } end
		table.insert(zones[at[z.text]], z.name .. " (" .. ns.SetCatalogue.ARMOR[z.armor] .. ")")
	end
	for i, z in ipairs(zones) do zones[i] = table.concat(z, ", ") .. ": " .. z.text end
	return {
		{
			{ "Your hand", "Five cards worth " .. ns.CardOpponent.BUDGET .. " points or less. A card costs 1 point for every 10 levels of its set. A better grade adds +1 to one side (Silver), "
				.. "two sides (Gold) or every side (Masterwork) and costs nothing extra." },
			{ "A turn", "Place a card on an empty tile. Where it touches an enemy card, the two touching numbers are compared. If yours is higher, that card flips to your side." },
			{ "Winning", "When all nine tiles are full, whoever owns more cards wins. The one card left in hand counts too." },
			{ "Sudden death", "At 5-5 the board is cleared and both sides play again with the cards they own at that moment. The other side starts. "
				.. "If it is still 5-5 after " .. M.REPLAYS .. " of these, the hand that cost less at the start wins." },
			{ "Colours", "Gold numbers are raised by the board now, red ones are lowered. A gold edge shows a card that would flip, a white edge one that would hold." },
			{ "Character cards", "Beat an opponent and you win their own card, once. Some enemies in the world drop theirs the first time you defeat them. Each has an ability in place of an armour rule, and marked tiles don't change it. A hand has room for one." },
		},
		{
			{ "Armour types", table.concat(armors, "\n") },
			{ "Marked tiles", "Three tiles carry an armour type. Cards of that type get +1 on every side there, others -1." },
			{ "Zones", "Each match is played in a zone. Two of its marked tiles have the armour type in brackets.\n" .. table.concat(zones, "\n") },
		},
	}
end

-- WHAT: Opens the page; `from` is the page "Back" leads to.
function Help.Open(from)
	Help.back = from
	ns.ShowPage("cardrules")
end

-- WHAT: The columns' width and the space between them. WHY: Together they fill the page's 800 width.
local WIDTH, BETWEEN = 380, 24

-- WHAT: Builds the page's texts and the button (once). Each text hangs under the one before it.
-- WHY:  The game wraps the lines, so a section's height isn't known here.
local function Build(frame)
	frame.sections = {}
	for c, column in ipairs(Help.Columns()) do
		local above
		for _, section in ipairs(column) do
			local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			if above then title:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -12)
			else title:SetPoint("TOPLEFT", 4 + (c - 1) * (WIDTH + BETWEEN), -36) end
			title:SetText(section[1])
			local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
			text:SetWidth(WIDTH)
			text:SetJustifyH("LEFT")
			text:SetSpacing(2)
			text:SetText(section[2])
			frame.sections[#frame.sections + 1] = { title = title, text = text }
			above = text
		end
	end
	frame.back = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.back:SetSize(118, 22)
	frame.back:SetPoint("TOPLEFT", 4, 0)
	frame.back:SetScript("OnClick", function() ns.ShowPage(Help.back) end)
end

-- WHAT: Names the way back. WHY: The page can be opened from three places.
local BACK = { match = "Back to match", hand = "Back to your hand", cards = "Back to cards" }
local function Refresh(frame) frame.back:SetText(BACK[Help.back]) end

ns.RegisterPage({ id = "cardrules", title = "Card rules", noTab = true, Build = Build, Refresh = Refresh })
