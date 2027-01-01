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

-- WHAT: The people who stand in for every other set (#55): `armor` (1 cloth to 4 plate), `group` (1 to 6, ten levels each, the
--       same as a card's cost), role, line and `art` as above. To add one, add an entry here and its picture.
-- WHY:  There are over 500 sets; about 30 shared people give them all a painting. Pictures grow grander with the level.
People.SHARED = {
	{ armor = 1, group = 1, role = "The Kite Mender", line = "It flew once. So did he.", art = "kite-mender" },
	{ armor = 1, group = 2, role = "The Mushroom Taster", line = "Nine are safe. She is waiting on the tenth.", art = "mushroom-taster" },
	{ armor = 1, group = 3, role = "The Fortune Teller", line = "She saw you coming. She hid the good chairs.", art = "fortune-teller" },
	{ armor = 1, group = 4, role = "The Storm Student", line = "He can start the rain. Stopping it is next year.", art = "storm-student" },
	{ armor = 1, group = 4, role = "The Forbidden Librarian", line = "The book is overdue. The book disagrees.", art = "forbidden-librarian" },
	{ armor = 1, group = 5, role = "The Ember Scholar", line = "Died of curiosity. Came back with notes.", art = "ember-scholar" },
	{ armor = 1, group = 6, role = "The Star Thief", line = "One star is missing. Do not ask.", art = "star-thief" },
	{ armor = 1, group = 6, role = "The Frost Magistrate", line = "Order in the court. Or ice in the court.", art = "frost-magistrate" },
	{ armor = 1, group = 6, role = "The Shadow Oracle", line = "Her shadow left early. It knows something.", art = "shadow-oracle" },
	{ armor = 2, group = 1, role = "The Berry Thief", line = "The bear would like a word.", art = "berry-thief" },
	{ armor = 2, group = 2, role = "The Pathfinder", line = "That tree again. It must be following her.", art = "pathfinder" },
	{ armor = 2, group = 3, role = "The River Scout", line = "Nice log. It just blinked.", art = "river-scout" },
	{ armor = 2, group = 4, role = "The Rooftop Courier", line = "Always delivers. Sometimes in pieces.", art = "rooftop-courier" },
	{ armor = 2, group = 5, role = "The Wolf Speaker", line = "The wolves held a vote. He lost.", art = "wolf-speaker" },
	{ armor = 2, group = 6, role = "The Grove Warden", line = "Put the axe down. They are listening.", art = "grove-warden" },
	{ armor = 2, group = 6, role = "The Night Blade", line = "You were not meant to see this card.", art = "night-blade" },
	{ armor = 2, group = 6, role = "The Beast Dancer", line = "The raptor leads. Always let it lead.", art = "beast-dancer" },
	{ armor = 3, group = 1, role = "The Well Keeper", line = "He sent down a bucket. Something sent back a note.", art = "well-keeper" },
	{ armor = 3, group = 2, role = "The Toll Collector", line = "Two coppers to cross. The goat pays too.", art = "toll-collector" },
	{ armor = 3, group = 3, role = "The Boar Rider", line = "She has asked the boar to stop. Twice.", art = "boar-rider" },
	{ armor = 3, group = 4, role = "The Lighthouse Captain", line = "Something out there is blinking back.", art = "lighthouse-captain" },
	{ armor = 3, group = 5, role = "The Lightning Tamer", line = "It sits. It does not stay.", art = "lightning-tamer" },
	{ armor = 3, group = 6, role = "The Dragon Hunter", line = "He is looking for the footprint. He is standing in it.", art = "dragon-hunter" },
	{ armor = 3, group = 6, role = "The Thunder Chief", line = "When she whispers, windows break.", art = "thunder-chief" },
	{ armor = 3, group = 6, role = "The Deep Ranger", line = "The tracks go down. So does he.", art = "deep-ranger" },
	{ armor = 4, group = 4, role = "The Siege Smith", line = "This is the small one.", art = "siege-smith" },
	{ armor = 4, group = 5, role = "The Bridge Champion", line = "Undefeated on this bridge. The goat was a draw.", art = "bridge-champion" },
	{ armor = 4, group = 6, role = "The Dawn Knight", line = "Up before the sun. The sun has noticed.", art = "dawn-knight" },
	{ armor = 4, group = 6, role = "The Grave Marshal", line = "Retired twice. The grave sent him back.", art = "grave-marshal" },
	{ armor = 4, group = 6, role = "The Mountain Guardian", line = "They had a staring contest. The mountain blinked.", art = "mountain-guardian" },
}
-- WHAT: Marks them as shared. WHY: Their cards go by the set's name, as many cards show the same person; set here so that no
--       entry can forget it.
for _, p in ipairs(People.SHARED) do p.shared = true end

-- WHAT: The shared person for a set: those of its armour type in the level group nearest to its own (the lower one on a tie),
--       and of these the one its key's hash points at. nil for a set without an armour type.
-- WHY:  Only the set's key and level decide, so every player sees the same person. No plate is made below level 31, but a
--       set there would still get somebody.
local function Shared(s)
	-- WHAT: Kept on the set, like its level. WHY: An opponent's hand asks about over 100 sets, and each hash takes many steps.
	if s.person then return s.person end
	local group, near, best = ns.CardRules.Cost(ns.Album.SetLevel(s)), {}, nil
	for _, p in ipairs(People.SHARED) do
		if p.armor == s.armor then
			local off = math.abs(p.group - group)
			if not best or off < best then near, best = {}, off end
			-- WHAT: A group as far off on the other side is left out. WHY: The list runs from low to high, so the first is the lower.
			if off == best and (not near[1] or near[1].group == p.group) then near[#near + 1] = p end
		end
	end
	if #near == 0 then return nil end
	-- WHAT: "person:" before the key. WHY: The card's numbers come from the key's hash too; the two shouldn't go together.
	s.person = near[ns.Grades.Hash("person:" .. s.key) % #near + 1]
	return s.person
end

-- WHAT: The person for a set: its own, else a shared one; nil only without an armour type.
-- WHY:  The set decides alone, so it shows the same person every time and to everyone.
function People.Of(s) return People.LIST[s.key] or Shared(s) end

-- WHAT: True when a set has items enough for a card, finished or not.
-- WHY:  The Cards tab, the set popup and the opponents ask it too; one check, so the limit means the same everywhere.
function People.BigEnough(s) return #s.pieces >= People.MIN_ITEMS end

-- WHAT: True when a set gives a card: finished by the Album's own count, and big enough.
-- WHY:  Asked fresh each time and never saved, so a card can only come from a set that is finished now (PRD-004).
function People.GivesCard(s)
	return s.total > 0 and s.collected >= s.total and People.BigEnough(s)
end
