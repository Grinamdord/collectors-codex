-- Collector's Codex: levelling zones and their level ranges, for the Album's level filter.
-- WHAT: The classic levelling zones with their usual level ranges, and the zones suggested for a level range.
-- WHY:  Set pieces drop in many zones but are grouped by level (owner, 2026-12-07: "set pieces usually drop from
--       multiple zones but are grouped together by level"), so the Album filters by level range and names the zones
--       that fit it. The ranges are the well-known classic ones; the game has no reliable call for them on Forever
--       (its map levels follow modern level scaling). Forever-only zones can be added here once their ranges are known.
local _, ns = ...
local Zones = {}
ns.Zones = Zones

-- WHAT: { name, lowest level, highest level }, both continents together.
local LIST = {
	{ "Dun Morogh", 1, 10 }, { "Elwynn Forest", 1, 10 }, { "Tirisfal Glades", 1, 10 },
	{ "Durotar", 1, 10 }, { "Mulgore", 1, 10 }, { "Teldrassil", 1, 10 },
	{ "Loch Modan", 10, 20 }, { "Silverpine Forest", 10, 20 }, { "Westfall", 10, 20 },
	{ "Darkshore", 10, 20 }, { "The Barrens", 10, 25 },
	{ "Redridge Mountains", 15, 25 }, { "Stonetalon Mountains", 15, 27 },
	{ "Duskwood", 18, 30 }, { "Ashenvale", 18, 30 },
	{ "Hillsbrad Foothills", 20, 30 }, { "Wetlands", 20, 30 }, { "Thousand Needles", 25, 35 },
	{ "Alterac Mountains", 30, 40 }, { "Arathi Highlands", 30, 40 }, { "Desolace", 30, 40 },
	{ "Stranglethorn Vale", 30, 45 }, { "Badlands", 35, 45 }, { "Swamp of Sorrows", 35, 45 },
	{ "Dustwallow Marsh", 35, 45 },
	{ "The Hinterlands", 40, 50 }, { "Feralas", 40, 50 }, { "Tanaris", 40, 50 }, { "Searing Gorge", 43, 50 },
	{ "Blasted Lands", 45, 55 }, { "Azshara", 45, 55 }, { "Felwood", 48, 55 }, { "Un'Goro Crater", 48, 55 },
	{ "Burning Steppes", 50, 58 }, { "Western Plaguelands", 51, 58 }, { "Eastern Plaguelands", 53, 60 },
	{ "Winterspring", 53, 60 }, { "Silithus", 55, 60 }, { "Deadwind Pass", 55, 60 },
}

-- WHAT: The Album's level ranges, ten levels each, from 1 up to the game's max level: { {1, 10}, {11, 20}, ... }. The
--       last range ends at the max level, so it can be shorter (81-85 for a max of 85). Forever: 1-10 ... 51-60.
-- WHY:  Ten levels is narrow enough that each range names a handful of zones. Asked each time instead of fixed,
--       because Retail's max level (90 today) is the game's own and rises with an expansion (PRD-003 #41).
function Zones.Ranges()
	local max = ns.Game.MaxLevel()
	local out = {}
	for lo = 1, max, 10 do out[#out + 1] = { lo, math.min(lo + 9, max) } end
	return out
end

-- WHAT: A zone's level range by name (case ignored): lowest, highest; nil when the zone isn't in the list.
-- WHY:  The Here page (#7) lists world-drop sets that fit the current zone's levels. Cities, dungeons and Forever-only
--       zones aren't in the list, so they return nil and the page shows only sets whose source names the zone.
function Zones.Range(name)
	if type(name) ~= "string" then return nil end
	local want = name:lower()
	for _, z in ipairs(LIST) do
		if z[1]:lower() == want then return z[2], z[3] end
	end
	return nil
end

-- WHAT: The zones suggested for a level range: those sharing at least 2 levels with it, lowest first.
-- WHY:  A zone that only touches the range's edge (Loch Modan 10–20 for 1–10) isn't where that range levels.
function Zones.ForRange(lo, hi)
	local out = {}
	for _, z in ipairs(LIST) do
		if math.min(z[3], hi) - math.max(z[2], lo) >= 2 then out[#out + 1] = z end
	end
	table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
	local names = {}
	for i, z in ipairs(out) do names[i] = z[1] end
	return names
end
