-- Collector's Codex: the luck score for set pieces dropped by a rare or a boss.
-- WHAT: When a set piece drops from a named rare or boss, compares the kills it took (from GAH's count of looted
--       kills) with the expected number (how many items ATT lists for that mob) and saves "lucky", "about as
--       expected" or "unlucky". Also adds the Codex line (grade and luck) under item tooltips everywhere.
-- WHY:  Issue #9, PRD story 22: a lucky or cursed drop is remembered. Owner, 2026-12-21: ATT has no drop rates, so the
--       expected kills are the size of the mob's loot list in ATT's source paths, as if one listed item drops per kill.
--       Kills come from GAH (read-only, through GahBridge); the mob comes from the loot window (#2: GetLootSourceInfo).
local _, ns = ...
local Luck = {}
ns.Luck = Luck

-- WHAT: Seconds a looted item's mob is remembered. WHY: The "You receive loot:" line follows the loot window within
--       moments; a minute also covers a loot window left open before the item is clicked.
local SOURCE_AGE = 60
-- WHAT: Last parts of a dungeon path that name no single mob. WHY: "Zone Drop" comes from any mob of the dungeon, and
--       "Common Boss Drop" from any of its bosses, so neither has a kill count to compare.
local NOT_A_MOB = { ["Zone Drop"] = true, ["Zone Drops"] = true, ["Common Boss Drop"] = true }

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The " > " parts of a source path, trimmed. WHY: GAH saves ATT's headers joined with " > ".
local function Parts(line)
	local out = {}
	for part in (line .. " > "):gmatch("(.-) > ") do out[#out + 1] = (part:gsub("^%s+", ""):gsub("%s+$", "")) end
	return out
end

-- WHAT: The mob a source path names, when it is a rare ("Dun Morogh > Rare > Hammerspine") or a dungeon or raid boss
--       ("Dungeons & Raids > Scholomance > Darkmaster Gandling"); nil for anything else.
-- WHY:  Only rares and bosses get a luck score (PRD story 22). A dungeon path's last part can also be a wing ("Service
--       Entrance"); Luck.Path only accepts a path whose mob is the one actually looted, which rules wings out.
function Luck.MobOf(line)
	if type(line) ~= "string" then return nil end
	local p = Parts(line)
	if #p >= 2 and p[#p - 1] == "Rare" then return p[#p] end
	if #p == 3 and p[1] == "Dungeons & Raids" and not NOT_A_MOB[p[3]] then return p[3] end
	return nil
end

-- WHAT: The piece's source path that names `mobName` (case ignored), or nil.
-- WHY:  The piece counts as this mob's drop only when ATT lists it under that mob; a set piece looted from trash or
--       from another boss gets no luck score.
function Luck.Path(p, mobName)
	if type(mobName) ~= "string" or mobName == "" or type(p) ~= "table" or type(p.from) ~= "table" then return nil end
	local want = mobName:lower()
	for _, line in ipairs(p.from) do
		local mob = Luck.MobOf(line)
		if mob and mob:lower() == want then return line end
	end
	return nil
end

-- WHAT: How many items share each rare or boss path: { [path] = count }, from item records with `from` lists.
-- WHY:  The owner's chosen estimate: a mob listing 17 items is expected to need about 17 kills for a given one.
function Luck.ListSizes(items)
	local sizes = {}
	for _, it in pairs(items or {}) do
		if type(it) == "table" and type(it.from) == "table" then
			for _, line in ipairs(it.from) do
				if Luck.MobOf(line) then sizes[line] = (sizes[line] or 0) + 1 end
			end
		end
	end
	return sizes
end

-- WHAT: The expected kills for a path: its loot-list size, never below 1.
function Luck.Expected(path, sizes) return math.max(1, (sizes and sizes[path]) or 1) end

-- WHAT: The kills this drop took: GAH's count now minus its count at this piece's last drop from the same mob; every
--       counted kill for a first drop (or one from another mob). nil when it can't be told (no kills counted, or GAH's
--       count hasn't moved since the last drop, i.e. it missed this kill or was reset).
-- WHY:  GAH keeps one running count per mob, so the Codex saves the count at each drop to measure the next one.
function Luck.KillsTaken(killsNow, last, npc)
	if type(killsNow) ~= "number" or killsNow < 1 then return nil end
	if last and last.npc == npc and type(last.k) == "number" then
		if killsNow > last.k then return killsNow - last.k end
		return nil
	end
	return killsNow
end

-- WHAT: The verdict: "first kill!" for one kill, "lucky" at half the expected kills or fewer, "unlucky" at double or
--       more, otherwise "about as expected". WHY: Owner's wording (2026-12-21).
function Luck.Verdict(kills, expected)
	if kills == 1 then return "first kill!" end
	if kills * 2 <= expected then return "lucky" end
	if kills >= expected * 2 then return "unlucky" end
	return "about as expected"
end

-- WHAT: The full luck sentence for a saved record: "dropped in 3 kills, expected 20: lucky".
function Luck.Text(r)
	return "dropped in " .. r.n .. (r.n == 1 and " kill" or " kills") .. ", expected " .. r.e .. ": " .. r.v
end

-- WHAT: The short form for narrow places: the verdict, "as expected" for "about as expected".
function Luck.Word(r) return r.v == "about as expected" and "as expected" or r.v end

-- WHAT: The NPC number in a creature GUID ("Creature-0-<server>-<instance>-<zone>-<npcID>-<spawn>"), nil otherwise.
-- WHY:  GAH keeps its kill counts by NPC number; players, chests and herbs have no count.
function Luck.NpcOf(guid)
	if type(guid) ~= "string" then return nil end
	local kind, npc = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
	if kind == "Creature" or kind == "Vehicle" then return tonumber(npc) end
	return nil
end

-- ---------------------------------------------------------------------------------------------
-- Saved luck and the record made at a drop
-- ---------------------------------------------------------------------------------------------

-- WHAT: The saved luck records: { [itemID] = { npc, k = GAH's kill count at the drop, n = kills it took,
--       e = expected kills, v = verdict, at = when, path } }, the latest drop of each piece.
-- WHY:  Kept in the Codex's own saved data (never GAH's), so a drop's luck is remembered after a reload.
function Luck.DB()
	local db = ns.InitDB()
	db.luck = db.luck or {}
	return db.luck
end

-- WHAT: The saved luck of a piece, or nil.
function Luck.Of(itemID) return itemID and Luck.DB()[itemID] or nil end

local sizesCache -- WHAT: { at = GAH's scan time, sizes }. WHY: Counting ~10,000 items' paths is done once per scan.

-- WHAT: The loot-list sizes from GAH's item scan, recounted when GAH rescans. Empty without a scan.
function Luck.Sizes()
	local at = ns.GahBridge.ItemsScannedAt()
	if not sizesCache or sizesCache.at ~= at then
		sizesCache = { at = at, sizes = Luck.ListSizes((ns.GahBridge.Items())) }
	end
	return sizesCache.sizes
end

-- WHAT: Makes and saves the luck of a dropped set piece `p` (a catalogue piece with `from` paths), or returns nil
--       when it isn't a rare or boss drop or the kills can't be told. `src` = { npc, name, kills } from Luck.Capture.
-- WHY:  PRD story 22; pieces from other sources show no luck score (#9's acceptance criteria).
function Luck.Record(itemID, p, src, at, sizes)
	if not src or not src.npc then return nil end
	local path = Luck.Path(p, src.name)
	if not path then return nil end
	local kills = Luck.KillsTaken(src.kills, Luck.Of(itemID), src.npc)
	if not kills then return nil end
	local e = Luck.Expected(path, sizes or Luck.Sizes())
	local r = { npc = src.npc, k = src.kills, n = kills, e = e, v = Luck.Verdict(kills, e), at = at, path = path }
	Luck.DB()[itemID] = r
	return r
end

-- ---------------------------------------------------------------------------------------------
-- The loot window: which mob each item came from
-- ---------------------------------------------------------------------------------------------

local sources = {} -- WHAT: { [itemID] = { npc, name, t } } for items seen in a loot window lately.

-- WHAT: Notes the mob behind every item in the open loot window, with its name when it is the current target.
-- WHY:  The loot chat line names only the item; GetLootSourceInfo (#2) gives the corpse it came from. The loot window
--       has no mob names, so the target's name is used when the corpse is the target (the usual case).
local function OnLootReady()
	if not (GetNumLootItems and GetLootSlotLink and GetLootSourceInfo) then return end
	local targetGUID = UnitGUID and UnitGUID("target")
	local targetName = targetGUID and UnitName and UnitName("target")
	for slot = 1, GetNumLootItems() do
		local link = GetLootSlotLink(slot)
		local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
		if id then
			-- WHAT: The first creature among the slot's sources. WHY: Area loot can list several corpses; one is enough.
			local src = { GetLootSourceInfo(slot) }
			for i = 1, #src, 2 do
				local npc = Luck.NpcOf(src[i])
				if npc then
					sources[id] = { npc = npc, name = (src[i] == targetGUID) and targetName or nil, t = GetTime() }
					break
				end
			end
		end
	end
end
Luck._OnLootReady = OnLootReady -- WHAT: For the tests. WHY: The loot window is tested without the game.

-- WHAT: What a drop needs for its luck, read the moment the loot line arrives: { npc, name, kills } or nil.
--       The name is the target's, else GAH's saved name for the mob.
-- WHY:  Read at once, not after combat: more kills of the same mob before grading would skew the count.
function Luck.Capture(itemID)
	local s = sources[itemID]
	if not s or GetTime() - s.t > SOURCE_AGE then return nil end
	local kills, gahName = ns.GahBridge.MobKills(s.npc)
	return { npc = s.npc, name = s.name or gahName, kills = kills }
end

-- ---------------------------------------------------------------------------------------------
-- The Codex line under item tooltips
-- ---------------------------------------------------------------------------------------------

-- WHAT: The Codex line for an item: its grade, how it was obtained and when, then its luck; nil when ungraded.
-- WHY:  One line in every item tooltip (owner, 2026-12-21: "item tooltip anywhere"), the same text as the set page's.
function Luck.TooltipLine(itemID)
	local r = ns.Grades and ns.Grades.Of(itemID)
	if not r or not ns.SetPage then return nil end
	local l = Luck.Of(itemID)
	return ns.SetPage.TooltipLine({ grade = ns.Grades.Text(r), obtained = ns.Grades.SOURCES[r.src] or r.src, at = r.best,
		luck = l and Luck.Text(l) or nil })
end

-- WHAT: Adds the Codex line to one item tooltip. WHY: Called by the game's tooltip post-call for every item tooltip.
local function AddLine(tooltip, data)
	local id = type(data) == "table" and data.id
	-- WHAT: Values the 12.x client marks as secret can't be read. WHY: PRD: secret values are ignored.
	if issecretvalue and issecretvalue(id) then return end
	if type(id) ~= "number" then return end
	local line = Luck.TooltipLine(id)
	if line then tooltip:AddLine(line, 1, 0.82, 0) end
end
Luck._AddLine = AddLine -- WHAT: For the tests.

-- WHAT: Hooks item tooltips with the modern post-call, when the client has it; `Luck.hooked` says so.
-- WHY:  The post-call is the hook GAH uses on Forever; the old OnTooltipSetItem taints bag buttons. The set page
--       reads `hooked` so it doesn't add the same line twice. pcall: a Codex bug must never break the game's tooltip.
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data) pcall(AddLine, tooltip, data) end)
	Luck.hooked = true
end

local events = CreateFrame("Frame")
events:RegisterEvent("LOOT_READY")
-- WHAT: In pcall. WHY: Reading the loot window must never error while the player loots.
events:SetScript("OnEvent", function() pcall(OnLootReady) end)
