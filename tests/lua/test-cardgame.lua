-- Tests for the release of the card game (PRD-004 #66), with every file the .toc loads: the messages about cards are all
-- there, all gone with the one setting, and Retail has no trace of the game.
-- Usage: node tests/lua/run.js test-cardgame.lua addon/CollectorsCodex/Cards.lua
-- WHAT: Each client has its own globals and saved data, as in test-twoplayers.lua. Only the game is a stand-in.
-- WHY:  The single files have their own tests; this one finds a message or page that some file adds without asking.
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

local ITEMS = 5 -- WHAT: Pieces in the one set. WHY: The fewest that give a card.

-- WHAT: A new client of the game with this version text, logged in, with all but the last piece of a set. `said` holds every
--       chat line and every text put on a frame.
local function Client(version, number, quiet)
	local c = { frames = {}, timers = {}, said = {}, looks = {} }
	for id = 1, ITEMS - 1 do c.looks[id] = true end
	local g = setmetatable({}, { __index = _G })
	g._G = g
	g.loadfile = function(path) return loadfile(path, "t", g) end
	-- WHAT: A frame that reports its texts, also those of its parts.
	local function Frame()
		local f, real = { events = {}, shown = true }, Test.Frame()
		c.frames[#c.frames + 1] = f
		f.RegisterEvent = function(self, e) self.events[e] = true end
		f.UnregisterEvent = function(self, e) self.events[e] = nil end
		f.SetText = function(self, t) self.text = t; c.said[#c.said + 1] = tostring(t) end
		f.CreateFontString = function() return Frame() end
		f.CreateTexture = f.CreateFontString
		f.scripts = real.scripts
		return setmetatable(f, { __index = real })
	end
	g.CreateFrame, g.UIParent, g.SlashCmdList = Frame, Frame(), {}
	g.C_Timer = { After = function(_, fn) c.timers[#c.timers + 1] = fn end, NewTicker = function() end }
	g.GetTime, g.GetServerTime, g.time = function() return 100 end, function() return 1766232000 end, function() return 1766232000 end
	g.C_DateAndTime = { GetCurrentCalendarTime = function() return { year = 2026, month = 12, monthDay = 20, hour = 12, minute = 0 } end }
	g.GetBuildInfo = function() return version, "1", "Dec 1 2026", number end
	g.GetMaxLevelForPlayerExpansion = function() return 90 end
	g.GetNormalizedRealmName = function() return "Zuljin" end
	g.C_AutoComplete = { GetAutoCompleteRealms = function() return {} end }
	g.GetRealZoneText = function() return "Durotar" end
	g.GetUnitName = function() return "Ann" end
	g.JoinTemporaryChannel, g.LeaveChannelByName, g.GetChannelName = function() end, function() end, function() return 0 end
	g.GetNumDisplayChannels = function() return 0 end
	g.C_ChatInfo = { RegisterAddonMessagePrefix = function() end, SendAddonMessage = function() return 0 end }
	g.C_TransmogCollection = { GetItemInfo = function(id) return id, id end,
		PlayerHasTransmogItemModifiedAppearance = function(source) return c.looks[source] == true end }
	g.LOOT_ITEM_SELF = "You receive loot: %s."
	local items = {}
	for i, slot in ipairs({ "CHEST", "HAND", "WAIST", "FEET", "HEAD" }) do
		items[i] = { n = "Brigand's " .. slot, e = slot, c = 4, sc = 2, il = 30, rl = 25, ap = i, k = c.looks[i] and 2 or 0, set = 77, sn = "Brigand's" }
	end
	g.GlobalAltHelper = { itemDB = { scannedAt = 1766231000, items = items }, characters = {} }
	c.g = g
	c.ns = g.loadfile(TEST_DIR .. "harness.lua")().Namespace { Print = function(s) c.said[#c.said + 1] = s end }
	for file in TOC_FILES:gmatch("[^\n]+") do if file ~= "Core.lua" then assert(g.loadfile(ADDON_DIR .. file))("CollectorsCodex", c.ns) end end
	if quiet then c.ns.ChangeSetting("cards.messages", false) end
	-- WHAT: Hands a game event to every frame that asked for it, then runs the timers until none is left.
	-- WHY:  The set list is built and the popup is shown a little later than the event.
	function c.Fire(event, ...)
		for _, f in ipairs(c.frames) do if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end end
		for _ = 1, 200 do
			local due = c.timers
			c.timers = {}
			for _, fn in ipairs(due) do fn() end
			if #c.timers == 0 then break end
		end
	end
	function c.Said(text) for _, s in ipairs(c.said) do if s:find(text, 1, true) then return true end end return false end
	c.Fire("PLAYER_LOGIN")
	return c
end

-- WHAT: The last piece is learned, which finishes the set; then Hogger is killed and looted. Only what is said from here counts.
local function Play(c)
	c.said = {}
	c.looks[ITEMS] = true
	c.Fire("TRANSMOG_COLLECTION_SOURCE_ADDED", ITEMS)
	c.Fire("TRANSMOG_COLLECTION_UPDATED")
	local hogger = "Creature-0-1-0-1-448-00001"
	c.g.GetNumLootItems, c.g.GetLootSourceInfo = function() return 1 end, function() return hogger, 1 end
	c.Fire("PARTY_KILL", "Player-1-00000001", hogger)
	c.Fire("LOOT_READY")
	return c
end

-- WHAT: Any line or text with "card" in it, whatever its case. WHY: No message about the game can do without the word.
local function CardTalk(c) for _, s in ipairs(c.said) do if s:lower():find("card", 1, true) then return s end end end
-- WHAT: Whether the Settings list has a "Cards" group.
local function CardSetting(c) for _, s in ipairs(c.ns.Settings()) do if s.group == "Cards" then return true end end return false end

local on = Play(Client("1.60.1", 16001))
check("Forever: the finished set tells of its new card and shows it (#74)", on.Said("Set complete:") and on.Said("New card: ") and on.Said("You finished Brigand's!"), table.concat(on.said, " | "):sub(1, 300))
-- WHAT: The card window: the frame with a card and an X of its own. Hogger's card waits until its X is clicked.
local window
for _, f in ipairs(on.frames) do if rawget(f, "close") and rawget(f, "card") and rawget(f, "back") then window = f end end
local early = on.Said("You defeated Hogger!")
window.close.scripts.OnClick(window.close)
check("Forever: closing it shows Hogger's card, which waited", not early and on.Said("You defeated Hogger!"), early)
check("Forever: the setting is there", CardSetting(on) and on.ns.Cards ~= nil)

local off = Play(Client("1.60.1", 16001, true))
check("messages off: the set is still announced, without a word about cards", off.Said("Set complete:") and CardTalk(off) == nil, CardTalk(off))
check("messages off: Hogger's card is still won", off.ns.CardNpcs.Won()[1] ~= nil)

local retail = Play(Client("12.1.7", 120107))
check("Retail: the set is announced as before, without a word about cards", retail.Said("Set complete:") and CardTalk(retail) == nil, CardTalk(retail))
check("Retail: no Cards tab, match, opponents or drops", retail.ns.Cards == nil and retail.ns.CardTable == nil and retail.ns.CardHand == nil
	and retail.ns.CardHelp == nil and retail.ns.CardNpcs == nil and retail.ns.CardDrop == nil)
check("Retail: no setting for it, and nothing saved", not CardSetting(retail) and retail.ns.InitDB().setCards == nil)
Test.Done()
