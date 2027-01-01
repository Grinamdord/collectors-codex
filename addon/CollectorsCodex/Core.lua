-- Collector's Codex: core. Saved data, the /codex command and the AddOns-menu (compartment) entry.
-- WHAT: `...` gives the addon's folder name and the private table every file of this addon shares.
-- WHY:  Sharing through `ns` instead of globals keeps the Codex from tainting Blizzard's UI.
local ADDON_NAME, ns = ...
-- WHAT: unpack is a global in Lua 5.1 and table.unpack in 5.3. WHY: The game runs 5.1; the tests run in fengari (5.3).
local unpack = unpack or table.unpack

-- WHAT: The addon's version. WHY: Must match the .toc's "## Version" line; shown in the window title.
ns.VERSION = "0.5.1"

-- WHAT: Prints one chat line with the addon's coloured prefix.
-- WHY:  Every message from the Codex is recognisable at a glance in a busy chat frame.
function ns.Print(text)
	-- WHAT: DEFAULT_CHAT_FRAME is the main chat window. WHY: The guard keeps tests and early loading from erroring.
	if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd4a017Collector's Codex|r: " .. tostring(text)) end
end

-- WHAT: True for a value the 12.x client marks secret. WHY: PRD-003 story 40: such a value must never be read, compared or
--       kept, so every file asks this first. issecretvalue only exists on 12.x clients; without it nothing is secret.
function ns.IsSecret(v) return type(issecretvalue) == "function" and issecretvalue(v) and true or false end

-- ---------------------------------------------------------------------------------------------
-- Game info (PRD-003 #40): which game this is, its max level, and what the Codex runs there
-- ---------------------------------------------------------------------------------------------

-- WHAT: The one place that tells Forever from Retail. Every other file asks ns.Game, never the client itself.
-- WHY:  PRD-003: the Codex runs in both games, and one answer that tests can fake keeps the rule in one place.
ns.Game = {}

-- WHAT: The level cap on Forever. WHY: Forever is a 60-level game; its zones and sets stop there.
ns.Game.FOREVER_MAX = 60

-- WHAT: True on Retail: the client's version doesn't start with "1." (Forever reports e.g. "1.60.1").
-- WHY:  The same rule GAH's item scan uses. No version at all (the tests, a missing call) counts as Forever, so
--       everything stays as it was unless the game says otherwise. Asked each time, so a test can swap the version.
function ns.Game.IsRetail()
	local version = GetBuildInfo and (GetBuildInfo()) or nil
	if type(version) ~= "string" then return false end
	return version:match("^1%.") == nil
end

-- WHAT: "Retail" or "Forever". WHY: For messages that name the game.
function ns.Game.Name() return ns.Game.IsRetail() and "Retail" or "Forever" end

-- WHAT: The highest level a character can reach: 60 on Forever, the game's own cap on Retail.
-- WHY:  Set levels and the Album's level groups go up to it (#41). On Retail it's asked live, since an expansion
--       raises it; if the game won't say, Forever's 60 is the safe fallback.
function ns.Game.MaxLevel()
	if not ns.Game.IsRetail() then return ns.Game.FOREVER_MAX end
	local max = (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion())
		or (GetMaxPlayerLevel and GetMaxPlayerLevel())
	return tonumber(max) or ns.Game.FOREVER_MAX
end

-- WHAT: Expansion names by the game's number (0 = Classic), short enough for the Album's chips.
-- WHY:  The full names ("Wrath of the Lich King") don't fit a chip; these are what players call them.
local EXPANSIONS = { [0] = "Classic", "TBC", "Wrath", "Cata", "MoP", "WoD", "Legion", "BfA", "SL", "DF", "TWW", "Midnight" }

-- WHAT: An expansion's short name; one newer than the list reads "Expansion 13". WHY: A set from an expansion this version
--       doesn't know yet can still be filtered.
function ns.Game.ExpansionName(id) return EXPANSIONS[id] or ("Expansion " .. (id + 1)) end

-- WHAT: The highest number taken as an expansion. WHY: Classic clients answer 254 for "doesn't say" (warcraft.wiki.gg).
local MAX_EXPANSION = 99

-- WHAT: The expansion number an item comes from, or nil when the game hasn't loaded the item or doesn't say.
-- WHY:  PRD-003 #43: the Album's expansion filter. It's the 15th result of the game's item info, so the 16th of pcall's;
--       pcall and ns.IsSecret keep an error or a 12.x secret value out (PRD-003 story 40).
function ns.Game.ItemExpansion(itemID)
	local info = C_Item and C_Item.GetItemInfo or GetItemInfo
	if not info or not itemID then return nil end
	local id = (select(16, pcall(info, itemID)))
	if ns.IsSecret(id) then return nil end
	return type(id) == "number" and id >= 0 and id <= MAX_EXPANSION and id or nil
end

-- WHAT: The value when it's a usable realm name, else nil. WHY: The secret-value check comes first, since a 12.x
--       secret value can't be compared (PRD-003 story 40).
local function RealmName(name)
	if ns.IsSecret(name) then return nil end
	return type(name) == "string" and name ~= "" and name or nil
end

-- WHAT: The player's own realm in the game's short form ("AeriePeak"), or nil before login.
-- WHY:  The realm key and Retail's full names (#48) both start from it.
function ns.Game.Realm() return RealmName(GetNormalizedRealmName and GetNormalizedRealmName()) end

-- WHAT: The realms in this character's connected-realm group, its own included, sorted; an empty list when the game
--       doesn't know the character's realm yet (before login).
-- WHY:  PRD-003 #47: the group counts as one realm. Patch 12.0.5 moved the list call into C_AutoComplete, so both places
--       are tried; pcall keeps a call that errors from stopping the Codex. A realm with no connections may get an empty
--       list, so the player's own realm is always added. GetNormalizedRealmName gives the list's short form and, like
--       the list, answers only from login on; GetRealmName answers earlier, when the group isn't known yet, and would
--       give the wrong key.
function ns.Game.Realms()
	local own = ns.Game.Realm()
	if not own then return {} end
	local realms, seen = { own }, { [own] = true }
	local call = C_AutoComplete and C_AutoComplete.GetAutoCompleteRealms or GetAutoCompleteRealms
	local ok, list = false, nil
	if call then ok, list = pcall(call) end
	-- WHAT: A secret list is skipped before its type is used. WHY: Reading into one would error.
	if ok and not ns.IsSecret(list) and type(list) == "table" then
		for _, entry in ipairs(list) do
			local name = RealmName(entry)
			if name and not seen[name] then seen[name] = true; realms[#realms + 1] = name end
		end
	end
	table.sort(realms)
	return realms
end

-- WHAT: The key the community's data is kept under on Retail: the group's lowest realm name. Nil on Forever, and on
--       Retail before the game knows the realm.
-- WHY:  PRD-003: every client in a connected-realm group gets the same list, so the same lowest name. Forever's data
--       has no key and stays where it is.
function ns.Game.RealmKey()
	if not ns.Game.IsRetail() then return nil end
	return ns.Game.Realms()[1]
end

-- ---------------------------------------------------------------------------------------------
-- Game report (PRD-003 #39): /codex gameinfo, the facts the Retail work is built on
-- ---------------------------------------------------------------------------------------------

-- WHAT: The equipment slots tried for a set's pieces, head to feet. WHY: GetSourcesForSlot asks one slot at a time;
--       the first slot that answers shows the call's shape, and every gear set has at least one of these.
local REPORT_SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 15 }

-- WHAT: Finds a game function from its "C_Library.Function" name, or nil. WHY: A call missing in one game is an
--       answer for the report, not an error.
local function FindCall(path)
	local lib, name = path:match("^([%w_]+)%.([%w_]+)$")
	local t = lib and _G[lib]
	return type(t) == "table" and type(t[name]) == "function" and t[name] or nil
end

-- WHAT: True when a value, or a value up to two tables down, is one of 12.x's secret values.
-- WHY:  PRD-003 story 40: the Codex must not read or keep secret values, also inside a result's tables.
local function HasSecret(value, depth)
	if ns.IsSecret(value) then return true end
	if type(value) == "table" and (depth or 0) < 2 then
		for k, v in pairs(value) do
			if HasSecret(k, (depth or 0) + 1) or HasSecret(v, (depth or 0) + 1) then return true end
		end
	end
	return false
end

-- WHAT: Tries one call, notes what happened ("works", "missing", "error: ..." or "secret value"), and returns its first
--       result when it worked. WHY: pcall, so a call that errors in one game still leaves the rest of the report.
local function TryCall(report, path, ...)
	-- WHAT: The first try of each call keeps its place in the printed order. WHY: Later tries (more slots) update it.
	if not report.calls[path] then report.order[#report.order + 1] = path end
	local fn = FindCall(path)
	if not fn then report.calls[path] = "missing"; return nil end
	local ok, result = pcall(fn, ...)
	if not ok then report.calls[path] = "error: " .. tostring(result); return nil end
	if HasSecret(result) then report.calls[path] = "secret value"; return nil end
	report.calls[path] = "works"
	return result
end

-- WHAT: A table's plain fields as one sorted "key=value" line, long text cut short; "" for anything else.
-- WHY:  Shows which fields a call returns (the reader in #42 is built on them) in one saved string, not a copy of
--       the game's table.
local function FieldLine(t)
	if type(t) ~= "table" then return "" end
	local parts = {}
	for k, v in pairs(t) do
		local kind = type(v)
		if kind == "string" then v = #v > 30 and (v:sub(1, 30) .. "...") or v end
		if kind == "string" or kind == "number" or kind == "boolean" then
			parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
		elseif kind == "table" then
			parts[#parts + 1] = tostring(k) .. "={...}"
		end
	end
	table.sort(parts)
	return table.concat(parts, ", ")
end

-- WHAT: How many entries a list has, or 0. WHY: A call that worked may still return nil for "nothing".
local function Count(list) return type(list) == "table" and #list or 0 end

-- WHAT: Builds the game report: the game, version, build, interface number and max level, then whether each
--       transmog-set call the set reader needs exists and works, tried on the first set the game lists.
-- WHY:  PRD-003 #39 records these per game before #42 builds the reader on them; saved, so the answers can be read
--       from the saved data after logout instead of copied from chat.
function ns.Game.Report()
	local version, build, _, interface
	if type(GetBuildInfo) == "function" then version, build, _, interface = GetBuildInfo() end
	local report = { game = ns.Game.Name(), version = version, build = build, interface = interface,
		maxLevel = ns.Game.MaxLevel(), calls = {}, order = {} }
	-- WHAT: The realm key and the group's realms, on Retail only. WHY: Shows in game which realms share one community
	--       (#47); Forever has no key.
	report.realmKey = ns.Game.RealmKey()
	if report.realmKey then report.realms = ns.Game.Realms() end
	local sets = TryCall(report, "C_TransmogSets.GetAllSets")
	report.sets = Count(sets)
	report.baseSets = Count(TryCall(report, "C_TransmogSets.GetBaseSets"))
	local first = type(sets) == "table" and sets[1] or nil
	local setID = type(first) == "table" and first.setID or nil
	-- WHAT: With no set to try them on, the per-set calls aren't tried. WHY: The count above already says why.
	if not setID then return report end
	report.firstSet = FieldLine(first)
	report.setInfo = FieldLine(TryCall(report, "C_TransmogSets.GetSetInfo", setID))
	report.variants = Count(TryCall(report, "C_TransmogSets.GetVariantSets", first.baseSetID or setID))
	local primary = TryCall(report, "C_TransmogSets.GetSetPrimaryAppearances", setID)
	report.primary = Count(primary)
	report.primaryFields = FieldLine(type(primary) == "table" and primary[1] or nil)
	local sources = TryCall(report, "C_TransmogSets.GetAllSourceIDs", setID)
	report.sources = Count(sources)
	-- WHAT: The first slot with pieces shows what GetSourcesForSlot returns. WHY: Most sets skip some slots.
	for _, slot in ipairs(REPORT_SLOTS) do
		local list = TryCall(report, "C_TransmogSets.GetSourcesForSlot", setID, slot)
		if Count(list) > 0 then report.slotFields = FieldLine(list[1]); break end
	end
	-- WHAT: One piece's source: from the source list, else from the first primary appearance.
	-- WHY:  GetSourceInfo gives the item number, slot, look and quality each piece needs (PRD-003, the reader).
	local sourceID = type(sources) == "table" and sources[1]
		or (type(primary) == "table" and type(primary[1]) == "table" and primary[1].appearanceID) or nil
	if sourceID then report.sourceFields = FieldLine(TryCall(report, "C_TransmogCollection.GetSourceInfo", sourceID)) end
	return report
end

-- WHAT: The report as chat lines, in the order it was built. WHY: One place for the wording; the tests read it too.
function ns.Game.ReportLines(report)
	local lines = {
		("gameinfo: %s %s (build %s), interface %s, max level %s."):format(report.game, tostring(report.version),
			tostring(report.build), tostring(report.interface), tostring(report.maxLevel)),
		("Transmog sets: %d (base sets %d)."):format(report.sets, report.baseSets),
	}
	if report.realmKey then
		lines[#lines + 1] = "Realm key: " .. report.realmKey .. " (realms: " .. table.concat(report.realms, ", ") .. ")."
	end
	for _, path in ipairs(report.order) do lines[#lines + 1] = path .. ": " .. report.calls[path] end
	-- WHAT: The fields each call returned, when it returned any. WHY: What the set reader (#42) can read from it.
	local fields = { { "First set", report.firstSet }, { "GetSetInfo", report.setInfo },
		{ "Primary appearance", report.primaryFields }, { "Slot source", report.slotFields },
		{ "Source info", report.sourceFields } }
	for _, f in ipairs(fields) do
		if f[2] and f[2] ~= "" then lines[#lines + 1] = f[1] .. ": " .. f[2] end
	end
	if report.primary then
		lines[#lines + 1] = ("First set: %d variants, %d primary appearances, %d sources."):format(report.variants or 0,
			report.primary, report.sources or 0)
	end
	return lines
end

-- WHAT: /codex gameinfo: prints the report and saves it under this game's name in the saved data.
-- WHY:  The owner runs it once in each game; the saved copy is read after logout (#39). Each run replaces the last.
function ns.Game.ShowReport()
	local report = ns.Game.Report()
	report.at = time and time() or nil
	local db = ns.InitDB()
	db.gameinfo = db.gameinfo or {}
	db.gameinfo[report.game] = report
	for _, line in ipairs(ns.Game.ReportLines(report)) do ns.Print(line) end
	ns.Print("Saved; it's written to the saved data at logout or /reload.")
end

-- ---------------------------------------------------------------------------------------------
-- Shared helpers (analyze-file sweep, #21-#32): small pieces every page used to write for itself
-- ---------------------------------------------------------------------------------------------

-- WHAT: Text constants, the gold colour, and the dark one behind the card pages' rows and tiles. DOT is a middle dot between spaces and DASH an en dash, as UTF-8 bytes.
-- WHY:  Lua 5.1 source has no \u escapes; one copy keeps every page's separators and colours the same.
ns.C = { DOT = " \194\183 ", DASH = "\226\128\147", GOLD = { 1, 0.82, 0 }, TILE = { 0.16, 0.15, 0.13 } }

-- WHAT: Sets every saved choice that isn't in its list back to the list's first. `options` is { [key] = list }.
-- WHY:  Old or broken saved data can't break a page (the Album and the Cards tab keep their filters this way).
function ns.KeepValid(saved, options)
	for key, list in pairs(options) do
		local valid = false
		for _, v in ipairs(list) do if v == saved[key] then valid = true end end
		if not valid then saved[key] = list[1] end
	end
end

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

-- WHAT: Milliseconds since the game started, or nil where the game's clock is missing (tests).
function ns.Clock() return debugprofilestop and debugprofilestop() or nil end

-- WHAT: The pause function for job `j`, to call inside a coroutine: gives up the frame once `ms` milliseconds have passed
--       since `j.started`. Only every 16th call reads the clock.
-- WHY:  The set build and the card opponent both spread long work over frames (ADR-024). It is called for every small step,
--       so it must cost next to nothing. Without a clock it never waits: the work is done in one frame.
function ns.PauseFor(j, ms)
	local calls = 0
	return function()
		calls = calls + 1
		if calls % 16 ~= 0 then return end
		local now = ns.Clock()
		if now and now - j.started >= ms then coroutine.yield() end
	end
end

-- WHAT: True during combat lockdown. WHY: Frames must not be shown or moved then; guarded for tests and old clients.
function ns.InCombat() return (InCombatLockdown and InCombatLockdown()) and true or false end

-- WHAT: Server time in seconds. WHY: The same on every client (a computer's own clock may be minutes off), so ages,
--       expiry and dates agree between players.
function ns.ServerNow() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

-- WHAT: The realm's date and time now: { y, m, d, hour, min }.
-- WHY:  The in-game calendar clock is realm time, the same for everyone on the realm (the owner's choice). Without it (an
--       old client) the computer's own clock is used, which can differ from other players'. In Core since #48: the
--       seasons and the daily picks both use it, so both change at the same moment for everyone.
function ns.RealmNow()
	local t = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
	if t and t.year then return { y = t.year, m = t.month, d = t.monthDay, hour = t.hour, min = t.minute } end
	-- WHAT: `date` in the game, os.date in the tests. WHY: The game's Lua has no `os` library.
	local Date = date or (os and os.date)
	local l = Date("*t")
	return { y = l.year, m = l.month, d = l.day, hour = l.hour, min = l.min }
end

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

-- WHAT: A line of text, left-aligned, at (x, y) below the top left corner of `parent`. WHY: The card pages are full of them.
function ns.UI.Line(parent, font, x, y, width)
	local t = parent:CreateFontString(nil, "OVERLAY", font)
	t:SetPoint("TOPLEFT", x, -y)
	t:SetWidth(width)
	t:SetJustifyH("LEFT")
	return t
end

-- ---------------------------------------------------------------------------------------------
-- Settings list (PRD-002): each module that owns a setting registers it here; the Settings page draws the list
-- ---------------------------------------------------------------------------------------------

-- WHAT: The registered settings, by key and in registration order.
-- WHY:  Kept in Core, which loads first, so a module can register at load time wherever it sits in the .toc.
local settingsByKey, settingsList = {}, {}
-- WHAT: The groups in the order the page shows them; any other group comes after these, by name.
-- WHY:  A stable order (PRD-002 story 24): the same setting is always found in the same place.
local GROUP_ORDER = { Sets = 1, Cards = 2, Community = 3, Interface = 4 }

-- WHAT: Adds a setting: { key, group, order, label, help, kind = "toggle" | "number", get(), set(value) }, and for a
--       number also min, max and step. Returns true, or false when the key is taken or a part is missing.
-- WHY:  The page draws any setting the same way from these fields, so a later feature adds an option from its own
--       file without editing the page (story 26). A duplicate key would make two rows change one value.
function ns.RegisterSetting(s)
	if type(s) ~= "table" or type(s.key) ~= "string" or settingsByKey[s.key] then return false end
	if type(s.get) ~= "function" or type(s.set) ~= "function" then return false end
	if s.kind ~= "toggle" and s.kind ~= "number" then return false end
	-- WHAT: A number needs both limits. WHY: The − and + buttons are disabled at them; without them none would be.
	if s.kind == "number" then
		if not (tonumber(s.min) and tonumber(s.max)) then return false end
		-- WHAT: Limits kept as numbers. WHY: A "2" given as text would break the comparisons when the value is changed.
		s.min, s.max = tonumber(s.min), tonumber(s.max)
	end
	settingsByKey[s.key] = s
	settingsList[#settingsList + 1] = s
	return true
end

-- WHAT: One registered setting by key, or nil. WHY: The page and the tests look a setting up without listing all.
function ns.Setting(key) return settingsByKey[key] end

-- WHAT: The registered settings in display order: by group (Sets, Cards, Community, Interface, then others by name), then
--       `order`, then label. A setting with an `available` function that returns false is left out. Returns a new
--       list each call.
-- WHY:  A copy, so the page sorting or a caller changing it can't reorder the registry itself. `available` lets a
--       setting that does nothing in this game stay off the page (none needs it since the community came to Retail, #48).
function ns.Settings()
	local out = {}
	for _, s in ipairs(settingsList) do
		if type(s.available) ~= "function" or s.available() then out[#out + 1] = s end
	end
	table.sort(out, function(a, b)
		local ga, gb = GROUP_ORDER[a.group] or 99, GROUP_ORDER[b.group] or 99
		if ga ~= gb then return ga < gb end
		if a.group ~= b.group then return tostring(a.group) < tostring(b.group) end
		local oa, ob = tonumber(a.order) or 0, tonumber(b.order) or 0
		if oa ~= ob then return oa < ob end
		return tostring(a.label) < tostring(b.label)
	end)
	return out
end

-- WHAT: Changes a setting through its own setter: a toggle gets true or false; a number is rounded to a whole step
--       from `min` and kept within min..max. Returns the value set, or nil for an unknown key or a non-number.
-- WHY:  One place makes every value valid, so a setter never has to refuse what the page sends (story 9).
function ns.ChangeSetting(key, value)
	local s = settingsByKey[key]
	if not s then return nil end
	if s.kind == "toggle" then
		value = value and true or false
	else
		value = tonumber(value)
		if not value then return nil end
		local step = tonumber(s.step) or 1
		-- WHAT: Round to the nearest whole step counted from min, then clamp. WHY: 2.6 with step 1 becomes 3.
		value = s.min + math.floor((value - s.min) / step + 0.5) * step
		if value < s.min then value = s.min elseif value > s.max then value = s.max end
	end
	s.set(value)
	return value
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

-- WHAT: The table the community's data is kept in: the saved data itself on Forever, and on Retail one table per realm
--       key, under db.realms. Records, seasons, standings, the Hall of Fame, hunts, the streak and saved cards use it.
-- WHY:  PRD-003 #47: one realm's data never mixes into another's, and a connected-realm group shares one. Forever's
--       saved data keeps its shape. The on/off choice, the card setting and the grades stay per account (InitDB).
function ns.RealmDB()
	local db = ns.InitDB()
	if not ns.Game.IsRetail() then return db end
	local key = ns.Game.RealmKey()
	-- WHAT: No realm known yet: an empty table that isn't saved. WHY: Data must never land under the wrong realm; the
	--       next call after login gets the real one.
	if not key then return {} end
	db.realms = db.realms or {}
	db.realms[key] = db.realms[key] or {}
	return db.realms[key]
end

-- WHAT: The page a back button should return to, as { id, title }: the page on screen; the one already remembered (`back`)
--       when that is `own` itself; and with the window closed `closed`, or `back` when that isn't given.
-- WHY:  The set page, the card viewer and Settings all open from other pages. Opening one again from itself must not
--       make its back button lead to itself.
function ns.BackPage(own, back, closed)
	-- WHAT: Two plain assignments, not `a and f()`. WHY: `and` keeps only f's first result, which dropped the title.
	local id, title
	if ns.CurrentPage then id, title = ns.CurrentPage() end
	if not id then return closed or back end
	if id == own then return back end
	return { id = id, title = title }
end

-- WHAT: Returns `mod` when an addon file has loaded it; otherwise prints that the file is missing and returns nil.
-- WHY:  A file added since the last full restart isn't loaded by /reload (#27); every command says so the same way.
local function Need(mod, what)
	if not mod then ns.Print("the " .. what .. " file didn't load; restart the game fully.") end
	return mod
end
-- WHAT: Shared with the window's gear button. WHY: Settings.lua is a new file; the gear explains it the same way.
ns.Need = Need

-- WHAT: Opens or closes the Codex window. WHY: One entry point for the slash command and the AddOns menu.
local function Toggle()
	-- WHAT: ns.ToggleWindow is defined by Window.lua. WHY: Guarded so a missing file reports itself instead of erroring.
	if Need(ns.ToggleWindow, "window") then ns.ToggleWindow() end
end
ns.Toggle = Toggle

-- WHAT: The smallest named-set size's limits. WHY: Below 2 every pair would be a "set"; shared by chat and the page.
local MIN_SET, MAX_SET = 2, 10

-- WHAT: Saves the minimum named-set size and redraws the open page; prints nothing.
-- WHY:  The one setter the Settings page and "/codex setsize" share (PRD-002 story 28). The Album, Wardrobe and Here
--       pages build their set list from the saved size each time they're drawn, so the redraw shows the change.
function ns.SetMinPieces(n)
	ns.InitDB().sets.minPieces = n
	if ns.RefreshOpenPage then ns.RefreshOpenPage() end
end

-- WHAT: Sets the minimum named-set size from "/codex setsize N" (2 to 10); with no number, says the current one.
-- WHY:  The chat shortcut for the setting PRD-001 asks for: it checks the value and says what it did, then uses the
--       same setter as the Settings page.
local function SetSize(arg)
	local db = ns.InitDB()
	local n = tonumber(arg)
	if not n then
		ns.Print("named sets need at least " .. db.sets.minPieces .. " pieces. Change it with /codex setsize N (2 to 10).")
		return
	end
	if n ~= math.floor(n) or n < MIN_SET or n > MAX_SET then ns.Print("setsize must be a whole number from 2 to 10."); return end
	ns.Print("named sets now need at least " .. n .. " pieces. Game sets are always included.")
	ns.ChangeSetting("sets.minPieces", n)
end
ns.SetSize = SetSize

-- WHAT: The set size as the first registered setting. WHY: Shown on the Settings page under "Sets" (PRD-002).
ns.RegisterSetting({
	key = "sets.minPieces", group = "Sets", order = 1, kind = "number", min = MIN_SET, max = MAX_SET, step = 1,
	label = "Smallest named set",
	help = "Named sets with fewer pieces are left out. Game sets are always included.",
	get = function() return ns.InitDB().sets.minPieces end,
	set = ns.SetMinPieces,
})

-- WHAT: The /codex slash command: "/codex" opens or closes the window, "/codex minimap" hides or shows the button,
--       "/codex setsize N" sets the minimum named-set size, "/codex testpopup" shows a sample set-progress popup,
--       "/codex tracktest" makes every item obtained print its source until /reload, "/codex community" turns the
--       community on or off, "/codex commtest" prints every community message until /reload, "/codex hidecard" hides
--       or shows the card to other players, "/codex card First Last" views another Codex user's card, "/codex records"
--       says how many realm records are held and known, "/codex today" names today's Commission, the hot zone and
--       the daily streak, "/codex post <text>" puts up a hunt notice for the zone you're in, "/codex unpost" takes it
--       down, "/codex ask" asks the targeted NPC if they play cards, "/codex practice" opens a practice card match, "/codex testcard" shows a sample of the window of a
--       card won from an enemy and "/codex testcard set" that of a finished set's card, "/codex gameinfo" prints and
--       saves the game report (#39).
-- WHY:  The agreed way to open the window from chat. The switches are also on the Settings page (PRD-002); each chat
--       word here is a shortcut that uses the same setter as the page, so the two always agree.
SLASH_COLLECTORSCODEX1 = "/codex"
SlashCmdList["COLLECTORSCODEX"] = function(msg)
	-- WHAT: The word after /codex, trimmed and lower-cased, and what follows it. WHY: "/codex Minimap " should work too.
	local word, rest = tostring(msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	word = word:lower()
	if word == "minimap" then
		-- WHAT: Guarded like Toggle. WHY: A missing Minimap.lua (no full restart yet) explains itself.
		if not Need(ns.SetMinimapShown, "minimap") then return end
		-- WHAT: Flips the button, says which, then changes it through the registered setter.
		-- WHY:  The setter is quiet (the Settings page prints nothing); chat ends in the same setter as the page.
		local on = not ns.IsMinimapShown()
		ns.Print(on and "minimap button shown." or "minimap button hidden. Type /codex minimap to show it again.")
		ns.ChangeSetting("minimap.shown", on)
	elseif word == "setsize" then
		SetSize(rest)
	elseif word == "tracktest" then
		-- WHAT: Session-only tracker test switch. WHY: Check each obtain source in game with any item (issue #5).
		if Need(ns.Tracker, "tracker") then ns.Tracker.ToggleTest() end
	elseif word == "community" then
		-- WHAT: Turns the community on or off and says which, through the registered setting.
		-- WHY:  PRD story 51; the chat shortcut ends in the same quiet setter as the Settings page (ADR-020).
		if not Need(ns.Comms, "community") then return end
		local on = not ns.Comms.IsOn()
		ns.Print(on and "community on: joining the CollectorsCodex channel to find other Codex users."
			or "community off: left the channel; the Codex sends nothing.")
		ns.ChangeSetting("community.on", on)
	elseif word == "commtest" then
		-- WHAT: Session-only community test switch. WHY: The two-player check of issue #10.
		if Need(ns.Comms, "community") then ns.Comms.ToggleTest() end
	elseif word == "hidecard" then
		-- WHAT: Hides or shows the card to others, says which, then changes it through the registered setting.
		-- WHY:  PRD story 52; the chat shortcut for the Settings page's switch, ending in the same setter (ADR-020).
		if not Need(ns.CardView, "card viewer") then return end
		local hide = not ns.CardView.IsHidden()
		ns.Print(hide and "your card is now hidden: other players asking for it are told so, and get nothing else."
			or "your card can be viewed by other Codex users again.")
		ns.ChangeSetting("card.hidden", hide)
	elseif word == "card" then
		-- WHAT: Views a player's card by name. WHY: A fallback for menus that don't offer "View card" (issue #11).
		if not Need(ns.CardView, "card viewer") then return end
		-- WHAT: The usage line shows this game's kind of name. WHY: Retail names a realm, Forever a second name (#48).
		if rest == "" then
			ns.Print("usage: /codex card " .. (ns.Game.IsRetail() and "Name-Realm" or "First Last"))
			return
		end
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
	elseif word == "testcard" then
		-- WHAT: A sample of the window for an enemy's card (#64), or with "set" for a finished set's card (#74).
		-- WHY:  Its look can be checked without a defeat or a finished set.
		if ns.Game.IsRetail() then ns.Print("the card game is only in WoW: Forever."); return end
		if not Need(ns.CardDrop, "card window") then return end
		if rest:lower() == "set" then ns.CardDrop.PreviewSet() else ns.CardDrop.Preview() end
	elseif word == "ask" then
		-- WHAT: Asks the targeted NPC if they play cards (#62). WHY: Works in a macro and with the window closed. On Retail the
		--       file adds nothing, so a missing one would wrongly ask for a restart.
		if ns.Game.IsRetail() then ns.Print("the card game is only in WoW: Forever."); return end
		if Need(ns.CardNpcs, "card opponents") then ns.CardNpcs.Ask() end
	elseif word == "practice" then
		-- WHAT: A card match without a target or a reward. WHY: Can be started anywhere, also from a macro.
		if ns.Game.IsRetail() then ns.Print("the card game is only in WoW: Forever."); return end
		if Need(ns.CardNpcs, "card opponents") then ns.CardNpcs.Practice() end
	elseif word == "gameinfo" then
		-- WHAT: The game report (#39). WHY: Works in both games, so it isn't one of the community words.
		ns.Game.ShowReport()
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
events:SetScript("OnEvent", function(self, _, name)
	-- WHAT: Only react to this addon's own load. WHY: ADDON_LOADED fires once for every addon.
	if name ~= ADDON_NAME then return end
	ns.InitDB()
	self:UnregisterEvent("ADDON_LOADED")
end)
