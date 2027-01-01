-- Collector's Codex: the NPCs who play cards, know who does, or drop their card (PRD-004 #62 to #65).
-- WHAT: One list of NPCs, with the opponents' character cards; asking the targeted one (/codex ask, or the button on the Cards tab); which opponents were found,
--       which hints were given and which character cards were won; and the Opponents view of the Cards tab.
-- WHY:  PRD-004: opponents are found by exploring. An NPC is known by its number, so this works in every language. Adding
--       one takes one entry here (story 54).
local _, ns = ...

-- WHAT: Nothing here on Retail. WHY: No card game there, and the NPCs are Forever's.
if ns.Game.IsRetail() then return end

local Npcs = {}
ns.CardNpcs = Npcs

-- WHAT: The list. Everyone has `npc` (the number in the game's own ID), `name`, `zone`, `place`, `side` ("Alliance", "Horde"
--       or "Both") and `say`, the answer in character. Then either
--       - a player of cards: `id` (results and finds are saved under it, so never change it), `budget` for a hand, `armor`
--         (favourite type), `tries` (hands tried before the best is taken) and `hard` (looks at replies);
--         and `card`, the character card for beating them: `cost`, `sides`, `ability` (CardRules.ABILITIES), `line` and `art`,
--         the painting's file name (media/cards/<art>.jpg);
--       - an `enemy`: `id` and `card` as above and no `say`, as enemies aren't asked. Its first defeat gives the card
--         (CardDrop.lua); or
--       - someone with a `hint`, and `leads`, the id of the one it is about.
--       A player's zone must be one of CardMatch.ZONES, where the match is played; one who lives elsewhere names it as `board`.
--       Everyone with a card has `group`, their level group (1 is levels 1-10). A `famous` one plays only after a win against
--       somebody else of the group, and says `refuse` until then.
-- WHY:  The numbers are Forever's: from its own creature cache, from ATT's data for Forever, or from Spoken Quests' list of its NPCs. PRD-004: five points means five cards of level 1-10 sets,
--       so a new player's cards can beat William Pestle.
Npcs.LIST = {
	{ npc = 253, name = "William Pestle", zone = "Elwynn Forest", place = "Goldshire", side = "Alliance",
		say = "Mind the candles. Cards first, wax later.", id = "pestle", group = 1, budget = 5, armor = 1, tries = 1, hard = false,
		card = { cost = 1, sides = { 4, 4, 4, 4 }, ability = "candlelight", art = "william-pestle", line = "Never cheats. The candles just flicker a lot." } },
	{ npc = 240, name = "Marshal Dughan", zone = "Elwynn Forest", place = "Goldshire", side = "Alliance",
		say = "No, I have kobolds in my mine.", hint = "Follow the smell of candle wax at the inn. That one always has a deck out.", leads = "pestle" },
	{ npc = 295, name = "Innkeeper Farley", zone = "Elwynn Forest", place = "Goldshire", side = "Alliance",
		say = "I pour drinks. I don't play.", hint = "A deck was stolen from my bar last week. The tracks went south-west, and they were gnoll tracks.", leads = "hogger" },
	{ npc = 448, name = "Hogger", zone = "Elwynn Forest", place = "South-west", side = "Both", id = "hogger", enemy = true, group = 1,
		card = { cost = 1, sides = { 5, 3, 5, 3 }, ability = "rampage", art = "hogger", line = "Grrr! Hogger flip! Hogger flip EVERYTHING!" } },
	{ npc = 1375, name = "Marleth Barleybrew", zone = "Dun Morogh", place = "Brewnall Village", side = "Alliance",
		say = "Sit down. Loser says whose ale is better.", id = "marleth", group = 1, budget = 5, armor = 3, tries = 1, hard = false,
		card = { cost = 1, sides = { 4, 4, 3, 4 }, ability = "rivals", art = "marleth-barleybrew", line = "Plays best with a Thunderbrew across the table." } },
	{ npc = 1402, name = "Topper McNabb", zone = "Stormwind City", place = "The streets", side = "Alliance", board = "Elwynn Forest",
		say = "Spare a copper? No? Then spare a card.", refuse = "Shine yer armor? Cards? Not with a nobody. Beat somebody first.",
		id = "topper", famous = true, group = 1, budget = 6, armor = 2, tries = 5, hard = true,
		card = { cost = 1, sides = { 3, 3, 3, 3 }, ability = "change", art = "topper-mcnabb", line = "Every empty space is a chance to ask." } },
	{ npc = 1247, name = "Innkeeper Belm", zone = "Dun Morogh", place = "Kharanos", side = "Alliance",
		say = "Not while I'm pouring.", hint = "Go west to Brewnall Village. The Barleybrews settle everything with cards.", leads = "marleth" },
	{ npc = 6740, name = "Innkeeper Allison", zone = "Stormwind City", place = "Stormwind City", side = "Alliance",
		say = "I only count rooms.", hint = "There's a beggar in the city who asks for coppers and wins gold.", leads = "topper" },
	{ npc = 3191, name = "Cook Torka", zone = "Durotar", place = "Razor Hill", side = "Horde",
		say = "Soup needs an hour. Deal.", id = "torka", group = 1, budget = 5, armor = 2, tries = 1, hard = false,
		card = { cost = 1, sides = { 3, 4, 3, 4 }, ability = "seasoning", art = "cook-torka", line = "The secret is salt. The other secret is more salt." } },
	{ npc = 2134, name = "Mrs. Winters", zone = "Tirisfal Glades", place = "Brill", side = "Horde",
		say = "We close at six. I never lose after five.", id = "winters", group = 1, budget = 5, armor = 1, tries = 1, hard = false,
		card = { cost = 1, sides = { 3, 3, 3, 3 }, ability = "closing", art = "mrs-winters", line = "Death was no reason to close the shop." } },
	{ npc = 3205, name = "Zalazane", zone = "Durotar", place = "Echo Isles", side = "Both", id = "zalazane", enemy = true, group = 1,
		card = { cost = 1, sides = { 4, 3, 4, 4 }, ability = "hex", art = "zalazane", line = "You be playin' MY cards now, mon." } },
	{ npc = 6466, name = "Gamon", zone = "Orgrimmar", place = "The inn", side = "Horde", board = "Durotar",
		say = "Everybody knocks Gamon down. Not at this table.", refuse = "Everybody wants a piece of Gamon. Beat somebody else first.",
		id = "gamon", famous = true, group = 1, budget = 5, armor = 3, tries = 1, hard = true,
		card = { cost = 1, sides = { 4, 3, 4, 3 }, ability = "getsup", art = "gamon", line = "Still standing. Mostly." } },
	{ npc = 6928, name = "Innkeeper Grosk", zone = "Durotar", place = "Razor Hill", side = "Horde",
		say = "Rest or leave. No games.", hint = "The cook in this village deals a hand while the pot boils.", leads = "torka" },
	{ npc = 5688, name = "Innkeeper Renee", zone = "Tirisfal Glades", place = "Brill", side = "Horde",
		say = "My hands are too stiff for it.", hint = "Ask at the general goods here in Brill. She plays when the shop is quiet.", leads = "winters" },
	{ npc = 6929, name = "Innkeeper Gryshka", zone = "Orgrimmar", place = "Orgrimmar", side = "Horde",
		say = "I don't play. I sweep up after.", hint = "See the big tauren in my inn? He always gets up for another round.", leads = "gamon" },
	{ npc = 3188, name = "Master Gadrin", zone = "Durotar", place = "Sen'jin Village", side = "Horde",
		say = "The spirits forbid it.", hint = "A witch doctor on the Echo Isles hexed a deck. Take it from him.", leads = "zalazane" },
	-- Levels 11-20 (#67).
	{ npc = 332, name = "Master Mathias Shaw", zone = "Stormwind City", place = "Old Town", side = "Alliance", board = "Elwynn Forest",
		say = "I know your hand already. Play anyway.", refuse = "I have a file on everyone who matters. Yours is empty. Beat somebody.",
		id = "shaw", famous = true, group = 2, budget = 9, armor = 2, tries = 4, hard = true,
		card = { cost = 2, sides = { 4, 4, 4, 4 }, ability = "seesthrough", art = "mathias-shaw", line = "He let you win. He wanted to see your face." } },
	{ npc = 639, name = "Edwin VanCleef", zone = "Westfall", place = "The Deadmines", side = "Both", id = "vancleef", enemy = true, group = 2,
		card = { cost = 2, sides = { 4, 3, 4, 3 }, ability = "brotherhood", art = "edwin-vancleef", line = "We built your city. You still owe us for it." } },
	{ npc = 234, name = "Gryan Stoutmantle", zone = "Westfall", place = "Sentinel Hill", side = "Alliance",
		say = "The militia has no time for games.", hint = "The Defias have. Their boss deals from a ship, deep under Moonbrook.", leads = "vancleef" },
	{ npc = 3432, name = "Mankrik", zone = "The Barrens", place = "The Crossroads", side = "Horde",
		say = "My wife taught me this game. Have you seen her?", refuse = "I play only against the strong. Beat somebody, then sit down.",
		id = "mankrik", famous = true, group = 2, budget = 9, armor = 3, tries = 6, hard = true,
		card = { cost = 2, sides = { 4, 4, 4, 4 }, ability = "vengeance", art = "mankrik", line = "Everybody asks where she is. Nobody asks how he is." } },
	{ npc = 3438, name = "Kreenig Snarlsnout", zone = "The Barrens", place = "The Razormane camps, in the east", side = "Both", id = "kreenig", enemy = true, group = 2,
		card = { cost = 2, sides = { 4, 3, 3, 4 }, ability = "bristles", art = "kreenig-snarlsnout", line = "Plays alone. Nobody will sit next to him." } },
	{ npc = 3338, name = "Sergra Darkthorn", zone = "The Barrens", place = "The Crossroads", side = "Horde",
		say = "I hunt. I don't gamble.", hint = "A Razormane chief east of here has cards stuck in his bristles. Hunt him.", leads = "kreenig" },
	-- Levels 21-30 (#67).
	{ npc = 2784, name = "King Magni Bronzebeard", zone = "Ironforge", place = "The High Seat", side = "Alliance", board = "Dun Morogh",
		say = "Aye, the crown stays on. Deal!", refuse = "A king cannae play just anyone, lad or lass. Beat somebody first!",
		id = "magni", famous = true, group = 3, budget = 9, armor = 3, tries = 2, hard = true,
		card = { cost = 3, sides = { 4, 3, 4, 4 }, ability = "mountain", art = "magni-bronzebeard", line = "Always sits in the middle. It's his mountain." } },
	{ npc = 289, name = "Abercrombie", zone = "Duskwood", place = "The shack by Raven Hill Cemetery", side = "Alliance",
		say = "A visitor! Sit. Don't touch the thread.", id = "abercrombie", group = 3, budget = 11, armor = 1, tries = 3, hard = false,
		card = { cost = 3, sides = { 4, 4, 3, 4 }, ability = "parts", art = "abercrombie", line = "He sewed this deck himself. Don't ask from what." } },
	{ npc = 265, name = "Madame Eva", zone = "Duskwood", place = "Darkshire", side = "Alliance",
		say = "My cards are for other things.", hint = "They show me a lonely man by the graves. He stitches, and he deals.", leads = "abercrombie" },
	{ npc = 522, name = "Mor'Ladim", zone = "Duskwood", place = "Raven Hill Cemetery", side = "Both", id = "morladim", enemy = true, group = 3,
		card = { cost = 3, sides = { 4, 3, 4, 3 }, ability = "restless", art = "mor-ladim", line = "He walks at night. He isn't looking for a game." } },
	{ npc = 3057, name = "Cairne Bloodhoof", zone = "Thunder Bluff", place = "The High Rise", side = "Horde", board = "The Barrens",
		say = "Sit, young one. There is always time for a game.", refuse = "Patience. Test yourself against others, then come back to me.",
		id = "cairne", famous = true, group = 3, budget = 9, armor = 3, tries = 2, hard = true,
		card = { cost = 3, sides = { 4, 4, 4, 4 }, ability = "endurance", art = "cairne-bloodhoof", line = "He waited longer for a home than for your move." } },
	{ npc = 2216, name = "Apothecary Lydon", zone = "Hillsbrad Foothills", place = "Tarren Mill", side = "Horde",
		say = "Do have a drink while I deal.", id = "lydon", group = 3, budget = 7, armor = 2, tries = 1, hard = true,
		card = { cost = 3, sides = { 3, 4, 3, 4 }, ability = "brew", art = "apothecary-lydon", line = "The bigger they are, the more they drink." } },
	{ npc = 4275, name = "Archmage Arugal", zone = "Silverpine Forest", place = "Shadowfang Keep", side = "Both", id = "arugal", enemy = true, group = 3,
		card = { cost = 3, sides = { 5, 4, 5, 4 }, ability = "curse", art = "archmage-arugal", line = "He calls them his children. They call at the moon." } },
	{ npc = 1938, name = "Dalar Dawnweaver", zone = "Silverpine Forest", place = "The Sepulcher", side = "Horde",
		say = "I have older scores to settle.", hint = "An archmage in the keep to the south keeps wolves, and a deck. Take it.", leads = "arugal" },
	-- Levels 31-40 (#68).
	{ npc = 4968, name = "Lady Jaina Proudmoore", zone = "Dustwallow Marsh", place = "Theramore Isle", side = "Alliance",
		say = "Gladly. It's the only battle I still enjoy.", refuse = "I'd like to, but my time is short. Show me you have beaten somebody.",
		id = "jaina", famous = true, group = 4, budget = 10, armor = 1, tries = 3, hard = true,
		card = { cost = 4, sides = { 4, 4, 4, 4 }, ability = "blizzard", art = "jaina-proudmoore", line = "She'd rather talk. The blizzard is for those who won't." } },
	{ npc = 10182, name = "Rexxar", zone = "Desolace", place = "On the road", side = "Horde",
		say = "Sit. Misha wants to watch.", refuse = "You smell of easy meals. Beat something, then find me again.",
		id = "rexxar", famous = true, group = 4, budget = 11, armor = 3, tries = 5, hard = true,
		card = { cost = 4, sides = { 4, 5, 4, 5 }, ability = "misha", art = "rexxar", line = "One friend is enough, if the friend is a bear." } },
	{ npc = 715, name = "Hemet Nesingwary", zone = "Stranglethorn Vale", place = "Nesingwary's Expedition", side = "Both",
		say = "Cards? Splendid! The tigers can wait.", id = "hemet", group = 4, budget = 15, armor = 2, tries = 8, hard = false,
		card = { cost = 4, sides = { 5, 5, 4, 5 }, ability = "biggame", art = "hemet-nesingwary", line = "The bigger the card, the better it looks on his wall." } },
	{ npc = 2496, name = "Baron Revilgaz", zone = "Stranglethorn Vale", place = "Booty Bay", side = "Both",
		say = "My port, my table, my rules. Ante up.", id = "revilgaz", group = 4, budget = 16, armor = 1, tries = 12, hard = false,
		card = { cost = 4, sides = { 4, 5, 5, 5 }, ability = "tax", art = "baron-revilgaz", line = "There's a fee for losing. There's one for winning too." } },
	{ npc = 731, name = "King Bangalash", zone = "Stranglethorn Vale", place = "The hills in the east", side = "Both", id = "bangalash", enemy = true, group = 4,
		card = { cost = 4, sides = { 4, 5, 4, 5 }, ability = "ambush", art = "king-bangalash", line = "You'll see the card before you see him. Just." } },
	{ npc = 717, name = "Ajeck Rouack", zone = "Stranglethorn Vale", place = "Nesingwary's Expedition", side = "Both",
		say = "I hunt tigers, not aces.", hint = "The white king of them ate a whole deck last week. He's still in the hills.", leads = "bangalash" },
	{ npc = 3977, name = "High Inquisitor Whitemane", zone = "Tirisfal Glades", place = "Scarlet Monastery", side = "Both", id = "whitemane", enemy = true, group = 4,
		card = { cost = 4, sides = { 5, 5, 5, 4 }, ability = "arise", art = "high-inquisitor-whitemane", line = "No card of hers is allowed to stay down." } },
	-- Levels 41-50 (#68).
	{ npc = 5635, name = "Falstad Wildhammer", zone = "The Hinterlands", place = "Aerie Peak", side = "Alliance",
		say = "Ha! Mind the gryphon, she eats aces.", refuse = "Ye've not even fallen off a gryphon yet! Beat somebody first.",
		id = "falstad", famous = true, group = 5, budget = 12, armor = 3, tries = 4, hard = true,
		card = { cost = 5, sides = { 6, 5, 5, 5 }, ability = "stormhammer", art = "falstad-wildhammer", line = "He throws his cards. They come back." } },
	{ npc = 7884, name = "Fraggar Thundermantle", zone = "The Hinterlands", place = "Aerie Peak", side = "Alliance",
		say = "No games till the trolls are gone.", hint = "Their priestess on top of Jintha'Alor deals cards in blood. Bring her down.", leads = "hexx" },
	{ npc = 3936, name = "Shandris Feathermoon", zone = "Feralas", place = "Feathermoon Stronghold", side = "Alliance",
		say = "One game. The sentinels are watching.", id = "shandris", group = 5, budget = 16, armor = 3, tries = 12, hard = false,
		card = { cost = 5, sides = { 5, 5, 5, 5 }, ability = "longbow", art = "shandris-feathermoon", line = "She takes the corner. It has the best view." } },
	{ npc = 10540, name = "Vol'jin", zone = "Orgrimmar", place = "Grommash Hold", side = "Horde", board = "Durotar",
		say = "Da spirits already told me who wins, mon. Sit.", refuse = "Da spirits don't know ya yet. Beat somebody, mon.",
		id = "voljin", famous = true, group = 5, budget = 11, armor = 2, tries = 3, hard = true,
		card = { cost = 5, sides = { 5, 5, 5, 5 }, ability = "voodoo", art = "vol-jin", line = "Stay close to him and nothin' can touch ya." } },
	{ npc = 8115, name = "Witch Doctor Uzer'i", zone = "Feralas", place = "Camp Mojache", side = "Horde",
		say = "Lose, and I keep only a small piece of your soul.", id = "uzeri", group = 5, budget = 16, armor = 2, tries = 12, hard = false,
		card = { cost = 5, sides = { 5, 5, 5, 5 }, ability = "souls", art = "witch-doctor-uzer-i", line = "Every card that changes sides leaves something behind." } },
	{ npc = 7776, name = "Talo Thornhoof", zone = "Feralas", place = "Camp Mojache", side = "Horde",
		say = "I'm a hunter. I have no patience for cards.", hint = "The witch doctor here plays. Count your fingers after.", leads = "uzeri" },
	{ npc = 7564, name = "Marin Noggenfogger", zone = "Tanaris", place = "Gadgetzan", side = "Both",
		say = "Have a sip first. It's probably fine.", id = "noggenfogger", group = 5, budget = 20, armor = 2, tries = 15, hard = false,
		card = { cost = 5, sides = { 9, 4, 4, 4 }, ability = "elixir", art = "marin-noggenfogger", line = "You might shrink. You might win. Drink up." } },
	{ npc = 773, name = "Krazek", zone = "Stranglethorn Vale", place = "Booty Bay", side = "Both",
		say = "I only bet on sure things.", hint = "A thirsty friend of mine in the desert deals cards, and worse drinks.", leads = "noggenfogger" },
	{ npc = 1559, name = "King Mukla", zone = "Stranglethorn Vale", place = "Jaguero Isle", side = "Both", id = "mukla", enemy = true, group = 5,
		card = { cost = 5, sides = { 5, 5, 5, 5 }, ability = "jungle", art = "king-mukla", line = "He trades cards for bananas. He keeps both." } },
	{ npc = 7995, name = "Vile Priestess Hexx", zone = "The Hinterlands", place = "Jintha'Alor", side = "Both", id = "hexx", enemy = true, group = 5,
		card = { cost = 5, sides = { 4, 4, 5, 4 }, ability = "blood", art = "vile-priestess-hexx", line = "Her friends give everything. She insists." } },
	{ npc = 7267, name = "Chief Ukorz Sandscalp", zone = "Tanaris", place = "Zul'Farrak", side = "Both", id = "ukorz", enemy = true, group = 5,
		card = { cost = 5, sides = { 5, 5, 5, 4 }, ability = "sandfury", art = "chief-ukorz-sandscalp", line = "The more of you there are, the better his mood." } },
	-- Levels 51-60 (#69).
	{ npc = 1748, name = "Highlord Bolvar Fordragon", zone = "Stormwind City", place = "Stormwind Keep", side = "Alliance", board = "Elwynn Forest",
		say = "The realm can spare me for one game. Deal.", refuse = "The crown is busy, friend. Win somewhere else first.",
		id = "bolvar", famous = true, group = 6, budget = 12, armor = 3, tries = 2, hard = true,
		card = { cost = 6, sides = { 6, 5, 6, 5 }, ability = "guard", art = "bolvar-fordragon", line = "He stands in front. You stand straighter." } },
	{ npc = 7999, name = "Tyrande Whisperwind", zone = "Darnassus", place = "Temple of the Moon", side = "Alliance", board = "Teldrassil",
		say = "Ten thousand years of practice. Do sit down.", refuse = "Elune has not shown me your name. Win a game first.",
		id = "tyrande", famous = true, group = 6, budget = 20, armor = 1, tries = 12, hard = true,
		card = { cost = 6, sides = { 5, 6, 5, 6 }, ability = "elune", art = "tyrande-whisperwind", line = "The moon looks into every corner." } },
	{ npc = 4949, name = "Thrall", zone = "Orgrimmar", place = "Grommash Hold", side = "Horde", board = "Durotar",
		say = "The elements are restless. So is my hand.", refuse = "Show the Horde your strength first. Then we play.",
		id = "thrall", famous = true, group = 6, budget = 13, armor = 3, tries = 4, hard = true,
		card = { cost = 6, sides = { 6, 6, 5, 6 }, ability = "lightning", art = "thrall", line = "The elements answer. Usually all at once." } },
	{ npc = 10181, name = "Lady Sylvanas Windrunner", zone = "Undercity", place = "The Royal Quarter", side = "Horde", board = "Tirisfal Glades",
		say = "You may sit. You may also lose.", refuse = "I don't play with the unproven. Go and win something.",
		id = "sylvanas", famous = true, group = 6, budget = 20, armor = 2, tries = 12, hard = true,
		card = { cost = 6, sides = { 6, 5, 6, 5 }, ability = "forsaken", art = "sylvanas-windrunner", line = "What she takes serves her better than it served you." } },
	{ npc = 7937, name = "High Tinker Mekkatorque", zone = "Ironforge", place = "Tinker Town", side = "Alliance", board = "Dun Morogh",
		say = "The table deals by itself! Mostly. Duck!",
		id = "mekkatorque", group = 6, budget = 24, armor = 3, tries = 25, hard = false,
		card = { cost = 6, sides = { 6, 5, 5, 5 }, ability = "gadgets", art = "high-tinker-mekkatorque", line = "Nothing he builds explodes twice." } },
	{ npc = 3516, name = "Arch Druid Fandral Staghelm", zone = "Darnassus", place = "Cenarion Enclave", side = "Alliance", board = "Teldrassil",
		say = "I am never wrong. Cut the deck.",
		id = "fandral", group = 6, budget = 24, armor = 2, tries = 25, hard = false,
		card = { cost = 6, sides = { 6, 6, 6, 6 }, ability = "roots", art = "fandral-staghelm", line = "Everything near him grows. He calls it love." } },
	{ npc = 1749, name = "Lady Katrana Prestor", zone = "Stormwind City", place = "Stormwind Keep", side = "Alliance", board = "Burning Steppes",
		say = "How brave. Do sit close to me.",
		id = "prestor", group = 6, budget = 18, armor = 1, tries = 14, hard = false,
		card = { cost = 6, sides = { 6, 6, 5, 6 }, ability = "whispers", art = "katrana-prestor", line = "One soft word and nobody remembers the plan." } },
	{ npc = 14720, name = "High Overlord Saurfang", zone = "Orgrimmar", place = "In the city", side = "Horde", board = "Durotar",
		say = "Stand in line. I take two at a time.",
		id = "saurfang", group = 6, budget = 24, armor = 2, tries = 25, hard = false,
		card = { cost = 6, sides = { 6, 5, 6, 5 }, ability = "cleave", art = "high-overlord-saurfang", line = "Bring a friend. He has an axe for both." } },
	{ npc = 11878, name = "Nathanos Blightcaller", zone = "Eastern Plaguelands", place = "The Marris Stead", side = "Horde",
		say = "One game. Then get off my land.",
		id = "nathanos", group = 6, budget = 24, armor = 3, tries = 25, hard = false,
		card = { cost = 6, sides = { 6, 6, 5, 6 }, ability = "deadaim", art = "nathanos-blightcaller", line = "He has never missed. He has never smiled either." } },
	{ npc = 4046, name = "Magatha Grimtotem", zone = "Thunder Bluff", place = "Elder Rise", side = "Horde", board = "The Barrens",
		say = "Drink your tea, dear. Then we play.",
		id = "magatha", group = 6, budget = 20, armor = 1, tries = 15, hard = false,
		card = { cost = 6, sides = { 6, 5, 5, 5 }, ability = "poison", art = "magatha-grimtotem", line = "The tea is for everybody at the table." } },
	{ npc = 10667, name = "Chromie", zone = "Western Plaguelands", place = "Andorhal", side = "Both",
		say = "We've played this already! You were great.",
		id = "chromie", group = 6, budget = 18, armor = 1, tries = 8, hard = false,
		card = { cost = 6, sides = { 5, 5, 6, 5 }, ability = "turnback", art = "chromie", line = "You lost that card tomorrow. She fixed it yesterday." } },
	{ npc = 1855, name = "Tirion Fordring", zone = "Eastern Plaguelands", place = "By the Thondroril River", side = "Both",
		say = "An old hermit still likes a fair game.",
		id = "tirion", group = 6, budget = 21, armor = 3, tries = 15, hard = false,
		card = { cost = 6, sides = { 6, 6, 6, 5 }, ability = "redemption", art = "tirion-fordring", line = "Nobody is lost for good. He would know." } },
	{ npc = 10305, name = "Umi Rumplesnicker", zone = "Winterspring", place = "Everlook", side = "Both",
		say = "Don't mind the yeti. He's only ticking.",
		id = "umi", group = 6, budget = 22, armor = 1, tries = 20, hard = false,
		card = { cost = 6, sides = { 6, 6, 5, 6 }, ability = "yeti", art = "umi-rumplesnicker", line = "Wind it up, let go, and look surprised." } },
	{ npc = 6584, name = "King Mosh", zone = "Un'Goro Crater", place = "The western jungle", side = "Both", id = "mosh", enemy = true, group = 6,
		card = { cost = 6, sides = { 5, 5, 5, 5 }, ability = "tyrant", art = "king-mosh", line = "Small arms. They still reach your cards." } },
	{ npc = 10738, name = "High Chief Winterfall", zone = "Winterspring", place = "Winterfall Village", side = "Both", id = "winterfall", enemy = true, group = 6,
		card = { cost = 6, sides = { 5, 5, 5, 6 }, ability = "firewater", art = "high-chief-winterfall", line = "Loud at first. Asleep by the end." } },
	{ npc = 1852, name = "Araj the Summoner", zone = "Western Plaguelands", place = "Andorhal", side = "Both", id = "araj", enemy = true, group = 6,
		card = { cost = 6, sides = { 5, 5, 5, 5 }, ability = "summoner", art = "araj-the-summoner", line = "The small ones do the work. He takes the credit." } },
	{ npc = 10838, name = "Commander Ashlam Valorfist", zone = "Western Plaguelands", place = "Chillwind Camp", side = "Alliance",
		say = "Not while Andorhal stands like that.", hint = "The lich in the middle of Andorhal holds his cards close. Take them off him.", leads = "araj" },
	{ npc = 10119, name = "Volchan", zone = "Burning Steppes", place = "Walking the burning plains", side = "Both", id = "volchan", enemy = true, group = 6,
		card = { cost = 6, sides = { 6, 5, 6, 5 }, ability = "livingfire", art = "volchan", line = "The table was wood when the game began." } },
	{ npc = 9560, name = "Marshal Maxwell", zone = "Burning Steppes", place = "Morgan's Vigil", side = "Alliance",
		say = "My last deck burned. Ask me how.", hint = "A giant of fire walks these plains. The one deck that doesn't burn is his.", leads = "volchan" },
	{ npc = 7846, name = "Teremus the Devourer", zone = "Blasted Lands", place = "Flying over the red wastes", side = "Both", id = "teremus", enemy = true, group = 6,
		card = { cost = 6, sides = { 5, 6, 5, 5 }, ability = "devourer", art = "teremus-the-devourer", line = "He isn't collecting the cards. He's eating them." } },
	{ npc = 7826, name = "Ambassador Ardalan", zone = "Blasted Lands", place = "Nethergarde Keep", side = "Alliance",
		say = "I've lost enough friends at tables.", hint = "A great dragon circles these wastes. He swallowed a deck, and its owner.", leads = "teremus" },
	{ npc = 9019, name = "Emperor Dagran Thaurissan", zone = "Burning Steppes", place = "Blackrock Depths", side = "Both", id = "thaurissan", enemy = true, group = 6,
		card = { cost = 6, sides = { 6, 6, 6, 5 }, ability = "order", art = "emperor-dagran-thaurissan", line = "The great must bow lowest. He insists on it." } },
	{ npc = 3144, name = "Eitrigg", zone = "Orgrimmar", place = "Grommash Hold", side = "Horde",
		say = "I've laid down my axe and my cards.", hint = "Deep in Blackrock an emperor of dwarves plays for crowns. Take his.", leads = "thaurissan" },
	{ npc = 1853, name = "Darkmaster Gandling", zone = "Western Plaguelands", place = "Scholomance", side = "Both", id = "gandling", enemy = true, group = 6,
		card = { cost = 6, sides = { 6, 6, 5, 6 }, ability = "portal", art = "darkmaster-gandling", line = "Sent to the corner. It isn't a safe corner." } },
	{ npc = 10837, name = "High Executor Derrington", zone = "Tirisfal Glades", place = "The Bulwark", side = "Horde",
		say = "The Bulwark doesn't hold itself.", hint = "There's a school under Caer Darrow. The headmaster grades with cards. Fail him.", leads = "gandling" },
	{ npc = 2425, name = "Varimathras", zone = "Undercity", place = "The Royal Quarter", side = "Horde",
		say = "I prefer games where I know the ending.", hint = "The Lady's champion sulks on a ruined farm in the east, with dogs and a deck.", leads = "nathanos" },
}

-- WHAT: The entries by NPC number, the players of cards added to the opponents, and everybody with a card to the owners.
-- WHY:  CardOpponent.lua loads before this file, so without this one (no full restart yet) there are just no opponents.
local byNumber = {}
for _, e in ipairs(Npcs.LIST) do
	byNumber[e.npc] = e
	if e.budget then table.insert(ns.CardOpponent.LIST, e) end
	if e.card then table.insert(ns.CardOpponent.OWNERS, e) end
end

-- WHAT: What everybody else says. WHY: PRD story 38: asking always gets an answer. A few, so that a town isn't one voice.
local NO = { "No.", "Cards? Not me.", "I don't play.", "Not today." }

-- ---------------------------------------------------------------------------------------------
-- What is remembered
-- ---------------------------------------------------------------------------------------------

-- WHAT: The saved table `key` ("found" and "won" by opponent id, "hints" by NPC number), made when missing or damaged.
-- WHY:  In the card game's part of the account's data, so all alts share it (PRD story 50).
local function Saved(key)
	local s = ns.Cards.Settings()
	if type(s[key]) ~= "table" then s[key] = {} end
	return s[key]
end

-- WHAT: The opponents found so far, and the NPCs whose hints were heard, both in the list's order.
-- WHY:  Taken from the list, so an unknown name in the saved data shows nothing.
function Npcs.Found()
	local out, found = {}, Saved("found")
	for _, e in ipairs(Npcs.LIST) do if e.budget and found[e.id] then out[#out + 1] = e end end
	return out
end
function Npcs.Hints()
	local out, heard = {}, Saved("hints")
	for _, e in ipairs(Npcs.LIST) do if e.hint and heard[e.npc] then out[#out + 1] = e end end
	return out
end

-- WHAT: The character cards the account has won, as cards, in the list's order.
function Npcs.Won()
	local out, won = {}, Saved("won")
	for _, e in ipairs(Npcs.LIST) do if e.card and won[e.id] then out[#out + 1] = ns.CardOpponent.Own(e) end end
	return out
end

-- WHAT: Gives the player the card of `foe`, who was just beaten at cards or, an enemy, defeated. Returns the card, or nil when they had it already.
-- WHY:  The only thing a win ever gives (PRD-004): never a set card. Only the opponent's id is saved.
function Npcs.Win(foe)
	local won = Saved("won")
	if not foe.card or won[foe.id] then return nil end
	won[foe.id] = true
	return ns.CardOpponent.Own(foe)
end

-- WHAT: The NPC with that number (nil for none) was defeated. Returns the card it gives, or nil: not a listed enemy, or
--       the player had the card already. WHY: Defeating someone who plays cards must not give their card.
function Npcs.Defeat(npc)
	local e = npc and byNumber[npc]
	return e and e.enemy and Npcs.Win(e) or nil
end

-- ---------------------------------------------------------------------------------------------
-- Asking
-- ---------------------------------------------------------------------------------------------

-- WHAT: What a game function says about the target, or nil when it's missing, fails or gives a hidden value.
-- WHY:  12.x can hide what the player's target is; such a value must not even be compared.
local function Tell(fn, ...)
	if not fn then return nil end
	local ok, value = pcall(fn, ...)
	if not ok or ns.IsSecret(value) then return nil end
	return value
end

-- WHAT: Why `e` won't play yet, or nil: a famous one waits until the player has beaten somebody else of the group, at cards
--       or, an enemy, in a fight.
-- WHY:  PRD-004: the famous face is the group's last step. An old win counts too, from before wins gave cards. The text
--       names nobody, as opponents not found yet are a surprise (story 40). It mentions a fight, because
--       in levels 11-20 only the enemies can be beaten first.
function Npcs.Refuses(e)
	if not e.famous then return nil end
	local won = Saved("won")
	for _, o in ipairs(Npcs.LIST) do
		if o.group == e.group and o.card and not o.famous and (won[o.id] or o.budget and ns.CardTable.Beaten(o)) then return nil end
	end
	return "Beat another of levels " .. (e.group * 10 - 9) .. "-" .. (e.group * 10) .. " first, at cards or in a fight"
end

-- WHAT: The answer of the player's target: what it is ("plays", "refuses" for a famous one who won't yet, "hint", "no", or "none" when nobody could be asked), the
--       line to show, and the entry of an NPC in the list. Changes nothing.
-- WHY:  The number comes from the target's ID. The hidden-value check comes first, as nothing else may touch such a value.
function Npcs.Answer()
	if ns.InCombat() then return "none", "you're in a fight. Ask when it's over." end
	local guid = UnitGUID and UnitGUID("target")
	if ns.IsSecret(guid) then return "none", "the game hides who your target is here, so I can't tell if they play cards." end
	if not guid then return "none", "target an NPC first, then ask if they play cards." end
	local npc = ns.Luck.NpcOf(guid)
	if not npc then return "none", "only NPCs can be asked. Target one and try again." end
	local e = byNumber[npc]
	-- WHAT: The game's own name for the target. WHY: Only to show; on another language's client it is the one the player sees.
	local name = Tell(UnitName, "target") or (e and e.name) or "They"
	-- WHAT: An enemy always says no. WHY: PRD-004: enemies aren't asked. Neutral ones may be, though they can be attacked.
	if (e and e.enemy) or Tell(UnitIsEnemy, "player", "target") then return "no", name .. " would rather fight than play cards." end
	if not e then return "no", name .. ': "' .. NO[npc % #NO + 1] .. '"' end
	if e.budget and Npcs.Refuses(e) then return "refuses", name .. ': "' .. e.refuse .. '"', e end
	if e.budget then return "plays", name .. ': "' .. e.say .. '"', e end
	return "hint", name .. ': "' .. e.say .. " " .. e.hint .. '"', e
end

-- WHAT: Why no match can be started now, or nil when one can. WHY: Told when asking and on the Opponents view (story 51).
function Npcs.CantPlay()
	if ns.Cards.MatchGoing() then return "Finish the match you're in first: click Continue on the Cards tab." end
	local cards, _, why = ns.CardTable.MyCards()
	if why then return why end
	local short = ns.CardMatch.Missing(cards)
	if short > 0 then
		return "You need " .. short .. " more card" .. (short == 1 and "" or "s") .. " to play. Every finished set of " .. ns.People.MIN_ITEMS .. " or more items gives one."
	end
end

-- WHAT: Asks the target and shows the answer in the chat. A player of cards is remembered and the hand page opens, unless they
--       refuse or no match can be started now; then it says why. A hint is remembered.
function Npcs.Ask()
	local kind, line, e = Npcs.Answer()
	ns.Print(line)
	Npcs.last = line -- WHAT: Also shown on the Opponents view. WHY: Its button is clicked there, and the chat may be hidden.
	if kind == "hint" then Saved("hints")[e.npc] = true end
	if kind == "plays" or kind == "refuses" then
		local found = Saved("found")
		if not found[e.id] then ns.Print("you found an opponent! They're on the Cards tab from now on.") end
		found[e.id] = true
		local refuses = Npcs.Refuses(e)
		local why = refuses and refuses .. ", then ask " .. e.name .. " again." or Npcs.CantPlay()
		if not why then ns.CardHand.Open(e); return end
		ns.Print(why)
	end
	if ns.CurrentPage() == "cards" then ns.RefreshOpenPage() end
end

-- WHAT: Opens the hand page for a practice match, without a target, or says why none can be started. It is played on the board
--       of the zone the player is in, or on any board where the zone has none (a city, a dungeon, another language's names).
-- WHY:  The owner, 2027-01-01: there must be a way to play in the field without targeting someone, and it gives no card.
function Npcs.Practice()
	local why = ns.InCombat() and "you're in a fight. Practice when it's over." or Npcs.CantPlay()
	if why then
		Npcs.last = nil -- WHAT: Drops the last answer. WHY: It has nothing to do with this click.
		ns.Print(why)
		if ns.CurrentPage() == "cards" then ns.RefreshOpenPage() end
		return
	end
	local partner, zones = ns.CardOpponent.PRACTICE, ns.CardMatch.ZONES
	partner.zone = Tell(GetRealZoneText)
	if not ns.CardOpponent.Zone(partner) then partner.zone = zones[math.random(#zones)].name end
	ns.CardHand.Open(partner)
end

-- ---------------------------------------------------------------------------------------------
-- The Opponents view of the Cards tab
-- ---------------------------------------------------------------------------------------------

-- WHAT: The two columns' places and widths, their top, and the height of an opponent's row and a hint's.
local LEFT_W, RIGHT_X, RIGHT_W, TOP, ROW_H, HINT_H = 432, 470, 306, 92, 52, 66

local Line = ns.UI.Line -- WHAT: A left-aligned line of text (Core.lua).

-- WHAT: A column that scrolls: a heading, a text for when it is empty, and rows made when needed.
local function Column(panel, x, width, heading, empty)
	local c = { rows = {} }
	c.heading = Line(panel, "GameFontNormalLarge", x, TOP - 24, width)
	c.heading:SetText(heading)
	c.empty = Line(panel, "GameFontHighlight", x, TOP + 4, width)
	c.empty:SetText(empty)
	c.scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
	c.scroll:SetPoint("TOPLEFT", x, -TOP)
	c.scroll:SetPoint("BOTTOMLEFT", x, 0)
	c.scroll:SetWidth(width)
	c.content = CreateFrame("Frame", nil, c.scroll)
	c.content:SetSize(width, 1)
	c.scroll:SetScrollChild(c.content)
	return c
end

-- WHAT: Shows `list` in a column: makes missing rows with new(content, y), fills each with fill(row, entry), hides the rest.
local function FillColumn(c, list, height, new, fill)
	c.empty:SetShown(#list == 0)
	c.scroll:SetShown(#list > 0)
	c.content:SetHeight(math.max(1, #list * height))
	for i = 1, math.max(#list, #c.rows) do
		c.rows[i] = c.rows[i] or new(c.content, (i - 1) * height)
		c.rows[i]:SetShown(list[i] ~= nil)
		if list[i] then fill(c.rows[i], list[i]) end
	end
end

-- WHAT: An opponent's row: name, where they are and how they play, wins and losses, and the Play button.
local function NewOpponent(content, y)
	local r = CreateFrame("Frame", nil, content)
	r:SetPoint("TOPLEFT", 0, -y)
	r:SetSize(LEFT_W, ROW_H - 4)
	r.back = r:CreateTexture(nil, "BACKGROUND")
	r.back:SetAllPoints()
	ns.UI.Paint({ r.back }, ns.C.TILE)
	r.name = Line(r, "GameFontNormal", 8, 7, 200)
	r.record = Line(r, "GameFontHighlight", 210, 7, 120)
	r.style = Line(r, "GameFontHighlightSmall", 8, 27, 330)
	r.play = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
	r.play:SetSize(76, 22)
	r.play:SetPoint("TOPRIGHT", -8, -13)
	r.play:SetText("Play")
	r.play:SetScript("OnClick", function() ns.CardHand.Open(r.foe) end)
	return r
end

-- WHAT: A hint's row: the hint, and who gave it.
local function NewHint(content, y)
	local r = CreateFrame("Frame", nil, content)
	r:SetPoint("TOPLEFT", 0, -y)
	r:SetSize(RIGHT_W, HINT_H - 4)
	r.text = Line(r, "GameFontHighlight", 0, 4, RIGHT_W)
	r.from = Line(r, "GameFontNormalSmall", 0, 42, RIGHT_W)
	return r
end

-- WHAT: Builds the view on the Cards tab's page `frame` (once).
function Npcs.Build(frame)
	local panel = CreateFrame("Frame", nil, frame)
	panel:SetPoint("TOPLEFT", 4, 0)
	panel:SetPoint("BOTTOMRIGHT", 0, 0)
	panel.answer = Line(panel, "GameFontHighlight", 0, 32, 780)
	-- WHAT: The empty texts tell how to go on. WHY: PRD story 40: nothing may tell how many there are or where.
	panel.found = Column(panel, 0, LEFT_W, "Opponents you have found", "Nobody yet. Some people in the world play cards. Target an NPC and click \"Ask your target\", or type /codex ask. Until then, try a practice match.")
	-- WHAT: The way into a practice match, beside the opponents' heading. WHY: It must be there before anyone is found.
	panel.practice = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	panel.practice:SetSize(120, 22)
	panel.practice:SetPoint("TOPLEFT", LEFT_W - 120, -(TOP - 27))
	panel.practice:SetText("Practice match")
	panel.practice:SetScript("OnClick", Npcs.Practice)
	panel.hints = Column(panel, RIGHT_X, RIGHT_W, "Hints you were given", "None yet. Some who don't play know someone who does.")
	return panel
end

-- WHAT: Fills the view. The line on top is why no match can be started, else the last answer.
function Npcs.Refresh(panel)
	local why, found = Npcs.CantPlay(), Npcs.Found()
	local lines = { Npcs.last }
	-- WHAT: Also with nobody found. WHY: The practice button is grey then, and the player must see why.
	if why then lines[#lines + 1] = why end
	panel.practice:SetEnabled(not why)
	panel.answer:SetText(table.concat(lines, "\n"))
	FillColumn(panel.found, found, ROW_H, NewOpponent, function(r, e)
		r.foe = e
		r.name:SetText(e.name)
		r.record:SetText(ns.CardTable.RecordText(e))
		-- WHAT: A famous one who won't play yet shows the reason in place of how they play, and a grey button.
		local refuses = Npcs.Refuses(e)
		r.style:SetText(refuses or e.place .. ns.C.DOT .. e.zone .. ns.C.DOT .. ns.SetCatalogue.ARMOR[e.armor] .. ns.C.DOT .. e.budget .. " points" .. (e.hard and ns.C.DOT .. "thinks ahead" or ""))
		r.play:SetEnabled(not why and not refuses)
	end)
	FillColumn(panel.hints, Npcs.Hints(), HINT_H, NewHint, function(r, e)
		-- WHAT: Marked once the one it's about is found, or, an enemy, has given its card. WHY: The player sees which trails are still open.
		r.text:SetText('"' .. e.hint .. '"')
		r.from:SetText(e.name .. ", " .. e.place .. (Saved("found")[e.leads] and ns.C.DOT .. "found" or Saved("won")[e.leads] and ns.C.DOT .. "defeated" or ""))
	end)
end
