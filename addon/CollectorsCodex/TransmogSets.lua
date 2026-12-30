-- Collector's Codex: the only place that reads the game's transmog sets (the Collections window's Sets tab). Read-only.
-- WHAT: Turns each transmog set into a plain set with the same piece fields a scan set has, for SetCatalogue.Merge.
-- WHY:  ADR-021: sets come from the game as well as from GAH's item scan. With scan-shaped pieces the grades, the Card,
--       the set page and the tooltips need no special case. Calls and fields are the ones #39 found on both games.
local _, ns = ...
local Tmog = {}
ns.TransmogSets = Tmog

-- WHAT: `v` when it is a plain value of type `kind`, else nil. WHY: PRD-003 story 40: a 12.x secret value is never
--       read, compared or kept; asking ns.IsSecret first avoids touching one.
local function Plain(v, kind)
	if ns.IsSecret(v) then return nil end
	return type(v) == kind and v or nil
end

-- WHAT: Calls a game function by library table and name; its first result when that is a table, else nil.
-- WHY:  A missing library or function, or one that errors, must give "no sets", not an error at login.
local function Ask(lib, name, ...)
	local fn = type(lib) == "table" and lib[name]
	if type(fn) ~= "function" then return nil end
	local ok, result = pcall(fn, ...)
	return ok and Plain(result, "table") or nil
end

-- WHAT: The game's sets to show: all of them, except one that is hidden until collected and isn't collected.
-- WHY:  The Sets tab hides those too; on Forever that leaves none (#39). GetAllSets covers every class, while
--       GetBaseSets and GetVariantSets only cover the logged-in one.
local function Visible()
	local out = {}
	for _, info in ipairs(Ask(C_TransmogSets, "GetAllSets") or {}) do
		info = Plain(info, "table")
		if info and Plain(info.setID, "number")
			and not (Plain(info.hiddenUntilCollected, "boolean") and not Plain(info.collected, "boolean")) then
			out[#out + 1] = info
		end
	end
	return out
end

-- WHAT: How many sets Read would look at. WHY: The Album's cache key: a patch that adds sets rebuilds the list.
function Tmog.Count() return #Visible() end

-- WHAT: The game's classes in class-number order; class N is bit N of a set's classMask.
-- WHY:  The mask is a plain number; this order is what turns its bits into class names GAH's armour table knows.
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "MONK",
	"DRUID", "DEMONHUNTER", "EVOKER" }

-- WHAT: The armour number (1 cloth to 4 plate) all classes in the mask share, or nil when they differ or there are none.
-- WHY:  PRD-003 story 13. A set for every class has no armour type of its own; the merge then goes by its pieces.
--       Division instead of bit operators: WoW runs Lua 5.1.
function Tmog.ArmorOf(classMask)
	local mask, found = Plain(classMask, "number") or 0, nil
	for i, class in ipairs(CLASSES) do
		if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then
			local name = ns.GahBridge.ARMOR[class]
			if found and found ~= name then return nil end
			found = name
		end
	end
	for number, name in pairs(ns.SetCatalogue.ARMOR) do if name == found then return number end end
	return nil
end

-- WHAT: The set's name with its variant: "Wild Combatant's Chain Armor (Combatant I)".
-- WHY:  Each variant is its own set, and the game gives them all one name; without it they look the same in the Album
--       (owner, #42).
local function NameOf(info)
	local name = Plain(info.name, "string") or ("Set " .. info.setID)
	local variant = Plain(info.description, "string")
	if variant and variant ~= "" then return name .. " (" .. variant .. ")" end
	return name
end

-- WHAT: An item's record in GAH's field names, from the game. Name, quality and levels are missing until the game has
--       loaded the item. WHY: Only for items GAH's scan doesn't have; slot and type never need loading.
local function FromGame(itemID)
	local it = {}
	local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	if instant then
		local ok, _, _, _, slot, _, class, subclass = pcall(instant, itemID)
		if ok then
			slot = Plain(slot, "string")
			it.e, it.c, it.sc = slot and slot:gsub("^INVTYPE_", "") or nil, Plain(class, "number"), Plain(subclass, "number")
		end
	end
	local full = C_Item and C_Item.GetItemInfo or GetItemInfo
	if full then
		local ok, name, _, quality, itemLevel, required = pcall(full, itemID)
		if ok then
			it.n, it.q = Plain(name, "string"), Plain(quality, "number")
			it.il, it.rl = Plain(itemLevel, "number"), Plain(required, "number")
		end
	end
	return it
end

-- WHAT: One piece from a source number, or nil when the source has no item or look. `src` is the source number and `k`
--       starts at 0 (not collected). WHY: The item comes from GAH's scan when it's there (loaded, and with its drop
--       paths). The slot is the item's own: the source's invType is one higher than the real slot number (#42). `k` is
--       filled in by the ATT check, since GAH's answer is about the item, not this source. `late` marks an item the game
--       hasn't loaded yet, whose name and levels FillLate asks for again (#52).
local function PieceOf(sourceID, items)
	local info = Ask(C_TransmogCollection, "GetSourceInfo", sourceID)
	local id = info and Plain(info.itemID, "number")
	local look = info and Plain(info.visualID, "number")
	if not id or not look then return nil end
	local known = items[id]
	local it = known or FromGame(id)
	local late = not known and not (it.n and it.il) or nil
	return { id = id, src = sourceID, ap = look, k = 0, n = it.n or ("Item " .. id), q = it.q, e = it.e, c = it.c,
		sc = it.sc, il = it.il, rl = it.rl, from = it.from, late = late }
end

-- WHAT: Gives pieces with no level the levels of the set's highest known piece, marked `lent` so FillLate can take them back.
-- WHY:  An item the game hasn't loaded has none, and would count as level 1 and move the whole set to levels 1-10.
local function FillLevels(pieces)
	local best
	for _, p in ipairs(pieces) do if p.il and (not best or p.il > best.il) then best = p end end
	if not best then return end
	for _, p in ipairs(pieces) do if not p.il then p.il, p.rl, p.lent = best.il, best.rl, true end end
end

-- WHAT: Asks the game again for every late piece in the catalogue's transmog sets, and gives those it now knows their real
--       name, quality and levels. Such a set's lent levels, its quality and its level range are then worked out again.
-- WHY:  #52: the game loads items in the background, after the sets are built. Without this a piece stays "Item 12345" and
--       a set of late items stays in levels 1-10 until the next build. Called after each build and on each checked
--       Album.Data call, like FillExpansions; an item is asked once per call. `pause` as in Read.
function Tmog.FillLate(cat, pause)
	local asked = {}
	for _, s in ipairs(cat.sets) do
		local again = false
		for _, p in ipairs(s.pieces) do
			if p.late then
				asked[p.id] = asked[p.id] or FromGame(p.id)
				local it = asked[p.id]
				if it.n and it.il then
					p.n, p.q, p.il, p.rl, p.late, p.lent = it.n, it.q, it.il, it.rl, nil, nil
					again = true
				elseif not p.il then
					-- WHAT: Still no level, not even a lent one. WHY: The merge may have brought in a scan piece to borrow from.
					again = true
				end
			end
		end
		if again then
			for _, p in ipairs(s.pieces) do if p.lent then p.il, p.rl, p.lent = nil, nil, nil end end
			FillLevels(s.pieces)
			ns.SetCatalogue.SetLevels(s)
		end
		if pause then pause() end
	end
end

-- WHAT: Every transmog set as { key = "tmog:<set number>", setID, name, expansion, armor, bonus = false, pieces }.
--       `items` = GAH's items ({ [itemID] = record }). An empty list when the game has no sets or no such calls.
-- WHY:  The primary appearances are the one look per slot the Sets tab shows; a set's full source list repeats each
--       look for many items. `pause` (optional) is called after each set, and may wait for the next frame (#45).
function Tmog.Read(items, pause)
	local out = {}
	for _, info in ipairs(Visible()) do
		local pieces = {}
		for _, look in ipairs(Ask(C_TransmogSets, "GetSetPrimaryAppearances", info.setID) or {}) do
			-- WHAT: `appearanceID` here is a source number, despite its name (#39).
			look = Plain(look, "table")
			local sourceID = look and Plain(look.appearanceID, "number")
			local piece = sourceID and PieceOf(sourceID, items or {})
			if piece then pieces[#pieces + 1] = piece end
		end
		-- WHAT: A set with no readable piece is left out. WHY: It would show as an empty tile that can't be finished.
		if #pieces > 0 then
			FillLevels(pieces)
			out[#out + 1] = { key = "tmog:" .. info.setID, setID = info.setID, name = NameOf(info), bonus = false,
				expansion = Plain(info.expansionID, "number"), armor = Tmog.ArmorOf(info.classMask), pieces = pieces }
		end
		if pause then pause() end
	end
	return out
end
