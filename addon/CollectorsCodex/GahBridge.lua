-- Collector's Codex: the only place that reads Global Alt Helper's saved data.
-- WHAT: Turns GAH's saved characters into plain alt records for the Codex's pages.
-- WHY:  GAH already saves every alt at logout; reading it means the Codex needs no scanning of its own. Keeping all
--       reads here means a change to GAH's data shape is fixed in one file, and nothing else can write to it by mistake.
local _, ns = ...
local Bridge = {}
ns.GahBridge = Bridge

-- WHAT: The armour type each class collects looks for, by GAH's class token (classFile).
-- WHY:  Looks are collected for the whole account, and the class decides which armour looks an alt can collect;
--       the level doesn't matter for collecting (user, 2026-12-06), so there is no level rule.
local ARMOR = {
	MAGE = "Cloth", PRIEST = "Cloth", WARLOCK = "Cloth",
	ROGUE = "Leather", DRUID = "Leather", MONK = "Leather", DEMONHUNTER = "Leather",
	HUNTER = "Mail", SHAMAN = "Mail", EVOKER = "Mail",
	WARRIOR = "Plate", PALADIN = "Plate", DEATHKNIGHT = "Plate",
}
Bridge.ARMOR = ARMOR

-- WHAT: GAH's saved table, or nil if it isn't there. WHY: GAH's SavedVariables global is "GlobalAltHelper".
local function GahData()
	local d = _G.GlobalAltHelper
	return type(d) == "table" and d or nil
end

-- WHAT: A string or nil. WHY: Copies only plain values, so no table of GAH's is ever handed out to be changed.
local function Str(v) return type(v) == "string" and v or nil end

-- WHAT: Builds one alt record from a GAH character entry.
-- WHY:  Only copies what the Codex shows; strings and numbers are copied by value, so GAH's data can't be changed
--       through the returned record.
local function ToAlt(key, e)
	return {
		key = key,
		-- WHAT: GAH's saved display name, else the part of the key before "-". WHY: Very old entries had no name.
		name = Str(e.name) or tostring(key):match("^([^-]+)") or tostring(key),
		realm = Str(e.realm),
		class = Str(e.class),
		classFile = Str(e.classFile),
		classColor = Str(e.classColor),
		faction = Str(e.faction),
		level = type(e.level) == "number" and e.level or 0,
		armor = ARMOR[e.classFile],
		lastUpdated = type(e.lastUpdated) == "number" and e.lastUpdated or nil,
	}
end

-- WHAT: Sort order: highest level first, then name A–Z. WHY: Main characters come first, the order never jumps.
local function ByLevelThenName(a, b)
	if a.level ~= b.level then return a.level > b.level end
	return a.name < b.name
end

-- WHAT: Lists the account's alts that GAH has saved, leaving out the ones hidden in GAH (its ignore list).
-- WHY:  "Hidden means hidden" (user, 2026-12-06): a character unticked in GAH never appears in the Codex.
-- Returns: list of alt records (sorted), and whether GAH's data was found at all.
-- `data` is for tests; in game it is GAH's saved table.
function Bridge.Alts(data)
	data = data or GahData()
	local list = {}
	-- WHAT: No GAH data yet (fresh install, GAH never saved). WHY: The page shows a hint instead of an empty list.
	if not data or type(data.characters) ~= "table" then return list, false end
	local ignored = type(data.ignored) == "table" and data.ignored or {}
	for key, entry in pairs(data.characters) do
		-- WHAT: Skip hidden characters and anything that isn't a character entry. WHY: Guards against odd saved data.
		if type(entry) == "table" and not ignored[key] then list[#list + 1] = ToAlt(key, entry) end
	end
	table.sort(list, ByLevelThenName)
	return list, true
end

-- WHAT: The item-record fields the set catalogue uses (GAH's one/two-letter names, see GAH's ItemScan.lua Record):
--       n name, q quality, e equip slot, c / sc item class / subclass, il item level, rl required level, set game
--       item-set number, ap appearance number, k collected (2 own look, 1 same look via another item, 0 no).
-- WHY:  Copying only these keeps the copy small and leaves GAH's bigger fields (source paths, hunt data) alone.
local ITEM_FIELDS = { "n", "q", "e", "c", "sc", "il", "rl", "set", "ap", "k" }

-- WHAT: GAH's item database table, or nil. WHY: One place that knows where GAH keeps it.
local function ItemDB(data)
	data = data or GahData()
	local idb = data and type(data.itemDB) == "table" and data.itemDB or nil
	return idb and type(idb.items) == "table" and idb or nil
end

-- WHAT: When GAH last scanned its items (nil when it never has). WHY: Lets the Album see a new scan cheaply, without
--       copying ten thousand records on every refresh.
function Bridge.ItemsScannedAt(data)
	local idb = ItemDB(data)
	return idb and type(idb.scannedAt) == "number" and idb.scannedAt or nil
end

-- WHAT: ATT's mode as GAH last saved it (true = Completionist), or nil. WHY: Fallback when ATT can't be asked live, known
--       before the items are copied: the Album's cache key needs it when a build starts (#45).
function Bridge.ItemsSavedMode(data)
	local idb = ItemDB(data)
	if idb and type(idb.attCompletionist) == "boolean" then return idb.attCompletionist end
	return nil
end

-- WHAT: GAH's saved item database (`/gah scanitems`) as plain copies: { [itemID] = record }, plus a little about it.
-- Returns: items (or nil when GAH has none), info = { attCompletionist, scannedAt }.
-- WHY:  The set catalogue is built from GAH's item scan instead of a scan of the Codex's own. Copies, so nothing the
--       Codex does can change GAH's saved file. `data` is for tests; in game it is GAH's saved table.
--       `pause` (optional) is called after each item, and may wait for the next frame (#45).
function Bridge.Items(data, pause)
	local idb = ItemDB(data)
	if not idb then return nil, {} end
	local items, any = {}, false
	-- WHAT: The item numbers first, then the records by number. WHY: GAH may add items between two frames, and walking a
	--       table that gains keys is an error in Lua. The source is kept too, as a full scan starts a new table.
	local source, ids = idb.items, {}
	for id in pairs(source) do ids[#ids + 1] = id end
	for _, id in ipairs(ids) do
		local it = source[id]
		if type(it) == "table" and type(it.n) == "string" then
			local c = {}
			-- WHAT: Only numbers and strings are copied. WHY: Same guard as ToAlt: plain values only.
			for _, f in ipairs(ITEM_FIELDS) do
				local v = it[f]
				if type(v) == "number" or type(v) == "string" then c[f] = v end
			end
			-- WHAT: The source paths ("World Drop > Cloth"), copied as a new list of strings.
			-- WHY:  The set page says where each piece comes from; a new list keeps GAH's own table out of reach.
			if type(it.from) == "table" then
				local from = {}
				for _, line in ipairs(it.from) do if type(line) == "string" then from[#from + 1] = line end end
				if #from > 0 then c.from = from end
			end
			items[id] = c
			any = true
		end
		if pause then pause() end
	end
	if not any then return nil, {} end
	local info = {
		-- WHAT: ATT's mode as GAH last saved it.
		attCompletionist = Bridge.ItemsSavedMode(data),
		-- WHAT: When GAH last scanned. WHY: The Album rebuilds its sets when a new scan arrives.
		scannedAt = type(idb.scannedAt) == "number" and idb.scannedAt or nil,
	}
	return items, info
end

-- WHAT: GAH's count of looted kills of one mob and the mob's name: kills (0 when GAH has no record), name or nil.
-- WHY:  The luck score (#9) compares the kills a drop took with the expected number. GAH counts a kill per looted
--       corpse (its Kills.lua, saved as kills.npc[npcID] = { n = name, k = kills, ... }) on every character of the
--       account. Plain values only, as everywhere in this file. `data` is for tests; in game it is GAH's saved table.
function Bridge.MobKills(npcID, data)
	data = data or GahData()
	local kills = data and type(data.kills) == "table" and type(data.kills.npc) == "table" and data.kills.npc or nil
	local e = kills and npcID and kills[npcID]
	if type(e) ~= "table" then return 0, nil end
	return type(e.k) == "number" and e.k or 0, Str(e.n)
end
