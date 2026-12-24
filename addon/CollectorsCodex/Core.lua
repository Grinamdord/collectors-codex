-- Collector's Codex: core. Saved data, the /codex command and the AddOns-menu (compartment) entry.
-- WHAT: `...` gives the addon's folder name and the private table every file of this addon shares.
-- WHY:  Sharing through `ns` instead of globals keeps the Codex from tainting Blizzard's UI.
local ADDON_NAME, ns = ...

-- WHAT: The addon's version. WHY: Must match the .toc's "## Version" line; shown in the window title.
ns.VERSION = "0.1.0"

-- WHAT: Prints one chat line with the addon's coloured prefix.
-- WHY:  Every message from the Codex is recognisable at a glance in a busy chat frame.
function ns.Print(text)
	-- WHAT: DEFAULT_CHAT_FRAME is the main chat window. WHY: The guard keeps tests and early loading from erroring.
	if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd4a017Collector's Codex|r: " .. tostring(text)) end
end

-- WHAT: Creates (once) and returns the account-wide saved data table.
-- WHY:  CollectorsCodexDB is the .toc's SavedVariables, so the game writes it to disk at logout and gives it back at
--       login; filling in missing parts here means every other file can rely on them existing.
function ns.InitDB()
	-- WHAT: Reuse the table the game loaded from disk, or start an empty one on first install.
	CollectorsCodexDB = CollectorsCodexDB or {}
	local db = CollectorsCodexDB
	-- WHAT: When the Codex first ran on this account. WHY: Never overwritten; later issues use it for the free roll.
	db.created = db.created or time()
	-- WHAT: Window settings. WHY: Kept for later window options; since #6 the last page is no longer saved (the window
	--       opens on the Card each session), and an old saved `page` value is simply left unused.
	db.window = db.window or {}
	-- WHAT: Set settings; minPieces = the fewest pieces a named set needs (default 3).
	-- WHY:  PRD-001 story 24: a setting. The owner reviewed the named 3-piece sets and included them all (#16).
	db.sets = db.sets or {}
	db.sets.minPieces = db.sets.minPieces or 3
	-- WHAT: Once only: a saved 4 (the old default) becomes 3, and `threeReviewed` marks it done.
	-- WHY:  Saved data already holds the old default, so changing it alone would never reach existing players; the mark
	--       keeps a later choice of 4 (/codex setsize 4) from being moved again. Any other saved size was chosen.
	if not db.sets.threeReviewed then
		if db.sets.minPieces == 4 then db.sets.minPieces = 3 end
		db.sets.threeReviewed = true
	end
	-- WHAT: Community settings; on unless the player turned it off. WHY: PRD story 51: the community can be switched
	--       off for using the Codex alone (issue #10); kept per account.
	db.community = db.community or {}
	if db.community.on == nil then db.community.on = true end
	-- WHAT: The version that last wrote this data. WHY: Lets a later version convert old data if its shape changes.
	db.version = ns.VERSION
	return db
end

-- WHAT: Opens or closes the Codex window. WHY: One entry point for the slash command and the AddOns menu.
local function Toggle()
	-- WHAT: ns.ToggleWindow is defined by Window.lua. WHY: Guarded so a missing file reports itself instead of erroring.
	if ns.ToggleWindow then ns.ToggleWindow() else ns.Print("the window file didn't load; restart the game fully.") end
end
ns.Toggle = Toggle

-- WHAT: Sets the minimum named-set size from "/codex setsize N" (2 to 10); with no number, says the current one.
-- WHY:  The setting PRD-001 asks for, reachable until a Settings page exists. Below 2 every pair would be a "set".
local function SetSize(arg)
	local db = ns.InitDB()
	local n = tonumber(arg)
	if not n then
		ns.Print("named sets need at least " .. db.sets.minPieces .. " pieces. Change it with /codex setsize N (2 to 10).")
		return
	end
	if n ~= math.floor(n) or n < 2 or n > 10 then ns.Print("setsize must be a whole number from 2 to 10."); return end
	db.sets.minPieces = n
	ns.Print("named sets now need at least " .. n .. " pieces. Game sets are always included.")
	-- WHAT: Redraw the open page. WHY: The Album shows the new set list straight away.
	if ns.RefreshOpenPage then ns.RefreshOpenPage() end
end
ns.SetSize = SetSize

-- WHAT: The /codex slash command: "/codex" opens or closes the window, "/codex minimap" hides or shows the button,
--       "/codex setsize N" sets the minimum named-set size, "/codex testpopup" shows a sample set-progress popup,
--       "/codex tracktest" makes every item obtained print its source until /reload, "/codex community" turns the
--       community on or off, "/codex commtest" prints every community message until /reload, "/codex hidecard" hides
--       or shows the card to other players, "/codex card First Last" views another Codex user's card, "/codex records"
--       says how many realm records are held and known, "/codex today" names today's Commission, the hot zone and
--       the daily streak, "/codex post <text>" puts up a hunt notice for the zone you're in, "/codex unpost" takes it
--       down.
-- WHY:  The agreed way to open the window from chat; the switches live here until a Settings page exists.
SLASH_COLLECTORSCODEX1 = "/codex"
SlashCmdList["COLLECTORSCODEX"] = function(msg)
	-- WHAT: The word after /codex, trimmed and lower-cased, and what follows it. WHY: "/codex Minimap " should work too.
	local word, rest = tostring(msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	word = word:lower()
	if word == "minimap" then
		-- WHAT: Guarded like Toggle. WHY: A missing Minimap.lua (no full restart yet) explains itself.
		if ns.ToggleMinimapButton then ns.ToggleMinimapButton() else ns.Print("the minimap file didn't load; restart the game fully.") end
	elseif word == "setsize" then
		SetSize(rest)
	elseif word == "tracktest" then
		-- WHAT: Session-only tracker test switch. WHY: Check each obtain source in game with any item (issue #5).
		if ns.Tracker then ns.Tracker.ToggleTest() else ns.Print("the tracker file didn't load; restart the game fully.") end
	elseif word == "community" then
		-- WHAT: Turns the community on or off and says which. WHY: PRD story 51, until a Settings page exists.
		if not ns.Comms then ns.Print("the community file didn't load; restart the game fully."); return end
		local on = not ns.Comms.IsOn()
		ns.Comms.SetOn(on)
		ns.Print(on and "community on: joining the CollectorsCodex channel to find other Codex users."
			or "community off: left the channel; the Codex sends nothing.")
	elseif word == "commtest" then
		-- WHAT: Session-only community test switch. WHY: The two-player check of issue #10.
		if ns.Comms then ns.Comms.ToggleTest() else ns.Print("the community file didn't load; restart the game fully.") end
	elseif word == "hidecard" then
		-- WHAT: Hides or shows the card to others and says which. WHY: PRD story 52, until a Settings page exists.
		if not ns.CardView then ns.Print("the card viewer file didn't load; restart the game fully."); return end
		local hide = not ns.CardView.IsHidden()
		ns.CardView.SetHidden(hide)
		ns.Print(hide and "your card is now hidden: other players asking for it are told so, and get nothing else."
			or "your card can be viewed by other Codex users again.")
	elseif word == "card" then
		-- WHAT: Views a player's card by name. WHY: A fallback for menus that don't offer "View card" (issue #11).
		if not ns.CardView then ns.Print("the card viewer file didn't load; restart the game fully."); return end
		if rest == "" then ns.Print("usage: /codex card First Last"); return end
		ns.CardView.Open(rest)
	elseif word == "records" then
		-- WHAT: The realm records report. WHY: Checks issue #12's records without opening every set.
		if ns.Records then ns.Print(ns.Records.Report()) else ns.Print("the records file didn't load; restart the game fully.") end
	elseif word == "today" then
		-- WHAT: Today's Commission, hot zone and streak. WHY: Checks issue #13's picks from chat.
		if ns.Calendar then ns.Print(ns.Calendar.Report()) else ns.Print("the calendar file didn't load; restart the game fully.") end
	elseif word == "post" or word == "unpost" then
		-- WHAT: Posts or takes down a hunt notice and says how it went. WHY: The noticeboard from chat (issue #14).
		if not ns.Community then ns.Print("the community page file didn't load; restart the game fully."); return end
		local zone = (GetRealZoneText and GetRealZoneText()) or ""
		local _, line
		if word == "post" then _, line = ns.Community.Post(rest, zone) else _, line = ns.Community.Unpost() end
		ns.Print(line)
	elseif word == "testpopup" then
		-- WHAT: Shows a sample set-progress popup. WHY: Its look can be checked without learning a set piece first.
		if ns.Toast then ns.Toast.Preview() else ns.Print("the popup file didn't load; restart the game fully.") end
	else
		Toggle()
	end
end

-- WHAT: The AddOns-menu (addon compartment) hooks the .toc names. WHY: They must be globals for the game to find them.
function CollectorsCodex_OnCompartmentClick() Toggle() end
function CollectorsCodex_OnCompartmentEnter(_, button)
	-- WHAT: A short tooltip on the menu entry. WHY: Says what the entry does before it is clicked.
	if not GameTooltip then return end
	GameTooltip:SetOwner(button, "ANCHOR_LEFT")
	GameTooltip:SetText("Collector's Codex")
	GameTooltip:AddLine("Click to open or close. Also: /codex", 1, 1, 1)
	GameTooltip:Show()
end
function CollectorsCodex_OnCompartmentLeave() if GameTooltip then GameTooltip:Hide() end end

-- WHAT: Sets up the saved data once the game has loaded it (ADDON_LOADED for this addon).
-- WHY:  Before that event CollectorsCodexDB is still nil, so creating it earlier would wipe the saved copy.
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
	-- WHAT: Only react to this addon's own load. WHY: ADDON_LOADED fires once for every addon.
	if name ~= ADDON_NAME then return end
	ns.InitDB()
	self:UnregisterEvent("ADDON_LOADED")
end)
