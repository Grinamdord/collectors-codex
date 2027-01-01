-- WHAT: Plays matches of one kind of player against one opponent and prints "won lost drawn". Started by win-rates.js, which
--       gives TEST_ARGS: the opponent's number, the player's number, how many matches, and how many of the same pair came
--       before them in other processes. Without arguments it prints the names of all opponents and players.
-- WHY:  PRD-004 #59: the difficulty is measured with the addon's own rules and opponents, not a copy of them.
local Test = dofile(TEST_DIR .. "harness.lua")
local ns = Test.Namespace { RegisterPage = function() end }
for _, f in ipairs({ "SetCatalogue", "Grades", "Zones", "Album", "People", "CardRules", "CardMatch", "CardOpponent", "CardNpcs" }) do
	assert(loadfile(ADDON_DIR .. f .. ".lua"))("CollectorsCodex", ns)
end
local M, O, R = ns.CardMatch, ns.CardOpponent, math.random

-- WHAT: Every opponent in the game, then trial ones that exist only here. WHY: The trial ones show what hard play and each
--       armour type are worth. No plate: its cheapest set costs 4 points, so five of them don't fit any budget yet.
local foes = {}
for _, foe in ipairs(O.LIST) do foes[#foes + 1] = foe end
for armor, name in ipairs({ "cloth", "leather", "mail" }) do
	foes[#foes + 1] = { name = "Trial: hard " .. name, budget = 5, armor = armor, tries = 5, hard = true }
end

-- WHAT: The players: the highest set level and how many hands they choose from, whether every second card is Silver, and
--       whether they look at replies. WHY: A new player, ones with the sets of the next two level groups (#67), one with all sets that have a person of their own, and the same one playing well.
local PLAYERS = {
	{ name = "new player", level = 10, tries = 1 },
	{ name = "to level 20", level = 20, tries = 10 },
	{ name = "to level 30", level = 30, tries = 10 },
	{ name = "30, thinks", level = 30, tries = 10, hard = true },
	{ name = "50, thinks", level = 50, tries = 10, hard = true },
	{ name = "counts flips", level = 60, tries = 40, silver = true },
	{ name = "thinks ahead", level = 60, tries = 40, silver = true, hard = true },
}

local foeNo, playerNo, matches, before = TEST_ARGS:match("^(%d+) (%d+) (%d+) (%d+)$")
if not foeNo then
	for _, foe in ipairs(foes) do print("foe " .. foe.name .. " (" .. foe.budget .. " points)") end
	for _, p in ipairs(PLAYERS) do print("player " .. p.name) end
	return
end
local foe, player = foes[tonumber(foeNo)], PLAYERS[tonumber(playerNo)]

-- WHAT: The painted sets, made from their keys ("...:armour:level"), in a fixed order.
-- WHY:  The people list is in the repository, so no saved game data is needed.
local keys, sets, mine = {}, {}, {}
for key in pairs(ns.People.LIST) do keys[#keys + 1] = key end
table.sort(keys)
for i, key in ipairs(keys) do
	local armor, level = key:match(":(%d):(%d+)$")
	armor, level = math.floor(tonumber(armor)), math.floor(tonumber(level))
	local s = { key = key, name = key, armor = armor, total = 5, collected = 0, minLevel = level, maxLevel = level, pieces = {} }
	for p = 1, 5 do s.pieces[p] = { id = p, rl = level } end
	sets[i] = s
	if level <= player.level then
		local card = ns.CardRules.Of(key, level, armor, player.silver and i % 2 == 0 and "Silver" or "Bronze")
		card.set = s
		mine[#mine + 1] = card
	end
end

-- WHAT: The sets with a shared person, which opponents may use too: how many there are per armour type and ten levels, as
--       counted in the owner's game data on 2026-12-31, with made-up names, spread over the ten levels.
-- WHY:  #55: an opponent's hand comes from all sets, not only the 25 with a person of their own. The player's cards stay
--       those 25, which are sets a real player has finished. A card's numbers need only a key and a level.
for armor, counts in ipairs({ { 24, 21, 17, 28, 16, 55 }, { 24, 25, 17, 18, 20, 51 }, { 21, 14, 20, 20, 19, 48 }, { 0, 0, 0, 11, 21, 48 } }) do
	for group, n in ipairs(counts) do for i = 1, n do
		local level = group * 10 - i % 10
		local s = { key = "stem:Made up " .. i .. ":" .. armor .. ":" .. level, name = "Made up", armor = armor, total = 5, collected = 0, minLevel = level, maxLevel = level, pieces = {} }
		for p = 1, 5 do s.pieces[p] = { id = p, rl = level } end
		sets[#sets + 1] = s
	end end
end

-- WHAT: Nearly no luck for the player who counts flips. WHY: An easy opponent's luck makes him miss things; the player's
--       only has to choose between equal moves.
local function Steady() return R() * 0.02 end

-- WHAT: The opponent's cards, made once. WHY: Making them anew for each match took longer than playing it.
local theirs = O.Cards(sets, foe)
local won, started = { [0] = 0, 0, 0 }, { 0, 0 }
for g = 1, tonumber(matches) do
	-- WHAT: An opponent's own zone; trial ones have none, so the zones take turns, going on where the process before stopped.
	--       The sides take turns to start, match by match.
	-- WHY:  In the game chance decides who starts. Once the side changed only after all zones had a turn, and with more zones
	--       than matches in a process the player always started (incident-010).
	local zone = O.Zone(foe) or M.ZONES[(before + g - 1) % #M.ZONES + 1]
	local first = (g - 1) % 2 + 1
	started[first] = started[first] + 1
	local m = M.New(O.Hand(mine, O.BUDGET, player.tries, R, zone), O.Hand(theirs, foe.budget, foe.tries, R, nil, O.Own(foe)), M.Tiles(zone.armor, R), first, zone)
	while not m.over do
		if m.tie then M.Replay(m)
		elseif m.turn == 1 then M.Place(m, 1, O.Move(m, 1, player.hard and R or Steady, player.hard))
		else M.Place(m, 2, O.Move(m, 2, R, foe.hard)) end
	end
	won[m.over] = won[m.over] + 1
end
print("result " .. won[1] .. " " .. won[2] .. " " .. won[0])
print("started " .. started[1] .. " " .. started[2])
