-- Collector's Codex: core. Saved data, the /codex command and the AddOns-menu (compartment) entry.
-- WHAT: `...` gives the addon's folder name and the private table every file of this addon shares.
-- WHY:  Sharing through `ns` instead of globals keeps the Codex from tainting Blizzard's UI.
local ADDON_NAME, ns = ...
-- WHAT: unpack is a global in Lua 5.1 and table.unpack in 5.3. WHY: The game runs 5.1; the tests run in fengari (5.3).
local unpack = unpack or table.unpack

-- WHAT: The addon's version. WHY: Must match the .toc's "## Version" line; shown in the window title.
ns.VERSION = "0.1.0"

-- WHAT: Prints one chat line with the addon's coloured prefix.
-- WHY:  Every message from the Codex is recognisable at a glance in a busy chat frame.
function ns.Print(text)
	-- WHAT: DEFAULT_CHAT_FRAME is the main chat window. WHY: The guard keeps tests and early loading from erroring.
	if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd4a017Collector's Codex|r: " .. tostring(text)) end
end

-- ---------------------------------------------------------------------------------------------
-- Shared helpers (analyze-file sweep, #21-#32): small pieces every page used to write for itself
-- ---------------------------------------------------------------------------------------------

-- WHAT: Text constants and the gold colour. DOT is a middle dot between spaces and DASH an en dash, as UTF-8 bytes.
-- WHY:  Lua 5.1 source has no \u escapes; one copy keeps every page's separators and highlight colour the same.
ns.C = { DOT = " \194\183 ", DASH = "\226\128\147", GOLD = { 1, 0.82, 0 } }

-- WHAT: Trims spaces from both ends of a string. WHY: Zone names and path parts can carry stray spaces.
function ns.Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- WHAT: The " > " parts of a source path, each trimmed. WHY: GAH saves ATT's headers joined with " > "; the Here page,
--       the luck score and the calendar must split them the same way to agree on where a piece comes from.
function ns.PathParts(line)
	local out = {}
	for part in (tostring(line or "") .. " > "):gmatch("(.-) > ") do out[#out + 1] = ns.Trim(part) end
	return out
end

-- WHAT: Text from another player made safe and short: "|" becomes "/", runs of spaces or line breaks become one
--       space, the ends are trimmed, and it is cut at `max` characters (no cut without one).
-- WHY:  Names, titles and notices come from other clients and are drawn on FontStrings, where "|" would start a game
--       text code and a line break would break the layout; one rule for every page that shows received text.
function ns.SafeText(text, max)
	local s = ns.Trim((tostring(text or ""):gsub("|", "/"):gsub("%s+", " ")))
	return max and s:sub(1, max) or s
end

-- WHAT: Calls fn(...) in pcall; on an error prints "<label> error: <message>" and returns false, else true and fn's
--       results.
-- WHY:  A bug in one feature (season, records, calendar) must not stop the one calling it; every such error reads alike.
function ns.Safe(label, fn, ...)
	-- WHAT: Keeps the count of results. WHY: A nil among fn's results would cut a plain {...} short.
	local res = (function(...) return { n = select("#", ...), ... } end)(pcall(fn, ...))
	if not res[1] then ns.Print(label .. " error: " .. tostring(res[2])); return false end
	return unpack(res, 1, res.n)
end

-- WHAT: True during combat lockdown. WHY: Frames must not be shown or moved then; guarded for tests and old clients.
function ns.InCombat() return (InCombatLockdown and InCombatLockdown()) and true or false end

-- WHAT: Server time in seconds. WHY: The same on every client (a computer's own clock may be minutes off), so ages,
--       expiry and dates agree between players.
function ns.ServerNow() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

-- WHAT: The number of keys in a table. WHY: Keyed tables (grades, users, records) have no # length.
function ns.Count(t)
	local n = 0
	for _ in pairs(t or {}) do n = n + 1 end
	return n
end

-- WHAT: A name in its class colour ("|cff" .. hex .. name .. "|r"), or plain when no colour is known.
-- WHY:  The roster, the card's alts and the Here page show alts the same way GAH does.
function ns.ClassName(name, classColor) return classColor and ("|cff" .. classColor .. name .. "|r") or name end

-- WHAT: Runs fn(frame) every `interval` seconds while the frame is shown; `interval` may be a function read each time.
-- WHY:  OnUpdate runs only while a frame shows, so a page's clock lines cost nothing when closed; a function interval
--       lets a page keep its tick as a setting tests can change.
function ns.Every(frame, interval, fn)
	local waited = 0
	frame:SetScript("OnUpdate", function(self, elapsed)
		waited = waited + (elapsed or 0)
		if waited < (type(interval) == "function" and interval() or interval) then return end
		waited = 0
		fn(self)
	end)
end

-- WHAT: The window's small drawing helpers. WHY: Pages build their own frames but share the look.
ns.UI = ns.UI or {}

-- WHAT: Four 1-pixel edges round a frame, returned as a list so they can be recoloured together.
-- WHY:  A plain border without a backdrop template (BackdropTemplate differs between client versions).
function ns.UI.Border(f, layer)
	local edges = {}
	for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
		{ "TOPLEFT", "BOTTOMLEFT", 1, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 1, nil } }) do
		local t = f:CreateTexture(nil, layer or "BORDER")
		t:SetPoint(e[1]); t:SetPoint(e[2])
		if e[3] then t:SetWidth(e[3]) else t:SetHeight(e[4]) end
		edges[#edges + 1] = t
	end
	return edges
end

-- WHAT: Colours every edge of a Border at once (c = { r, g, b }), and returns the edges.
-- WHY:  Selected, finished and plain states swap the whole border; returning them lets a caller build and paint at once.
function ns.UI.Paint(edges, c)
	for _, e in ipairs(edges) do e:SetColorTexture(c[1], c[2], c[3], 1) end
	return edges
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
-- WHAT: Returns `mod` when an addon file has loaded it; otherwise prints that the file is missing and returns nil.
-- WHY:  A file added since the last full restart isn't loaded by /reload (#27); every command says so the same way.
local function Need(mod, what)
	if not mod then ns.Print("the " .. what .. " file didn't load; restart the game fully.") end
	return mod
end

local function Toggle()
	-- WHAT: ns.ToggleWindow is defined by Window.lua. WHY: Guarded so a missing file reports itself instead of erroring.
	if Need(ns.ToggleWindow, "window") then ns.ToggleWindow() end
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
		if Need(ns.ToggleMinimapButton, "minimap") then ns.ToggleMinimapButton() end
	elseif word == "setsize" then
		SetSize(rest)
	elseif word == "tracktest" then
		-- WHAT: Session-only tracker test switch. WHY: Check each obtain source in game with any item (issue #5).
		if Need(ns.Tracker, "tracker") then ns.Tracker.ToggleTest() end
	elseif word == "community" then
		-- WHAT: Turns the community on or off and says which. WHY: PRD story 51, until a Settings page exists.
		if not Need(ns.Comms, "community") then return end
		local on = not ns.Comms.IsOn()
		ns.Comms.SetOn(on)
		ns.Print(on and "community on: joining the CollectorsCodex channel to find other Codex users."
			or "community off: left the channel; the Codex sends nothing.")
	elseif word == "commtest" then
		-- WHAT: Session-only community test switch. WHY: The two-player check of issue #10.
		if Need(ns.Comms, "community") then ns.Comms.ToggleTest() end
	elseif word == "hidecard" then
		-- WHAT: Hides or shows the card to others and says which. WHY: PRD story 52, until a Settings page exists.
		if not Need(ns.CardView, "card viewer") then return end
		local hide = not ns.CardView.IsHidden()
		ns.CardView.SetHidden(hide)
		ns.Print(hide and "your card is now hidden: other players asking for it are told so, and get nothing else."
			or "your card can be viewed by other Codex users again.")
	elseif word == "card" then
		-- WHAT: Views a player's card by name. WHY: A fallback for menus that don't offer "View card" (issue #11).
		if not Need(ns.CardView, "card viewer") then return end
		if rest == "" then ns.Print("usage: /codex card First Last"); return end
		ns.CardView.Open(rest)
	elseif word == "records" then
		-- WHAT: The realm records report. WHY: Checks issue #12's records without opening every set.
		if Need(ns.Records, "records") then ns.Print(ns.Records.Report()) end
	elseif word == "today" then
		-- WHAT: Today's Commission, hot zone and streak. WHY: Checks issue #13's picks from chat.
		if Need(ns.Calendar, "calendar") then ns.Print(ns.Calendar.Report()) end
	elseif word == "post" or word == "unpost" then
		-- WHAT: Posts or takes down a hunt notice and says how it went. WHY: The noticeboard from chat (issue #14).
		if not Need(ns.Community, "community page") then return end
		local zone = (GetRealZoneText and GetRealZoneText()) or ""
		local _, line
		if word == "post" then _, line = ns.Community.Post(rest, zone) else _, line = ns.Community.Unpost() end
		ns.Print(line)
	elseif word == "testpopup" then
		-- WHAT: Shows a sample set-progress popup. WHY: Its look can be checked without learning a set piece first.
		if Need(ns.Toast, "popup") then ns.Toast.Preview() end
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
