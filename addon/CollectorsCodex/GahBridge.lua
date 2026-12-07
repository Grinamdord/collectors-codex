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
