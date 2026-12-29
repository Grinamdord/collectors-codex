-- Collector's Codex: the Here page. The sets worth chasing in the zone the player is standing in.
-- WHAT: Follows the current zone and lists (1) the unfinished sets with a piece whose source names this zone or
--       subzone, and (2) the unfinished world-drop sets that fit this zone's level range (on Retail: the character's
--       level, #44). Each set shows what the account still misses, each missing piece's source (GAH's saved ATT
--       paths), and which alts to bring.
-- WHY:  PRD-001 stories 31, 32, 33 and 35 (issue #7). Owner, 2026-12-20: most set pieces are world drops, so a zone
--       match alone would leave most levelling zones empty; the level part fills that gap. Alts are suggested by
--       armour type only, since looks are account-wide and level doesn't matter for collecting.
local _, ns = ...
local Here = {}
ns.Here = Here

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The most world-drop sets listed, and the most alts named on a "Bring:" line.
-- WHY:  A 10-level zone can match 80+ world-drop sets; the closest to done are the ones worth doing here, and the
--       Album has the rest. Four alt names fit one line beside the "+N" count.
Here.MAX_LEVEL_SETS = 25
Here.MAX_ALTS = 4
-- WHAT: The most missing pieces listed under one set before "and N more". WHY: Keeps one set's block short.
Here.MAX_PIECES = 8
-- WHAT: On Retail, how many levels below and above the character's level a world-drop set may be.
-- WHY:  Owner, 2026-12-29 (#44): 5 either side, about as wide as a Forever zone's range.
Here.LEVEL_MARGIN = 5

local DASH = ns.C.DASH -- WHAT: An en dash, shared (ns.C in Core.lua, #29). WHY: Lua 5.1 source has no \u escapes.
local DOT = ns.C.DOT   -- WHAT: A middle dot between spaces, shared.

-- WHAT: Trims spaces from both ends. WHY: Path parts are split on " > " and zone names can carry stray spaces.
local Trim = ns.Trim -- (Core.lua; the same trim the path splitter uses, #31)

-- WHAT: The place names to match, lower-case: the zone and the subzone, without empty or repeated names.
-- WHY:  GAH's saved paths sometimes start at a sub-area ("Detention Block > ..." inside Blackrock Depths), so the
--       subzone the player stands in counts too. Lower case: matching ignores capitals.
function Here.Places(zone, subzone)
	local out, seen = {}, {}
	for _, name in ipairs({ zone or "", subzone or "" }) do
		local n = type(name) == "string" and Trim(name):lower() or ""
		if n ~= "" and not seen[n] then seen[n] = true; out[#out + 1] = n end
	end
	return out
end

-- WHAT: True when one part of a source path ("Dungeons & Raids > Scholomance > Ras Frostwhisper") is one of `places`.
-- WHY:  Whole parts, not substrings: "Westfall" must not match "Westfall Brigade", nor "Ashenvale" a mob named after it.
function Here.LineNames(line, places)
	if type(line) ~= "string" then return false end
	-- WHAT: The path's parts, split like the luck score's (ns.PathParts). WHY: Both must agree where a piece is from (#31).
	for _, part in ipairs(ns.PathParts(line)) do
		local p = part:lower()
		for _, place in ipairs(places) do if p == place then return true end end
	end
	return false
end

-- WHAT: The first of a piece's source paths that names one of `places`, or nil.
function Here.HereLine(p, places)
	if type(p.from) ~= "table" or #places == 0 then return nil end
	for _, line in ipairs(p.from) do if Here.LineNames(line, places) then return line end end
	return nil
end

-- WHAT: True when one of a piece's source paths is a world drop ("World Drop > Mail").
-- WHY:  A world drop comes from any monster of about the right level, so it counts in every zone of that level.
function Here.IsWorldDrop(p)
	if type(p.from) ~= "table" then return false end
	for _, line in ipairs(p.from) do
		if type(line) == "string" and line:sub(1, 10) == "World Drop" then return true end
	end
	return false
end

-- WHAT: A set's missing pieces: { piece, name, slot, source, here } for each piece with a look not yet collected,
--       the ones from here first, then in the set's own (slot) order. `source` is the path naming this place for a
--       piece from here, else its first path, else "Source unknown".
-- WHY:  The pieces from here are what the player can do now. Counting looks, two items with the same look are one
--       missing look, so only the first is listed (the set's own total counts it once too).
function Here.Missing(s, mode, places)
	local hereList, rest, seen = {}, {}, {}
	local slotName = ns.SetPage and ns.SetPage.SlotName or function(e) return type(e) == "string" and e:lower() or "" end
	for _, p in ipairs(s.pieces or {}) do
		local dup = mode ~= "items" and p.ap ~= nil and seen[p.ap]
		if p.ap ~= nil and not dup and not ns.SetCatalogue.IsCollected(p, mode) then
			if mode ~= "items" then seen[p.ap] = true end
			local line = Here.HereLine(p, places)
			local m = { piece = p, name = p.n or "?", slot = slotName(p.e), here = line ~= nil,
				source = line or (type(p.from) == "table" and p.from[1]) or "Source unknown" }
			if line then hereList[#hereList + 1] = m else rest[#rest + 1] = m end
		end
	end
	for _, m in ipairs(rest) do hereList[#hereList + 1] = m end
	return hereList
end

-- WHAT: Sort order: fewest pieces left first, then name, then key. WHY: The sets closest to done come first; the
--       key keeps two sets with one name in a fixed order.
local function ByLeft(a, b)
	if a.left ~= b.left then return a.left < b.left end
	local an, bn = a.set.name:lower(), b.set.name:lower()
	if an ~= bn then return an < bn end
	return a.set.key < b.set.key
end

-- WHAT: The sets for this place: { named = entries, level = entries, places }. An entry is
--       { set, left = pieces left, missing = Here.Missing(...) }. `lo`, `hi` = the zone's level range, or nil.
--       Finished sets and sets with no look are left out; a set in `named` isn't repeated in `level`.
-- WHY:  "named": a piece's source names the zone or subzone (dungeon bosses, zone drops, Forever's own zones).
--       "level": a world-drop piece, and the set's own level (Album.SetLevel, the one that places it in the Album's
--       level groups) inside the zone's range: world drops come from any monster of about that level.
function Here.Lookup(sets, zone, subzone, mode, lo, hi)
	local places = Here.Places(zone, subzone)
	local named, level = {}, {}
	for _, s in ipairs(sets or {}) do
		if s.total and s.total > 0 and s.collected < s.total then
			local isHere, isDrop = false, false
			for _, p in ipairs(s.pieces or {}) do
				if not isHere and Here.HereLine(p, places) then isHere = true end
				if not isDrop and Here.IsWorldDrop(p) then isDrop = true end
			end
			local inRange = false
			if not isHere and isDrop and lo and hi then
				local lvl = ns.Album.SetLevel(s)
				inRange = lvl >= lo and lvl <= hi
			end
			if isHere or inRange then
				local e = { set = s, left = s.total - s.collected, missing = Here.Missing(s, mode, places) }
				if isHere then named[#named + 1] = e else level[#level + 1] = e end
			end
		end
	end
	table.sort(named, ByLeft)
	table.sort(level, ByLeft)
	return { named = named, level = level, places = places }
end

-- WHAT: The Retail level range for world drops: lowest, highest, and the header's level line. `level` is the
--       character's level; `zoneLo`, `zoneHi` the levels the zone scales between, or nil when the game gives none.
--       With no known level there is no range, only the line saying so.
-- WHY:  PRD-003 #44: Retail zones scale to the character, but only within their own range (owner, 2026-12-29), so at
--       level 90 an old zone still drops old-level items. The character's level is held to the zone's range first, then
--       LEVEL_MARGIN is added on both sides, up to the game's max level.
function Here.RetailLevels(level, zoneLo, zoneHi)
	if type(level) ~= "number" or level <= 0 then
		return nil, nil, "Your level isn't known yet: only sets with a piece from here are listed."
	end
	local at, around = level, "your level " .. level
	if zoneHi and level > zoneHi then
		at, around = zoneHi, "level " .. zoneHi .. ", the highest this zone scales to"
	elseif zoneLo and level < zoneLo then
		at, around = zoneLo, "level " .. zoneLo .. ", the lowest this zone scales to"
	end
	local lo, hi = math.max(1, at - Here.LEVEL_MARGIN), math.min(ns.Game.MaxLevel(), at + Here.LEVEL_MARGIN)
	return lo, hi, "Levels " .. lo .. DASH .. hi .. " (around " .. around .. "): world-drop sets of these levels are listed after the sets from here."
end

-- WHAT: The alts to bring for a set: those whose class collects the set's armour type, in the roster's order (highest
--       level first). Empty for a set with no armour type (cloaks, jewellery, weapons).
-- WHY:  Owner, 2026-12-20: armour type only. Looks are account-wide, so any alt of the right armour type collects the
--       missing pieces for everyone; a non-armour set needs no particular character.
function Here.Alts(s, alts)
	local armor = s.armor and ns.SetCatalogue.ARMOR[s.armor]
	local out = {}
	if not armor then return out end
	for _, a in ipairs(alts or {}) do if a.armor == armor then out[#out + 1] = a end end
	return out
end

-- WHAT: The "Bring:" line: up to MAX_ALTS names in class colour, then "+N"; "No alt collects Plate" when none does;
--       "" for a set with no armour type.
-- WHY:  Says who to log in for, or that a new character of that armour type would be needed.
function Here.BringText(s, alts)
	local armor = s.armor and ns.SetCatalogue.ARMOR[s.armor]
	if not armor then return "" end
	local list = Here.Alts(s, alts)
	if #list == 0 then return "No alt collects " .. armor end
	local names = {}
	for i = 1, math.min(#list, Here.MAX_ALTS) do
		local a = list[i]
		-- WHAT: "|cffRRGGBB...|r" is WoW's text colour code. WHY: Classes read at a glance, as on the Roster.
		names[i] = ns.ClassName(a.name, a.classColor)
	end
	local more = #list > Here.MAX_ALTS and (" +" .. (#list - Here.MAX_ALTS)) or ""
	return "Bring: " .. table.concat(names, ", ") .. more
end

-- WHAT: One missing piece's line: "Bloodmail Boots (Feet)  World Drop > Mail", the name in gold when it is from here.
-- WHY:  The source says how to get it (PRD story 33); gold marks what can be done in this zone right now.
function Here.PieceText(m)
	local name = m.here and ("|cffffd100" .. m.name .. "|r") or m.name
	local slot = m.slot ~= "" and (" (" .. m.slot .. ")") or ""
	return name .. slot .. "  |cff9d9d9d" .. m.source .. "|r"
end

-- WHAT: The header: title "Westfall · Moonbrook", the level line, and the counts line. `r` is Here.Lookup's result;
--       `line` replaces the level line (Retail's, from Here.RetailLevels).
-- WHY:  Kept apart from the frames so the wording is tested. Zones without a range say why only part of the page fills.
function Here.Header(zone, subzone, lo, hi, r, line)
	local z = type(zone) == "string" and Trim(zone) or ""
	local sub = type(subzone) == "string" and Trim(subzone) or ""
	if z == "" then
		return { title = "Here", levels = "The zone isn't known yet. Move a little and it will show.", counts = "" }
	end
	local title = (sub ~= "" and sub:lower() ~= z:lower()) and (z .. DOT .. sub) or z
	local levels = line or lo and ("Levels " .. lo .. DASH .. hi .. ": world-drop sets of these levels are listed after the sets from here.")
		or "No level range for this zone (a city, dungeon or new zone): only sets with a piece from here are listed."
	local n, m = #r.named, #r.level
	local counts = n .. (n == 1 and " set" or " sets") .. " with a piece from here"
	if lo then
		counts = counts .. DOT .. m .. " world-drop " .. (m == 1 and "set" or "sets") .. " at these levels"
		if m > Here.MAX_LEVEL_SETS then counts = counts .. " (the " .. Here.MAX_LEVEL_SETS .. " closest to done shown)" end
	end
	return { title = title, levels = levels, counts = counts }
end

-- WHAT: The rows the page shows, in order: { kind = "head", text } and { kind = "set", entry }, then a closing
--       { kind = "note", text } when world-drop sets were left out. `lo`/`hi` as in Lookup.
-- WHY:  The page draws these top to bottom; keeping the list pure lets the order and the cap be tested.
function Here.Rows(r, lo, hi)
	local rows = {}
	rows[#rows + 1] = { kind = "head", text = "From here (" .. #r.named .. ")" }
	if #r.named == 0 then rows[#rows + 1] = { kind = "note", text = "No unfinished set has a piece from here." } end
	for _, e in ipairs(r.named) do rows[#rows + 1] = { kind = "set", entry = e } end
	if lo then
		rows[#rows + 1] = { kind = "head", text = "World drops, levels " .. lo .. DASH .. hi .. " (" .. #r.level .. ")" }
		if #r.level == 0 then rows[#rows + 1] = { kind = "note", text = "No unfinished world-drop set at these levels." } end
		for i = 1, math.min(#r.level, Here.MAX_LEVEL_SETS) do rows[#rows + 1] = { kind = "set", entry = r.level[i] } end
		local more = #r.level - Here.MAX_LEVEL_SETS
		if more > 0 then rows[#rows + 1] = { kind = "note", text = "and " .. more .. " more: see the Album's level groups." } end
	end
	return rows
end

-- WHAT: The set's info line: "Mail · level 14 · 3 / 6 owned". WHY: What it is and how far along, before the pieces.
function Here.InfoText(s)
	local armor = s.armor and ns.SetCatalogue.ARMOR[s.armor] or "Any armour"
	local rec = ns.Records and ns.Records.ShortLine(s.key)
	-- WHAT: The set's realm record holder at the end (#12). WHY: PRD story 34: who to compete with for these sets.
	return armor .. DOT .. "level " .. ns.Album.SetLevel(s) .. DOT .. s.collected .. " / " .. s.total .. " owned"
		.. (rec and (DOT .. rec) or "")
end

-- ---------------------------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------------------------

local HEAD_H, NOTE_H, LINE_H = 24, 18, 15 -- WHAT: Heights of a section heading, a note and one text line in a block.
local BLOCK_TOP = 40                     -- WHAT: A set block's height above its piece lines (name, info, bring).
local ICON = 32
local CONTENT_W = 740
local GOLD = ns.C.GOLD -- (the shared gold, ns.C in Core.lua, #29)

-- WHAT: The current zone and subzone from the game, "" when not known.
-- WHY:  GetRealZoneText is the zone (or dungeon) name, GetSubZoneText the area inside it; both are plain reads with
--       nothing to do with combat. English names match ATT's paths on an English client.
local function CurrentPlace()
	local zone = (GetRealZoneText and GetRealZoneText()) or ""
	local sub = (GetSubZoneText and GetSubZoneText()) or ""
	return zone, sub
end

-- WHAT: Calls a game function and returns its first two results, or nil when it's missing, fails or gives a secret value.
-- WHY:  PRD-003 story 40: secret values are never compared, and one failing map call must not empty the page.
local function Ask(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if not ok or (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return nil end
	return a, b
end

-- WHAT: The levels the current zone scales between on Retail: lowest, highest; nil when the game gives none. Starts at
--       the map the player is on and goes up through its parent maps, stopping before the continent.
-- WHY:  A cave or building has a map of its own, which may have no levels; the zone it lies in has them. mapType is
--       the game's Enum.UIMapType, where 2 is a continent and lower numbers are the world. A call that gives no
--       answer (Ask) only means the character's own level is used.
local CONTINENT = 2
local function ZoneScaling()
	if not C_Map then return nil end
	local id = Ask(C_Map.GetBestMapForUnit, "player")
	-- WHAT: At most 5 maps up. WHY: Real chains are shorter; a limit means bad map data can't loop forever.
	for _ = 1, 5 do
		local info = id and Ask(C_Map.GetMapInfo, id)
		if not info or (info.mapType or 0) <= CONTINENT then return nil end
		local lo, hi = Ask(C_Map.GetMapLevels, id)
		-- WHAT: 0 counts as no answer. WHY: The game gives 0 for maps without levels.
		if lo and hi and lo > 0 and hi >= lo then return lo, hi end
		id = info.parentMapID
	end
	return nil
end

-- WHAT: The world-drop level range for the page: lowest, highest (nil for none) and Retail's level line (nil on
--       Forever). `newLevel` is the level just reached, when a level-up caused the refresh.
-- WHY:  Forever's zones have fixed levels (ADR-009); Retail's scale with the character (#44). UnitLevel can still give
--       the old level while the level-up event runs, so the event's own number wins.
local function CurrentLevels(zone, newLevel)
	if not ns.Game.IsRetail() then return ns.Zones.Range(zone) end
	return Here.RetailLevels(newLevel or (Ask(UnitLevel, "player")), ZoneScaling())
end

-- WHAT: One set block: icon, name, info line, "Bring:" line and piece lines (made as needed); a click opens the set.
-- WHY:  Blocks are reused between refreshes; piece lines are added only when a set has more than any before.
local function NewBlock(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(CONTENT_W)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(ICON, ICON)
	b.icon:SetPoint("TOPLEFT", 4, -4)
	-- WHAT: Trim the icon's built-in rim. WHY: Same look as the Album's slots.
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	b.name:SetPoint("TOPLEFT", ICON + 12, -4)
	b.info = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.info:SetPoint("LEFT", b.name, "RIGHT", 12, 0)
	b.bring = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.bring:SetPoint("TOPLEFT", ICON + 12, -22)
	b.lines = {}
	-- WHAT: Click opens the set's page. WHY: The set page shows the model and every piece, as from the Album.
	b:SetScript("OnClick", function(self) if self.set and ns.ShowSet then ns.ShowSet(self.set.key) end end)
	return b
end

-- WHAT: Fills a block from a Lookup entry and returns its height.
local function FillBlock(b, e, alts)
	local s = e.set
	b.set = s
	local main = ns.Album.MainPiece(s)
	b.icon:SetTexture(ns.Album.ItemIcon(main and main.id))
	b.name:SetText(s.name)
	b.info:SetText(Here.InfoText(s))
	b.bring:SetText(Here.BringText(s, alts))
	local shown = math.min(#e.missing, Here.MAX_PIECES)
	local texts = {}
	for i = 1, shown do texts[i] = Here.PieceText(e.missing[i]) end
	-- WHAT: The "and N more" line. WHY: The set page lists every piece; this keeps the block short.
	if #e.missing > shown then texts[#texts + 1] = "|cff9d9d9dand " .. (#e.missing - shown) .. " more on the set page|r" end
	for i, text in ipairs(texts) do
		local fs = b.lines[i]
		if not fs then
			fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			fs:SetPoint("TOPLEFT", ICON + 20, -BLOCK_TOP - (i - 1) * LINE_H)
			fs:SetWidth(CONTENT_W - ICON - 30)
			fs:SetJustifyH("LEFT")
			fs:SetWordWrap(false)
			b.lines[i] = fs
		end
		fs:SetText(text)
		fs:Show()
	end
	for i = #texts + 1, #b.lines do b.lines[i]:Hide() end
	local h = BLOCK_TOP + #texts * LINE_H + 6
	b:SetHeight(h)
	b:Show()
	return h
end

-- WHAT: Builds the page's widgets (once): title, level line, counts line and the scroll area.
local function Build(frame)
	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.title:SetPoint("TOPLEFT", 4, -4)
	frame.levels = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.levels:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -6)
	frame.counts = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	frame.counts:SetPoint("TOPLEFT", frame.levels, "BOTTOMLEFT", 0, -4)
	-- WHAT: The hot zone and the Commission, top right (#13). WHY: PRD story 36: the hot zone shown when you're in it.
	frame.today = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.today:SetPoint("TOPRIGHT", -6, -8)
	frame.today:SetWidth(460)
	frame.today:SetJustifyH("RIGHT")
	-- WHAT: Redraws the calendar line every Here.TODAY_TICK seconds while the page shows.
	-- WHY:  The time left counts down and the hot zone changes every two hours, even without walking anywhere.
	--       (ns.Every, shared with the Card and the Community tab, #32; read each time so it can be changed.)
	ns.Every(frame, function() return Here.TODAY_TICK end, function(self) Here.FillToday(self) end)
	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, -66)
	scroll:SetPoint("BOTTOMRIGHT", -26, 0)
	frame.content = CreateFrame("Frame", nil, scroll)
	frame.content:SetSize(CONTENT_W, 1)
	scroll:SetScrollChild(frame.content)
	frame.scroll = scroll
	frame.blocks, frame.texts = {}, {}
end

-- WHAT: A heading or note font string from the page's pool (made as needed).
local function TextAt(frame, i, kind)
	local fs = frame.texts[i]
	if not fs then
		fs = frame.content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		fs:SetWidth(CONTENT_W - 8)
		fs:SetJustifyH("LEFT")
		frame.texts[i] = fs
	end
	-- WHAT: Headings in the gold heading font, notes grey. WHY: The two sections stand apart from the sets under them.
	fs:SetFontObject(kind == "head" and GameFontNormal or GameFontDisable)
	return fs
end

Here.TODAY_TICK = 30 -- WHAT: Seconds between redraws of the calendar line. WHY: Time left is shown in minutes.

-- WHAT: Fills the calendar line for the zone the player is in, or clears it without Calendar.lua.
-- WHY:  Its own function so the timer can redraw it without rebuilding the set list.
function Here.FillToday(frame)
	local cal = ns.Calendar
	-- WHAT: No calendar: "not on Retail yet" where the community doesn't run, else (a missing file) empty.
	-- WHY:  On Retail Calendar.lua stops at load (#40, story 22).
	if not cal then frame.today:SetText(ns.Game.Community() and "" or ("Daily Commission: " .. ns.Game.NOT_YET)); return end
	local zone = CurrentPlace()
	frame.today:SetText(cal.HereLine(cal.Today(), cal.DB(), zone))
end

-- WHAT: Fills the page for the current zone. `skipCheck` skips the ATT re-check (used on zone changes and level-ups);
--       `newLevel` is the level just reached, if any.
-- WHY:  Opening the tab re-checks owned pieces, as the Album does; walking between areas only re-sorts what's known,
--       so it stays cheap.
local function Refresh(frame, skipCheck, newLevel)
	local zone, sub = CurrentPlace()
	Here.FillToday(frame)
	local lo, hi, line = CurrentLevels(zone, newLevel)
	local cat, why = ns.Album.Data(skipCheck)
	for _, b in ipairs(frame.blocks) do b:Hide() end
	for _, t in ipairs(frame.texts) do t:Hide() end
	if not cat then
		frame.title:SetText("Here")
		frame.levels:SetText(why or "")
		frame.counts:SetText("")
		frame.content:SetHeight(1)
		return
	end
	local r = Here.Lookup(cat.sets, zone, sub, cat.mode, lo, hi)
	local h = Here.Header(zone, sub, lo, hi, r, line)
	frame.title:SetText(h.title)
	frame.title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	frame.levels:SetText(h.levels)
	frame.counts:SetText(h.counts)
	if zone == "" then frame.content:SetHeight(1); return end
	local alts = ns.GahBridge.Alts()
	local y, nb, nt = 0, 0, 0
	for _, row in ipairs(Here.Rows(r, lo, hi)) do
		if row.kind == "set" then
			nb = nb + 1
			frame.blocks[nb] = frame.blocks[nb] or NewBlock(frame.content)
			local b = frame.blocks[nb]
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", 0, -y)
			y = y + FillBlock(b, row.entry, alts)
		else
			nt = nt + 1
			local fs = TextAt(frame, nt, row.kind)
			fs:ClearAllPoints()
			fs:SetPoint("TOPLEFT", 4, -y - (row.kind == "head" and 6 or 0))
			fs:SetText(row.text)
			fs:Show()
			y = y + (row.kind == "head" and HEAD_H or NOTE_H)
		end
	end
	frame.content:SetHeight(math.max(1, y))
	frame.scroll:SetVerticalScroll(0)
end

local page = { id = "here", title = "Here", Build = Build, Refresh = Refresh }
ns.RegisterPage(page)

-- WHAT: Refreshes the page when the zone or the area inside it changes, if the page is on screen.
-- WHY:  PRD story 31: the page follows the player. ZONE_CHANGED_NEW_AREA is a new zone, ZONE_CHANGED and
--       ZONE_CHANGED_INDOORS a new area inside it (the subzone can name a dungeon wing or zone drop). A closed page is
--       left alone: it refreshes when opened.
local events = CreateFrame("Frame")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("ZONE_CHANGED")
events:RegisterEvent("ZONE_CHANGED_INDOORS")
-- WHAT: On Retail, a level-up too. WHY: The world drops there follow the character's level (#44); Forever's don't.
if ns.Game.IsRetail() then events:RegisterEvent("PLAYER_LEVEL_UP") end
events:SetScript("OnEvent", function(_, event, level)
	if not (page.frame and page.frame:IsVisible()) then return end
	-- WHAT: In pcall, like the window's own refresh. WHY: A page bug prints one line instead of erroring on every step.
	local ok, err = pcall(Refresh, page.frame, true, event == "PLAYER_LEVEL_UP" and level or nil)
	if not ok then ns.Print("page 'Here' failed: " .. tostring(err)) end
end)
