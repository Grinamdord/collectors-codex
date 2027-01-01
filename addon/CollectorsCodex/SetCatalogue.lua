-- Collector's Codex: the set catalogue. Groups GAH's saved items into the sets the Codex works with.
-- WHAT: A Lua copy of Global Alt Helper's Sets page grouping (web/sets.js, buildSets), plus the Codex's minimum size:
--         - game sets: items sharing the game's item-set number, split into styles when one set holds several looks
--           per slot (Forever's Tier 0.5);
--         - named sets: items whose names share all but the last word ("Disciple's Gloves", "Disciple's Boots"),
--           per armour type and run of close item levels, with body pieces in at least 3 slots;
--         - then named sets with fewer pieces than the minimum size (a setting, default 3) are left out. Game sets
--           are always kept.
-- WHY:  "Grouping follows GAH's Sets page rules so both addons agree" (PRD-001). Pure Lua, no game calls, so it is
--       tested outside the game and checked against sets.js on real data (tests/run-all.js --real).
--       Keys match sets.js ("set:ID", "set:ID:style", "stem:NAME:armour:itemlevel") so the two can be compared.
local _, ns = ...
local Catalogue = {}
ns.SetCatalogue = Catalogue

-- WHAT: Display order of equip slots (GAH saves them without the "INVTYPE_" prefix). WHY: Pieces list head to feet.
local SLOT_ORDER = { "HEAD", "NECK", "SHOULDER", "CLOAK", "CHEST", "ROBE", "BODY", "TABARD", "WRIST", "HAND", "WAIST",
	"LEGS", "FEET", "FINGER", "TRINKET", "WEAPON", "2HWEAPON", "WEAPONMAINHAND", "WEAPONOFFHAND", "SHIELD", "HOLDABLE",
	"RANGED", "RANGEDRIGHT", "THROWN", "RELIC" }
local SLOT_RANK = {}
for i, e in ipairs(SLOT_ORDER) do SLOT_RANK[e] = i end
-- WHAT: Armour subclasses (item class 4) by name. WHY: Shown on the cards and used by the Album's armour filter.
local ARMOR = { [1] = "Cloth", [2] = "Leather", [3] = "Mail", [4] = "Plate" }
Catalogue.ARMOR = ARMOR
-- WHAT: Item-level gap that splits one name family into separate sets. WHY: Same value as sets.js (LEVEL_GAP);
--       common names are reused by unrelated gear, while one real set's pieces sit within a few item levels.
local LEVEL_GAP = 8
-- WHAT: Default minimum number of pieces for a named set. WHY: PRD-001 started at 4; after the review of the named
--       3-piece sets (#16) the owner chose to include them all, so the default is 3.
Catalogue.DEFAULT_MIN = 3

-- WHAT: Stands in for `pause` when none is given. WHY: Build, Merge and FillExpansions call pause() between small steps,
--       and the caller's pause may wait for the next frame (#45, Album.lua). Without one they run in one go, same result.
--       Never call pause inside pcall, a sort's compare function or gsub: Lua 5.1 can't wait there.
local function NoPause() end

-- WHAT: A slot's place in SLOT_ORDER (99 for unknown slots). WHY: Unknown slots sort last instead of erroring.
local function slotRank(e) return SLOT_RANK[e] or 99 end
-- WHAT: Body armour = cloth/leather/mail/plate worn on the body, not a cloak (which is "cloth" to the game).
local function isBody(it) return it.c == 4 and type(it.sc) == "number" and it.sc >= 1 and it.sc <= 4 and it.e ~= "CLOAK" end
-- WHAT: Whether a piece has a look (rings, necks and trinkets don't). WHY: Only looks can be collected.
local function hasLook(it) return it.ap ~= nil end
-- WHAT: The slot for counting slots: a robe counts as a chest. WHY: Same as sets.js; robe and chest share one slot.
local function slotOf(it) return it.e == "ROBE" and "CHEST" or it.e end

-- WHAT: Collected under a counting mode: "looks" (ATT Unique: own look or the same look via another item, k 2 or 1)
--       or "items" (ATT Completionist: only this item's own look, k 2).
-- WHY:  Counting follows ATT's mode, like GAH's Sets page (owner, 2026-12-07).
function Catalogue.IsCollected(it, mode)
	return it.k == 2 or (mode ~= "items" and it.k == 1)
end

-- WHAT: The words of a string, split on spaces.
local function words(s)
	local out = {}
	for w in tostring(s or ""):gmatch("%S+") do out[#out + 1] = w end
	return out
end

-- WHAT: The name minus its last word ("Disciple's Gloves" -> "Disciple's"); nil for one-word names.
function Catalogue.StemOf(name)
	local w = words(name)
	if #w < 2 then return nil end
	return table.concat(w, " ", 1, #w - 1)
end

-- WHAT: The words every name starts with ("The Postmaster's Tunic", "The Postmaster's Seal" -> "The Postmaster's").
-- WHY:  GAH saves the set number but not the set's name; the shared words are what the game calls it.
function Catalogue.CommonWords(names)
	local split = {}
	for i, n in ipairs(names) do split[i] = words(n) end
	local out = {}
	if #split == 0 then return "" end
	for i, w in ipairs(split[1]) do
		for _, s in ipairs(split) do if s[i] ~= w then return table.concat(out, " ") end end
		out[#out + 1] = w
	end
	return table.concat(out, " ")
end

-- WHAT: The words every name ends with, without a leading "of" ("Coif of The Five Thunders" -> "The Five Thunders").
-- WHY:  Many game sets are named "<piece> of <set>" and share no first word.
function Catalogue.CommonTail(names)
	local reversed = {}
	for i, n in ipairs(names) do
		local w, r = words(n), {}
		for j = #w, 1, -1 do r[#r + 1] = w[j] end
		reversed[i] = table.concat(r, " ")
	end
	local tail = words(Catalogue.CommonWords(reversed))
	local r = {}
	for j = #tail, 1, -1 do r[#r + 1] = tail[j] end
	local s = table.concat(r, " ")
	-- WHAT: Drop a leading "of" (any case). WHY: "of The Five Thunders" reads as a fragment.
	s = s:gsub("^[Oo][Ff]%s+", "")
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- WHAT: Sort order for pieces: slot, then name, then item number. WHY: The item number keeps ties stable, the way
--       sets.js keeps them in item-number order.
local function bySlot(a, b)
	local ra, rb = slotRank(a.e), slotRank(b.e)
	if ra ~= rb then return ra < rb end
	if a.n ~= b.n then return a.n < b.n end
	return a.id < b.id
end

-- WHAT: Last-resort set name: the first piece's stem, when that stem's words appear in every piece's name.
-- WHY:  Classic PvP sets mix rank titles per piece (Champion's / Legionnaire's ...); the shared material word is
--       what names them.
local function stemName(pieces)
	local first
	for _, p in ipairs(pieces) do
		-- WHAT: Lowest slot first, the earliest item on a tie (as sets.js's stable sort does).
		if not first or slotRank(p.e) < slotRank(first.e) or (slotRank(p.e) == slotRank(first.e) and p.id < first.id) then first = p end
	end
	local stem = first and Catalogue.StemOf(first.n)
	if not stem then return "" end
	for _, w in ipairs(words(stem)) do
		local everywhere = true
		for _, p in ipairs(pieces) do
			local has = false
			for _, pw in ipairs(words(p.n)) do if pw == w then has = true; break end end
			if not has then everywhere = false; break end
		end
		if everywhere then return stem end
	end
	return ""
end

-- WHAT: The level a piece is for: its required level, or item level - 5 (kept between 1 and the game's max level)
--       when it has none. Returns level, guessed.
-- WHY:  Tier 0.5 and some quest rewards have no required level; item level is a close stand-in on Forever. The cap is
--       the game's max level (PRD-003 #41): 60 on Forever, exactly as GAH's web/sets.js, so the --real check still
--       matches; only on Retail, where GAH's Sets page doesn't run, can it go higher. A required level is never changed.
function Catalogue.PieceLevel(p)
	if (p.rl or 0) > 0 then return p.rl, false end
	return math.max(1, math.min(ns.Game.MaxLevel(), (p.il or 1) - 5)), true
end

-- WHAT: A shallow copy of a piece. WHY: Style splits change pieces per style; the input must stay untouched.
local function copy(p)
	local c = {}
	for k, v in pairs(p) do c[k] = v end
	return c
end

-- WHAT: Splits a game set holding several looks per slot into one set per look; nil when it has one per slot.
-- WHY:  Forever's Tier 0.5 sets (one set number, 24 pieces) carry 3 looks for each of 8 slots. Within a slot,
--       pieces ordered by appearance number belong together (1st with 1st ...), as GAH found on the real data.
local function splitStyles(pieces)
	local slots, order = {}, {}
	for _, p in ipairs(pieces) do
		-- WHAT: Only body armour decides the styles. WHY: A pair of weapons in one slot isn't two looks.
		if isBody(p) then
			local e = slotOf(p)
			if not slots[e] then slots[e] = {}; order[#order + 1] = e end
			table.insert(slots[e], p)
		end
	end
	if #order == 0 then return nil end
	local n = 0
	for _, e in ipairs(order) do n = math.max(n, #slots[e]) end
	-- WHAT: A real multi-style set: at least 3 body slots hold exactly n pieces, so do at least half the slots, and
	--       no slot holds a different number above one. WHY: One slot with a spare piece must stay one set.
	local full, odd = 0, false
	for _, e in ipairs(order) do
		local c = #slots[e]
		if c == n then full = full + 1 end
		if c > 1 and c ~= n then odd = true end
	end
	if n < 2 or full < 3 or full < math.ceil(#order / 2) or odd then return nil end
	local styles = {}
	for i = 1, n do styles[i] = {} end
	-- WHAT: Pieces outside body armour (cloak, weapons, jewellery) belong to every style.
	for _, p in ipairs(pieces) do
		if not isBody(p) then for i = 1, n do table.insert(styles[i], p) end end
	end
	for _, e in ipairs(order) do
		local list = slots[e]
		table.sort(list, function(a, b)
			if (a.ap or 0) ~= (b.ap or 0) then return (a.ap or 0) < (b.ap or 0) end
			return a.id < b.id
		end)
		-- WHAT: A slot with one piece goes in every style; otherwise the i-th piece goes to style i.
		for i, p in ipairs(list) do
			if #list == 1 then for s = 1, n do table.insert(styles[s], p) end else table.insert(styles[i], p) end
		end
	end
	return styles
end

-- WHAT: A set's quality (its best piece's) and level range from its pieces; `levelGuessed` when any level is an estimate.
-- WHY:  Used when a set is made and again when late items get their real levels (#52). `level` is Album.SetLevel's saved
--       answer and `person` People.Of's (#66); both are cleared so they are worked out from the new levels.
function Catalogue.SetLevels(set)
	set.quality, set.minLevel, set.maxLevel, set.levelGuessed, set.level, set.person = 0, nil, nil, false, nil, nil
	for _, p in ipairs(set.pieces) do
		set.quality = math.max(set.quality, p.q or 0)
		local lvl, guessed = Catalogue.PieceLevel(p)
		set.minLevel = math.min(set.minLevel or lvl, lvl)
		set.maxLevel = math.max(set.maxLevel or lvl, lvl)
		set.levelGuessed = set.levelGuessed or guessed
	end
end

-- WHAT: Fills a set's summary fields from its pieces: armour type, quality, level range, total and collected.
-- WHY:  Counting looks, items sharing one look count once (the collected one kept); counting items, every item stays,
--       so totals match ATT's own in either mode (same as sets.js's finish()).
local function finish(set, mode)
	local out, byLook = {}, {}
	for _, p in ipairs(set.pieces) do
		if p.ap == nil or mode == "items" then
			out[#out + 1] = p
		else
			local prev = byLook[p.ap]
			if not prev then
				byLook[p.ap] = #out + 1
				out[#out + 1] = p
			elseif (p.k or -1) > (out[prev].k or -1) then
				out[prev] = p
			end
		end
	end
	table.sort(out, bySlot)
	set.pieces = out
	-- WHAT: Armour type = the most common among body pieces (nil when there are none, e.g. jewellery sets).
	-- WHY:  Ties go to the lowest armour number, so the result never depends on table order.
	local counts = {}
	for _, p in ipairs(out) do if isBody(p) then counts[p.sc] = (counts[p.sc] or 0) + 1 end end
	local top, topN = nil, 0
	for sc = 1, 4 do if (counts[sc] or 0) > topN then top, topN = sc, counts[sc] end end
	set.armor = top
	Catalogue.SetLevels(set)
	Catalogue.Count(set, mode)
	return set
end

-- WHAT: Counts a set's pieces with a look (total) and how many are collected under the mode.
-- WHY:  Separate from finish() so a refresh can recount after new looks are collected, without regrouping.
function Catalogue.Count(set, mode)
	local total, got = 0, 0
	for _, p in ipairs(set.pieces) do
		if hasLook(p) then
			total = total + 1
			if Catalogue.IsCollected(p, mode) then got = got + 1 end
		end
	end
	set.total, set.collected = total, got
end

-- WHAT: Splits pieces into runs of close item levels (a new run where the next is more than LEVEL_GAP higher).
local function byItemLevel(pieces)
	local sorted = {}
	for i, p in ipairs(pieces) do sorted[i] = p end
	table.sort(sorted, function(a, b)
		if (a.il or 0) ~= (b.il or 0) then return (a.il or 0) < (b.il or 0) end
		return a.id < b.id
	end)
	local runs = {}
	for _, p in ipairs(sorted) do
		local run = runs[#runs]
		if run and (p.il or 0) - (run[#run].il or 0) <= LEVEL_GAP then run[#run + 1] = p else runs[#runs + 1] = { p } end
	end
	return runs
end

-- WHAT: Gives items k = 1 ("same look through another item") when another item with their look is collected.
-- WHY:  The game's own check for this never fires on Forever (GAH found 143 such looks); matching appearance numbers
--       needs no game call. `have` maps appearance number -> true, and is kept so a recount can extend it.
local function markSharedLooks(list, have, pause)
	pause = pause or NoPause
	for _, it in ipairs(list) do
		if it.ap ~= nil and it.k == 2 then have[it.ap] = true end
		pause()
	end
	for _, it in ipairs(list) do
		if (it.k == 0 or it.k == 1) and it.ap ~= nil and have[it.ap] then it.k = 1 end
		pause()
	end
end

-- WHAT: Builds the named sets (no game set number) from one family of alike-named items.
local function namedSets(stem, members, sets, mode)
	-- WHAT: Body pieces split by armour type; cloaks, shields and off-hands with a look are extras. Weapons and
	--       look-less pieces are left out. WHY: A shared name pulls in every "<name> Blade" in the game.
	local byArmor, scOrder, extras = {}, {}, {}
	for _, it in ipairs(members) do
		if isBody(it) then
			if not byArmor[it.sc] then byArmor[it.sc] = {}; scOrder[#scOrder + 1] = it.sc end
			table.insert(byArmor[it.sc], it)
		elseif it.c == 4 and hasLook(it) then
			extras[#extras + 1] = it
		end
	end
	-- WHAT: Candidate sets: per armour type, per run of close item levels, with body pieces in 3+ different slots.
	local groups = {}
	for _, sc in ipairs(scOrder) do
		for _, run in ipairs(byItemLevel(byArmor[sc])) do
			local slots, n = {}, 0
			for _, p in ipairs(run) do local s = slotOf(p); if not slots[s] then slots[s] = true; n = n + 1 end end
			if n >= 3 then groups[#groups + 1] = { sc = sc, pieces = run } end
		end
	end
	if #groups == 0 then return end
	-- WHAT: A group's lowest and highest item level. WHY: The distance from an extra (cloak, jewellery) to a group is
	--       measured from this span, as in sets.js.
	local function lo(g) local m; for _, p in ipairs(g.pieces) do m = math.min(m or (p.il or 0), p.il or 0) end; return m end
	local function hi(g) local m; for _, p in ipairs(g.pieces) do m = math.max(m or (p.il or 0), p.il or 0) end; return m end
	-- WHAT: Each extra joins the group nearest in item level (within LEVEL_GAP), the bigger group on a tie.
	-- WHY:  A shared cloak counts in one set only, and only one of its own era.
	local extraOf = {}
	for i = 1, #groups do extraOf[i] = {} end
	for _, x in ipairs(extras) do
		local best, bestDist = nil, math.huge
		for i, g in ipairs(groups) do
			local il = x.il or 0
			local dist = il < lo(g) and lo(g) - il or (il > hi(g) and il - hi(g) or 0)
			if dist <= LEVEL_GAP and (dist < bestDist or (dist == bestDist and #g.pieces > #groups[best].pieces)) then
				best, bestDist = i, dist
			end
		end
		if best then table.insert(extraOf[best], x) end
	end
	local types = {}
	local typeCount = 0
	for _, g in ipairs(groups) do if not types[g.sc] then types[g.sc] = 0; typeCount = typeCount + 1 end; types[g.sc] = types[g.sc] + 1 end
	for i, g in ipairs(groups) do
		-- WHAT: Armour type in the name only when one family has several; the item-level range when it has several
		--       sets of one type. WHY: Same labels as GAH ("Brigade (Mail)").
		local label = {}
		if typeCount > 1 then label[#label + 1] = ARMOR[g.sc] end
		if types[g.sc] > 1 then label[#label + 1] = "item level " .. lo(g) .. "\226\128\147" .. hi(g) end
		local name = #label > 0 and (stem .. " (" .. table.concat(label, ", ") .. ")") or stem
		local pieces = {}
		for _, p in ipairs(g.pieces) do pieces[#pieces + 1] = p end
		for _, p in ipairs(extraOf[i]) do pieces[#pieces + 1] = p end
		sets[#sets + 1] = finish({ key = "stem:" .. stem .. ":" .. g.sc .. ":" .. lo(g), bonus = false, name = name, pieces = pieces }, mode)
	end
end

-- WHAT: Sorted by name, case-insensitive, then key. WHY: A stable, readable default order for the Album, the same
--       for the scan sets alone and after the merge.
-- WHY (`lower`): Each name is lower-cased once, not on every comparison: this sort can't pause, and Retail has thousands
--       of sets (#45).
local function sortByName(sets)
	local lower = {}
	for _, s in ipairs(sets) do lower[s] = s.name:lower() end
	table.sort(sets, function(a, b)
		if lower[a] ~= lower[b] then return lower[a] < lower[b] end
		return a.key < b.key
	end)
end

-- WHAT: The items in item-number order, as a new list. Sorted in blocks of 1,024 item numbers, with a pause between.
-- WHY:  One sort of all Retail's items would hold up a frame, and a sort can't pause; many small ones can (#45).
local BLOCK = 1024
local function sortedByID(list, pause)
	local blocks, order, out = {}, {}, {}
	for _, it in ipairs(list) do
		local b = math.floor(it.id / BLOCK)
		if not blocks[b] then blocks[b] = {}; order[#order + 1] = b end
		table.insert(blocks[b], it)
		pause()
	end
	table.sort(order)
	for _, b in ipairs(order) do
		table.sort(blocks[b], function(x, y) return x.id < y.id end)
		for _, it in ipairs(blocks[b]) do out[#out + 1] = it; pause() end
	end
	return out
end

-- WHAT: Builds every set from GAH's saved items ({ [itemID] = record }).
-- `opts` = { mode = "looks" | "items", minPieces = number, pause = function called between steps (optional, #45) }.
-- Returns { sets = list sorted by name, have = { [appearance] = true } (looks collected anywhere, for Recount) }.
-- WHY:  The input is copied, so GAH's data (and the caller's copy) is never changed.
function Catalogue.Build(items, opts)
	opts = opts or {}
	local mode = opts.mode == "items" and "items" or "looks"
	local minPieces = tonumber(opts.minPieces) or Catalogue.DEFAULT_MIN
	local pause = opts.pause or NoPause
	-- WHAT: Named records only, as copies with their item number, in item-number order.
	-- WHY:  sets.js walks items in that order; keeping it makes ties (and so the result) identical.
	local list = {}
	for id, it in pairs(items or {}) do
		if type(it) == "table" and it.n then
			local c = copy(it)
			c.id = tonumber(id)
			if c.id then list[#list + 1] = c end
		end
		pause()
	end
	list = sortedByID(list, pause)
	local have = {}
	markSharedLooks(list, have, pause)

	local sets, bonus, bonusOrder, rest = {}, {}, {}, {}
	for _, it in ipairs(list) do
		if it.set then
			if not bonus[it.set] then bonus[it.set] = {}; bonusOrder[#bonusOrder + 1] = it.set end
			table.insert(bonus[it.set], it)
		else
			rest[#rest + 1] = it
		end
		pause()
	end
	for _, setID in ipairs(bonusOrder) do
		local pieces = bonus[setID]
		local names = {}
		for i, p in ipairs(pieces) do names[i] = p.n end
		local name = Catalogue.CommonWords(names)
		if name == "" then name = Catalogue.CommonTail(names) end
		if name == "" then name = stemName(pieces) end
		if name == "" then name = "Set " .. setID end
		local copies = {}
		for i, p in ipairs(pieces) do copies[i] = copy(p) end
		local styles = splitStyles(copies)
		if styles then
			for i, ps in ipairs(styles) do
				sets[#sets + 1] = finish({ key = "set:" .. setID .. ":" .. i, setID = setID, bonus = true,
					name = name .. " (style " .. i .. " of " .. #styles .. ")", pieces = ps }, mode)
			end
		else
			sets[#sets + 1] = finish({ key = "set:" .. setID, setID = setID, bonus = true, name = name, pieces = pieces }, mode)
		end
		pause()
	end
	-- WHAT: Families of alike-named items without a game set number.
	local stems, stemOrder = {}, {}
	for _, it in ipairs(rest) do
		local s = Catalogue.StemOf(it.n)
		if s then
			if not stems[s] then stems[s] = {}; stemOrder[#stemOrder + 1] = s end
			table.insert(stems[s], it)
		end
		pause()
	end
	for _, stem in ipairs(stemOrder) do namedSets(stem, stems[stem], sets, mode); pause() end

	-- WHAT: The minimum size: named sets with fewer pieces are left out; game sets always stay.
	-- WHY:  PRD-001: named sets of at least the minimum size (3 by default since #16) plus the game's own sets, whatever
	--       their size.
	local kept = {}
	for _, s in ipairs(sets) do
		if s.bonus or #s.pieces >= minPieces then kept[#kept + 1] = s end
	end
	sortByName(kept)
	return { sets = kept, have = have, mode = mode, minPieces = minPieces }
end

-- WHAT: The looks (appearance numbers) of a set's pieces, as { [look] = true }, and how many there are.
-- WHY:  The merge compares sets by look only; the count tells a set with no looks (rings, trinkets) apart.
local function looksOf(s)
	local looks, n = {}, 0
	for _, p in ipairs(s.pieces) do
		if hasLook(p) and not looks[p.ap] then looks[p.ap] = true; n = n + 1 end
	end
	return looks, n
end

-- WHAT: True when every look in `looks` is also in `other`. WHY: The one fixed "covers" rule (ADR-021): appearance
--       numbers only, never names, so every client with the same game data gives the same answer.
local function within(looks, other)
	for ap in pairs(looks) do if not other[ap] then return false end end
	return true
end

-- WHAT: The better scan piece to stand for a look: the more collected one, then the lowest item number.
-- WHY:  The collected piece is the one with a grade; the item number makes ties the same in any input order.
local function betterPiece(a, b)
	if not b then return true end
	if (a.k or -1) ~= (b.k or -1) then return (a.k or -1) > (b.k or -1) end
	return a.id < b.id
end

-- WHAT: Merges transmog sets (from TransmogSets.Read) into a built catalogue: a scan set whose looks are all in one
--       transmog set is left out. Returns a new catalogue; its `replaced` maps each left-out set's key to the transmog
--       set that took its place (the lowest set number when several cover it). The inputs aren't changed; without
--       transmog sets the catalogue comes back as it is.
-- WHY:  ADR-021: a set the game lists shows once, under the game's name. Kept apart from Build so the --real check can
--       still compare the scan sets alone with GAH's web/sets.js. `pause` as in Build (#45).
function Catalogue.Merge(cat, tmogSets, pause)
	pause = pause or NoPause
	if not tmogSets or #tmogSets == 0 then return cat end
	-- WHAT: Each transmog set's looks, and the transmog sets holding each look.
	-- WHY:  A scan set is then compared only with sets sharing its first look, not with all of Retail's 3,500.
	local entries, holders = {}, {}
	for _, t in ipairs(tmogSets) do
		local e = { set = t, looks = (looksOf(t)), swap = {} }
		entries[#entries + 1] = e
		for ap in pairs(e.looks) do
			holders[ap] = holders[ap] or {}
			table.insert(holders[ap], e)
		end
		pause()
	end
	local out, coveredBy = {}, {}
	for _, s in ipairs(cat.sets) do
		local looks, n = looksOf(s)
		local winner
		-- WHAT: A set with no looks (rings, trinkets) is never covered. WHY: "Every look" of nothing would always be true.
		for _, e in ipairs(n > 0 and holders[next(looks)] or {}) do
			if within(looks, e.looks) then
				if not winner or e.set.setID < winner.set.setID then winner = e end
				-- WHAT: Remembers the scan set's piece for each look. WHY: See `swap` below.
				for _, p in ipairs(s.pieces) do
					if hasLook(p) and betterPiece(p, e.swap[p.ap]) then e.swap[p.ap] = p end
				end
			end
		end
		if winner then coveredBy[s.key] = winner else out[#out + 1] = s end
		pause()
	end
	for _, e in ipairs(entries) do
		local set = copy(e.set)
		set.pieces = {}
		for i, p in ipairs(e.set.pieces) do
			-- WHAT: Where the replaced scan set used another item for this look, that item is shown instead.
			-- WHY:  Grades are kept per item (ADR-006): the piece keeps its grade, and looting it again still counts (#42).
			local sp = e.swap[p.ap]
			set.pieces[i] = copy(sp and sp.id ~= p.id and sp or p)
		end
		markSharedLooks(set.pieces, cat.have)
		finish(set, cat.mode)
		-- WHAT: The class's armour type wins over the pieces' one. WHY: PRD-003 story 13: as the Sets tab sorts them.
		set.armor = e.set.armor or set.armor
		e.done = set
		out[#out + 1] = set
		pause()
	end
	local replaced = {}
	for key, e in pairs(coveredBy) do replaced[key] = e.done end
	sortByName(out)
	return { sets = out, have = cat.have, mode = cat.mode, minPieces = cat.minPieces, replaced = replaced }
end

-- WHAT: Leaves out every set with nothing to collect (no piece has a look). Changes and returns `cat`; `pause` as in Build.
-- WHY:  Such a set reads "0 / 0" and can never be finished; Retail's scan has whole families of them (#46). A step of its
--       own after Merge, so Build still gives the same list as GAH's web/sets.js, which keeps them.
function Catalogue.DropEmpty(cat, pause)
	pause = pause or NoPause
	local out = {}
	for _, s in ipairs(cat.sets) do
		if s.total > 0 then out[#out + 1] = s end
		pause()
	end
	cat.sets = out
	return cat
end

-- WHAT: The most common expansion among a set's pieces (their `exp`), or nil when none is known; and whether every
--       piece's expansion is known. A tie goes to the newer expansion.
-- WHY:  PRD-003: a scan set has no expansion of its own. The newer one wins because the set can't be finished before it;
--       a fixed rule also keeps the answer from depending on table order.
function Catalogue.ExpansionOf(set)
	local counts, best, allKnown = {}, nil, true
	for _, p in ipairs(set.pieces) do
		if p.exp then counts[p.exp] = (counts[p.exp] or 0) + 1 else allKnown = false end
	end
	for exp, n in pairs(counts) do
		if not best or n > counts[best] or (n == counts[best] and exp > best) then best = exp end
	end
	return best, allKnown
end

-- WHAT: Gives every scan set its `expansion`, asking `expansionOf(itemID)` (ns.Game.ItemExpansion) for each piece not
--       yet known. Transmog sets ("tmog:" keys) keep the game's. nil means unknown, shown as "Other".
-- WHY:  The game only knows an item's expansion once it has loaded the item, so this can be called again: known pieces
--       and finished sets (`expDone`) are skipped, and each unknown item is asked once per call. `pause` as in Build (#45).
function Catalogue.FillExpansions(cat, expansionOf, pause)
	pause = pause or NoPause
	local asked = {}
	for _, s in ipairs(cat.sets) do
		if not s.expDone and s.key:sub(1, 5) ~= "tmog:" then
			for _, p in ipairs(s.pieces) do
				if not p.exp then
					-- WHAT: false = asked, not known. WHY: nil would ask again for the next set holding the item.
					if asked[p.id] == nil then asked[p.id] = expansionOf(p.id) or false end
					p.exp = asked[p.id] or nil
				end
			end
			s.expansion, s.expDone = Catalogue.ExpansionOf(s)
		end
		pause()
	end
end

-- WHAT: Re-checks pieces not yet collected with `isOwned(itemID, sourceID)` (the live ATT check) and recounts every set.
--       isOwned returns two answers: this look is collected; ATT counts it through another item with the same look.
-- WHY:  Looks collected while playing must show without regrouping all items. Only pieces that aren't k = 2 are
--       asked, and each once: by source number for a transmog-set piece (Normal and Heroic can share an item number but
--       not a source), by item number for a scan piece.
function Catalogue.Recount(cat, isOwned)
	local asked = {}
	for _, s in ipairs(cat.sets) do
		for _, p in ipairs(s.pieces) do
			if p.ap ~= nil and p.k ~= 2 then
				local who = p.src and ("source:" .. p.src) or p.id
				if asked[who] == nil then
					local own, shared = isOwned(p.id, p.src)
					asked[who] = own and 2 or (shared and 1 or 0)
				end
				if asked[who] > 0 then p.k = asked[who] end
			end
		end
	end
	-- WHAT: A look newly collected through one piece counts for every other piece sharing it, in any set.
	-- WHY:  Two passes: the first gathers every collected look from all sets into `have`, the second marks and recounts,
	--       so a set listed before the one holding the collected piece still gets it.
	for _, s in ipairs(cat.sets) do markSharedLooks(s.pieces, cat.have) end
	for _, s in ipairs(cat.sets) do markSharedLooks(s.pieces, cat.have); Catalogue.Count(s, cat.mode) end
end
