-- Collector's Codex: the people on the cards (PRD-004 #53).
-- WHAT: Which finished sets give a card, and who the card shows: a role, one short line and a painting for each set.
-- WHY:  Kept apart from the Cards tab, so a person is added with one entry here and one picture in media/cards.
local _, ns = ...

local People = {}
ns.People = People

-- WHAT: The fewest items a set needs to give a card. WHY: Owner, 2026-12-30: a card for a set of a few items would be a
--       mistake; a card should feel earned.
People.MIN_ITEMS = 5

-- WHAT: The people by set key: role, line, and `art`, the painting's file name (media/cards/<art>.jpg).
-- WHY:  The key, not the name: two sets can share a name (Zephrali cloth and leather). Roles, never personal names, as the
--       repository is public.
People.LIST = {
	["stem:Acolyte's:1:1"] = { role = "The Whispering Acolyte", line = "The voices agreed, for once. That was new.", art = "acolyte-s" },
	["stem:Apprentice's:1:1"] = { role = "The Bold Apprentice", line = "Has read almost half of the warning.", art = "apprentice-s" },
	["stem:Zephrali:2:14"] = { role = "The Isle Runner", line = "Knows every path on Zephras Isle, and two shortcuts.", art = "zephrali-leather" },
	["stem:Zephrali:1:14"] = { role = "The Tide Reader", line = "Says it will be wet. Has never been wrong.", art = "zephrali-cloth" },
	["stem:Burnt Leather:2:8"] = { role = "The Fire Dancer", line = "The armor was not burnt when it was bought.", art = "burnt-leather" },
	["stem:Handstitched Leather:2:8"] = { role = "The Camp Tanner", line = "Every stitch is a thank-you to the hunt.", art = "handstitched-leather" },
	["stem:Patchwork:1:7"] = { role = "The Scrap Trader", line = "Nothing matches. Everything is for sale.", art = "patchwork" },
	["stem:Light Mail:3:10"] = { role = "The Gate Guard", line = "Nobody has got past. Nobody has tried.", art = "light-mail" },
	["stem:Light Chain:3:10"] = { role = "The Night Watch", line = "Awake since Tuesday. Probably.", art = "light-chain" },
	["stem:Rusted Chain:3:5"] = { role = "The Shore Salvager", line = "It was at the bottom of the sea. It still smells like it.", art = "rusted-chain" },
	["stem:Tarnished Chain:3:5"] = { role = "The Hopeful Recruit", line = "Polished it for an hour. This is the good side.", art = "tarnished-chain" },
	["stem:Flimsy Chain:3:2"] = { role = "The Bridge Keeper", line = "The toll is one copper, or a good story.", art = "flimsy-chain" },
	["stem:Loose Chain:3:7"] = { role = "The Reluctant Guard", line = "You can hear this one coming. That is the idea.", art = "loose-chain" },
	["stem:Worn Mail:3:11"] = { role = "The Old Caravaneer", line = "Forty years on the road. Still turns left at the wrong tree.", art = "worn-mail" },
	["stem:Cracked Leather:2:5"] = { role = "The Dry Well Digger", line = "It is down there somewhere. So is the shovel.", art = "cracked-leather" },
	["stem:Dirty Leather:2:5"] = { role = "The Pig Herder", line = "The pigs are cleaner. Ask them.", art = "dirty-leather" },
	["stem:Ragged Leather:2:2"] = { role = "The Fence Jumper", line = "Every tear has a dog behind it.", art = "ragged-leather" },
	["stem:Rough Leather:2:10"] = { role = "The Trail Cook", line = "It is stew. Please stop asking.", art = "rough-leather" },
	["stem:Tanned Leather:2:17"] = { role = "The Young Ranger", line = "Followed the tracks all day. They were mine.", art = "tanned-leather" },
	["stem:Worn Leather:2:6"] = { role = "The Ferry Hand", line = "Two coppers to cross. Three to cross quietly.", art = "worn-leather" },
	["stem:Flax:1:5"] = { role = "The Newly Risen", line = "Missed breakfast. By eleven years.", art = "flax" },
	["stem:Frayed:1:2"] = { role = "The Lost Scholar", line = "The map is right. The world is wrong.", art = "frayed" },
	["stem:Knitted:1:10"] = { role = "The Wool Seller", line = "The sheep has a name. The jumper does too.", art = "knitted" },
	["stem:Tattered Cloth:1:5"] = { role = "The Barn Sleeper", line = "Best bed in the county. Mind the goat.", art = "tattered-cloth" },
	["stem:Thin Cloth:1:5"] = { role = "The Winter Optimist", line = "It will warm up. Any day now.", art = "thin-cloth" },
}

-- WHAT: The person for a set, or nil when nobody has been written for it yet.
-- WHY:  The set key decides alone, so a set shows the same person every time and to everyone.
function People.Of(s) return People.LIST[s.key] end

-- WHAT: True when a set gives a card: finished by the Album's own count, and big enough.
-- WHY:  Asked fresh each time and never saved, so a card can only come from a set that is finished now (PRD-004).
function People.GivesCard(s)
	return s.total > 0 and s.collected >= s.total and #s.pieces >= People.MIN_ITEMS
end
