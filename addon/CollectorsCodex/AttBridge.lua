-- Collector's Codex: the only place that asks AllTheThings (ATT) anything. Read-only.
-- WHAT: ATT's counting mode, and whether the account has collected an item's look, asked live.
-- WHY:  PRD-001: "collected or not comes from ATT, including Forever's own appearance source numbers". Keeping every
--       ATT read in one file means a change in ATT is fixed in one place, and nothing writes to ATT's data.
local _, ns = ...
local Att = {}
ns.AttBridge = Att

-- WHAT: Reads one field of a table. WHY: pcall target; ATT fields can resolve lazily and error on odd groups.
local function GetField(t, k) return t[k] end

-- WHAT: ATT's counting mode: "items" (Completionist: each item counts on its own) or "looks" (Unique: a look counts once).
--       Asked live; else the mode GAH last saved (`savedCompletionist`); else "looks".
-- WHY:  The Album counts the way ATT is set (owner, 2026-12-07), as GAH's Sets page does. ATT keeps the setting behind
--       its own Settings:Get (same read GAH makes).
function Att.Mode(savedCompletionist)
	local app = _G.AllTheThings
	if type(app) == "table" and type(app.Settings) == "table" and type(app.Settings.Get) == "function" then
		local ok, v = pcall(app.Settings.Get, app.Settings, "Completionist")
		if ok and v ~= nil then return v and "items" or "looks" end
	end
	if savedCompletionist ~= nil then return savedCompletionist and "items" or "looks" end
	return "looks"
end

-- WHAT: Makes a checker: function(itemID, sourceID) -> true when the account has this item's own look. With a
--       `sourceID` (a transmog-set piece) only that source is asked about, and a second answer says whether ATT counts it
--       through another item with the same look (its Unique mode).
-- WHY:  Two answers, as GAH 0.3.1 does (its ItemScan.lua, copied with the owner's leave):
--         1. the game: the item's appearance source is collected;
--         2. ATT: ATT lists the item with a `sourceID` (Forever's own source numbers) that is in ATT's saved account
--            collection (ATTAccountWideData.Sources) or that the game says is collected.
--       The game's item-number answer alone missed looks collected under Forever's own source numbers.
--       ATT's item list is fetched once per checker, so one Album refresh costs one lookup, not one per item.
function Att.Checker()
	local T = _G.C_TransmogCollection
	local has = T and T.PlayerHasTransmogItemModifiedAppearance
	local container
	local app = _G.AllTheThings
	if type(app) == "table" and type(app.SearchForFieldContainer) == "function" then
		local ok, c = pcall(app.SearchForFieldContainer, "itemID")
		if ok and type(c) == "table" then container = c end
	end
	local wide = _G.ATTAccountWideData
	local sources = type(wide) == "table" and type(wide.Sources) == "table" and wide.Sources or nil
	-- WHAT: True when the game says this source is collected. WHY: pcall: an odd source number must not error.
	local function hasSource(sid) return has and select(2, pcall(has, sid)) == true end
	-- WHAT: ATT's live list of sources counted through a shared look. WHY: ATT's own "collected" in Unique mode is
	--       "own source, or in this list" (its Transmog.lua), so asking it gives ATT's answer, not a guess (#42).
	local okU, unique = pcall(GetField, type(app) == "table" and app or {}, "AccountUniqueSources")
	if not okU or type(unique) ~= "table" then unique = nil end
	return function(itemID, sourceID)
		-- WHAT: A known source is checked by itself, never by its item. WHY: On Retail one item number can have a Normal
		--       and a Heroic look; the item's answer is only about the first of them.
		if sourceID then
			if (sources and sources[sourceID] == 1) or hasSource(sourceID) then return true, false end
			return false, unique ~= nil and unique[sourceID] ~= nil
		end
		-- WHAT: 1. The game's own answer for the item's source.
		if T and T.GetItemInfo then
			local ok, _, sourceID = pcall(T.GetItemInfo, itemID)
			if ok and sourceID and hasSource(sourceID) then return true end
		end
		-- WHAT: 2. ATT's source numbers for the item.
		local groups = container and container[itemID]
		if type(groups) ~= "table" then return false end
		for _, g in ipairs(groups) do
			if type(g) == "table" then
				local ok, sid = pcall(GetField, g, "sourceID")
				if ok and type(sid) == "number" and sid > 0 then
					-- WHAT: == 1, exactly as ATT tests it. WHY: In Lua a stored 0 would count as true.
					if sources and sources[sid] == 1 then return true end
					if hasSource(sid) then return true end
				end
			end
		end
		return false
	end
end
