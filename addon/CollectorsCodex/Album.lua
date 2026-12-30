-- Collector's Codex: the Album page. One card per set, with pieces owned of total, sorted and filtered.
-- WHAT: A collection journal for sets: a sidebar of level groups with finished/total counts ("Within reach" of the
--       highest character, all sets, each level range), a search box, Show, Armour and (mostly on Retail) Expansion
--       chips, a Sort button, and a grid of tiles (framed icon of the main piece, name, owned / total, bar; finished
--       in gold, not started dark).
-- WHY:  PRD-001 user stories 25 and 30: an album to fill, and a way to find what to chase. The layout follows the
--       owner's reference (a collection journal, ideas only, 2026-12-07); level groups replace zones because set
--       pieces are grouped by level.
local _, ns = ...
local Album = {}
ns.Album = Album

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: Each control's values in click order, and how each value reads on its button.
-- WHY:  Click-to-cycle buttons instead of dropdowns: the old dropdown menus were replaced in the 12.x engine, and a
--       plain button works the same on every client.
-- WHY (level "reach"): "Within reach" = sets that start at or below the highest character's level plus a margin.
--       It comes first (the starting view) because most sets are for levels no character has reached yet, and an
--       Album of mostly empty cards isn't fun to look at (owner, 2026-12-07).
Album.OPTIONS = {
	sort = { "name", "complete", "missing", "level" },
	armor = { "all", "Cloth", "Leather", "Mail", "Plate", "other" },
	level = { "reach", "all" },
	show = { "all", "finished", "started", "none" },
}
-- WHAT: One level choice per 10-level range, after "reach" and "all": 1-6 on Forever, up to the max level on Retail.
-- WHY:  PRD-003 #41: the ranges follow the game's max level. Built once at load: the max only changes with an
--       expansion, which comes with a restart.
for i = 1, #ns.Zones.Ranges() do Album.OPTIONS.level[#Album.OPTIONS.level + 1] = i end
local LABELS = {
	sort = { name = "Name", complete = "Most complete", missing = "Fewest missing", level = "Level" },
	armor = { all = "All", other = "Other" },
	show = { all = "All", finished = "Finished", started = "Started", none = "Not started" },
}

local TITLES = { sort = "Sort", armor = "Armour", level = "Level", show = "Show", expansion = "Expansion" }
local DASH = ns.C.DASH -- WHAT: An en dash, shared (ns.C in Core.lua, #29). WHY: Lua 5.1 source has no \u escapes.

-- WHAT: The text "lo–hi" for level range number i. WHY: One format for the button, the zone line and the group names.
local function RangeText(i)
	local r = ns.Zones.Ranges()[i]
	return r[1] .. DASH .. r[2]
end

-- WHAT: A sidebar group's name: "Within reach", "All sets", "Levels 21–30". WHY: The same range text as the button (#33).
function Album.GroupName(level)
	if level == "reach" then return "Within reach" end
	if level == "all" then return "All sets" end
	return "Levels " .. RangeText(level)
end

-- WHAT: Levels above the highest character still counted as "within reach".
-- WHY:  A few levels of headroom: the next sets to aim for, not only the ones the alts can already wear.
Album.REACH_MARGIN = 5

-- WHAT: An expansion choice's text: "All", "Other" or the expansion's short name.
local function ExpansionText(value)
	if value == "all" then return "All" end
	if value == "other" then return "Other" end
	return ns.Game.ExpansionName(value)
end

-- WHAT: A control's button text, e.g. "Armour: Cloth".
function Album.Label(key, value)
	local v
	if key == "level" then v = value == "all" and "All" or value == "reach" and "Within reach" or RangeText(value)
	elseif key == "expansion" then v = ExpansionText(value)
	else v = (LABELS[key] and LABELS[key][value]) or tostring(value) end
	return TITLES[key] .. ": " .. v
end

-- WHAT: The highest level among the alts (GAH's saved list) and the character logged in now, or 0 when unknown.
-- WHY:  The logged-in character may have levelled since GAH last saved it, so its live level counts too.
function Album.HighestLevel(alts, playerLevel)
	local top = type(playerLevel) == "number" and playerLevel or 0
	for _, a in ipairs(alts or {}) do if type(a.level) == "number" and a.level > top then top = a.level end end
	return top
end

-- WHAT: The highest level known now: GAH's saved alts and the character logged in. WHY: The Album and the Wardrobe need the
--       same number for "Within reach".
function Album.Highest()
	return Album.HighestLevel(ns.GahBridge.Alts(), UnitLevel and UnitLevel("player") or nil)
end

-- WHAT: The highest set level counted as within reach, or nil when no character level is known.
-- WHY:  nil makes "Within reach" show everything, so a missing GAH roster never empties the Album.
function Album.ReachLevel(highest)
	if not highest or highest <= 0 then return nil end
	return highest + Album.REACH_MARGIN
end

-- WHAT: The value after (step 1) or before (step -1) `value` in a control's list, wrapping round. `list` replaces the
--       control's own list. WHY: The expansion choices depend on the sets (Album.Expansions), so they aren't in OPTIONS.
function Album.Cycle(key, value, step, list)
	list = list or Album.OPTIONS[key]
	local at = 1
	for i, v in ipairs(list) do if v == value then at = i end end
	return list[((at - 1 + step) % #list) + 1]
end

-- WHAT: A set is finished when every piece with a look is collected (and it has at least one).
local function Finished(s) return s.total > 0 and s.collected >= s.total end

-- WHAT: A set's own level: the median of its pieces' levels (the lower middle one for an even count), cached on the
--       set; the middle of its level range when it has no pieces.
-- WHY:  Each set belongs to exactly one level group (incident-004: a set spanning 29-33 was listed under both 21-30
--       and 31-40). The median is where most of the set is wearable, so one odd low or high piece can't move it.
function Album.SetLevel(s)
	if s.level then return s.level end
	local levels = {}
	for _, p in ipairs(s.pieces or {}) do levels[#levels + 1] = (ns.SetCatalogue.PieceLevel(p)) end
	table.sort(levels)
	if #levels > 0 then s.level = levels[math.floor((#levels + 1) / 2)]
	else s.level = math.floor(((s.minLevel or 0) + (s.maxLevel or s.minLevel or 0)) / 2) end
	return s.level
end

-- WHAT: The level group number (index into Zones.Ranges()) a level falls in; below the first or above the last range
--       goes to that end. `ranges` may be passed in. WHY: Sets above the max level join the last range instead of
--       vanishing; Filter passes the ranges it already has, so they aren't rebuilt for every set.
function Album.GroupOf(level, ranges)
	ranges = ranges or ns.Zones.Ranges()
	for i, r in ipairs(ranges) do if level <= r[2] then return i end end
	return #ranges
end

-- WHAT: The expansion choices for these sets: "all", each expansion that has sets (oldest first), "other". nil when the
--       filter isn't offered: on Forever with fewer than two known expansions.
-- WHY:  PRD-003 #43. "Other" is always a choice, so sets with no known expansion can be found, but it doesn't count as an
--       expansion: on Forever, where the game may not say, every set is "other" and the filter would only be clutter.
function Album.Expansions(sets)
	local seen, list = {}, {}
	for _, s in ipairs(sets) do
		if s.expansion and not seen[s.expansion] then seen[s.expansion] = true; list[#list + 1] = s.expansion end
	end
	if #list < 2 and not ns.Game.IsRetail() then return nil end
	table.sort(list)
	table.insert(list, 1, "all")
	list[#list + 1] = "other"
	return list
end

-- WHAT: The expansion choice in force: the saved one if it's among `choices` (from Expansions), else "all".
-- WHY:  A saved choice must not hide sets while its control isn't there. The saved value itself is kept, so it applies
--       again once the game has loaded that expansion's items.
function Album.ExpansionChoice(saved, choices)
	for _, v in ipairs(choices or {}) do if v == saved then return v end end
	return "all"
end

-- WHAT: True when the set's name or one of its pieces' names contains `needle` (already lower-case).
-- WHY:  Searching "bloodmail" should find the set from any piece, not only by the set's name.
local function Matches(s, needle)
	if s.name:lower():find(needle, 1, true) then return true end
	for _, p in ipairs(s.pieces) do if p.n and p.n:lower():find(needle, 1, true) then return true end end
	return false
end

-- WHAT: The sets passing the filters. `opts` = { armor, level, show } as in OPTIONS, plus `reach` (from ReachLevel)
--       for level "reach", `expansion` (from ExpansionChoice; nil means all) and `search` (any text; empty means none).
-- WHY:  Armour "other" = sets with no armour type (jewellery, weapons, cloaks only). A set matches a level range when
--       its own level (SetLevel) is in it, so each set is in one range only. A set is within reach when its lowest
--       piece is: one piece already wearable makes it worth starting.
function Album.Filter(sets, opts)
	local out = {}
	local ranges = ns.Zones.Ranges()
	local range = type(opts.level) == "number" and ranges[opts.level] or nil
	local reach = opts.level == "reach" and opts.reach or nil
	-- WHAT: The search text, trimmed and lower-case, or nil. WHY: Case doesn't matter; spaces alone mean no search.
	local needle = type(opts.search) == "string" and opts.search:match("^%s*(.-)%s*$"):lower() or ""
	if needle == "" then needle = nil end
	for _, s in ipairs(sets) do
		local armorName = s.armor and ns.SetCatalogue.ARMOR[s.armor] or "other"
		local ok = opts.armor == "all" or opts.armor == armorName
		if ok and range then ok = Album.GroupOf(Album.SetLevel(s), ranges) == opts.level end
		if ok and reach then ok = (s.minLevel or 0) <= reach end
		-- WHAT: "other" matches a set with no known expansion. WHY: PRD-003 story 12: such a set is never lost.
		if ok and opts.expansion and opts.expansion ~= "all" then ok = (s.expansion or "other") == opts.expansion end
		if ok and opts.show == "finished" then ok = Finished(s) end
		if ok and opts.show == "started" then ok = s.collected > 0 and not Finished(s) end
		if ok and opts.show == "none" then ok = s.collected == 0 end
		if ok and needle then ok = Matches(s, needle) end
		if ok then out[#out + 1] = s end
	end
	return out
end

-- WHAT: Finished and total sets in each sidebar group (Within reach, All, each level range), whatever the other
--       filters. Returns { [level value] = { finished, total } }.
-- WHY:  The sidebar shows how far along each group is, like an album's index; the counts stay put while filtering.
function Album.GroupCounts(sets, reach)
	local out = {}
	for _, level in ipairs(Album.OPTIONS.level) do
		local list = Album.Filter(sets, { armor = "all", level = level, show = "all", reach = reach })
		local done = 0
		for _, s in ipairs(list) do if Finished(s) then done = done + 1 end end
		out[level] = { done, #list }
	end
	return out
end

-- WHAT: Sorts the list in place: "name", "complete" (share owned, highest first), "missing" (fewest pieces left
--       first, finished sets last), "level" (lowest first). Name breaks every tie.
-- WHY:  "Fewest missing" puts finished sets last because they have nothing left to chase.
function Album.Sort(list, by)
	local function name(a, b) return a.name:lower() < b.name:lower() end
	local function share(s) return s.total > 0 and s.collected / s.total or 0 end
	local function left(s) return Finished(s) and math.huge or (s.total - s.collected) end
	table.sort(list, function(a, b)
		if by == "complete" and share(a) ~= share(b) then return share(a) > share(b) end
		if by == "missing" and left(a) ~= left(b) then return left(a) < left(b) end
		-- WHAT: By the set's own level. WHY: The same level that places it in a sidebar group.
		if by == "level" and Album.SetLevel(a) ~= Album.SetLevel(b) then return Album.SetLevel(a) < Album.SetLevel(b) end
		if a.name:lower() ~= b.name:lower() then return name(a, b) end
		return a.key < b.key
	end)
	return list
end

local DOT = ns.C.DOT -- WHAT: A middle dot between spaces (ns.C in Core.lua, #29). WHY: Separates count and grade.

-- WHAT: A set's grade summary (Grades.SetGrade) from the saved grades, under counting `mode` (default: the Album's
--       current mode), or nil when the grade engine isn't loaded.
-- WHY:  One place the Album, its tooltip and the set page get a set's grade from, so all three agree.
function Album.GradeOf(s, mode)
	if not ns.Grades then return nil end
	return ns.Grades.SetGrade(s, ns.Grades.DB().pieces, mode or Album.mode or "looks")
end

-- WHAT: What one card shows: name, armour type, level, the count line, finished flag, the bar's fill (0 to 1), and
--       the edition (finished, graded sets only). `g` is the set's grade summary (Album.GradeOf), or nil.
-- WHY:  The count line carries the grade: a finished set reads "Gold · 82" (its edition is the achievement), a started
--       one "3 / 6 · 61 so far" (PRD story 27). A finished set with no graded piece yet still reads "Complete".
function Album.Card(s, g)
	local finished = Finished(s)
	local lvl = s.minLevel == s.maxLevel and tostring(s.minLevel or "?") or ((s.minLevel or "?") .. DASH .. (s.maxLevel or "?"))
	local grade = g and g.grade
	local count
	if finished then
		-- WHAT: "Complete" instead of "6 / 6". WHY: A finished set should read as an achievement, not a sum.
		count = grade and (g.edition .. DOT .. grade) or "Complete"
	else
		count = s.collected .. " / " .. s.total .. (grade and (DOT .. grade .. " so far") or "")
	end
	return {
		name = s.name,
		armor = s.armor and ns.SetCatalogue.ARMOR[s.armor] or "Any armour",
		level = "Level " .. lvl,
		count = count,
		finished = finished,
		fill = s.total > 0 and s.collected / s.total or 0,
		edition = finished and g and g.edition or nil,
	}
end

-- WHAT: The tooltip's grade line: "Grade 82 (Superb), Gold edition" for a finished set, "So far 61 (Fine), 3 of 6
--       pieces" for a started one, or nil when nothing collected is graded.
-- WHY:  The tile has room for the number only; the tooltip spells out the band and the edition.
function Album.GradeLine(g)
	if not g or not g.grade then return nil end
	if g.finished then return "Grade " .. g.grade .. " (" .. g.band .. "), " .. g.edition .. " edition" end
	return "So far " .. g.grade .. " (" .. g.band .. "), " .. g.collected .. " of " .. g.total .. " pieces"
end

-- WHAT: The piece pictured large on the card: the chest (or robe), else the legs, head or shoulders, else the first.
-- WHY:  The chest shows most of a set's look; the order falls back to the next most telling slot.
local MAIN_SLOTS = { "CHEST", "ROBE", "LEGS", "HEAD", "SHOULDER" } -- WHAT: GAH's slot names (INVTYPE_ removed).
-- WHAT: Returns that piece (the first match in MAIN_SLOTS order).
function Album.MainPiece(s)
	for _, slot in ipairs(MAIN_SLOTS) do
		for _, p in ipairs(s.pieces) do if p.e == slot then return p end end
	end
	return s.pieces[1]
end

-- WHAT: The line above the cards: "558 sets, 37 finished", or "120 of 558 sets shown, 10 finished" when filtered.
function Album.Summary(shown, all)
	local done = 0
	for _, s in ipairs(shown) do if Finished(s) then done = done + 1 end end
	-- WHAT: "1 set" / "N sets". WHY: Reads naturally when a filter leaves one set.
	local head = #shown == #all and (#all .. (#all == 1 and " set" or " sets")) or (#shown .. " of " .. #all .. " sets shown")
	return head .. ", " .. done .. " finished"
end

-- WHAT: The line under the summary: for "Within reach", the reach level and the levelling zones from the highest
--       character up to it; for a range, that range's levelling zones; "" for all levels.
-- WHY:  "Levelling zones", not "zones for the sets": most set pieces are world drops from any monster of about the
--       right level, so the zones say where to level, not where a set drops (owner, 2026-12-07).
function Album.ZoneLine(level, highest)
	-- WHAT: No zone line on Retail. WHY: The zone list is Forever's levelling zones, and Retail zones scale with the
	--       player (owner's choice, PRD-003 #41).
	if level == "all" or ns.Game.IsRetail() then return "" end
	if level == "reach" then
		local reach = Album.ReachLevel(highest)
		if not reach then return "No character levels known yet: showing every set." end
		local lo = math.max(1, highest)
		return "Sets up to level " .. reach .. " (highest character " .. highest .. "). Levelling zones for "
			.. lo .. DASH .. reach .. ": " .. table.concat(ns.Zones.ForRange(lo, reach), ", ")
	end
	local r = ns.Zones.Ranges()[level]
	return "Levelling zones for " .. RangeText(level) .. ": " .. table.concat(ns.Zones.ForRange(r[1], r[2]), ", ")
end

-- WHAT: The Album's saved control choices, created with defaults. WHY: The Album reopens filtered as it was left.
-- The settings version (`v`): 2 added "Within reach".
function Album.Settings()
	local db = ns.InitDB()
	db.album = db.album or {}
	local a = db.album
	-- WHAT: Saved choices from before "Within reach" existed switch to it once. WHY: It's the new starting view; after
	--       that the owner's own choice is kept.
	if a.v ~= 2 then a.level, a.v = "reach", 2 end
	for key, list in pairs(Album.OPTIONS) do
		-- WHAT: A saved value no longer in the list falls back to the first. WHY: Old saved data can't break the page.
		local valid = false
		for _, v in ipairs(list) do if v == a[key] then valid = true end end
		if not valid then a[key] = list[1] end
	end
	-- WHAT: The saved expansion: a number, "other", or "all" for anything else. WHY: Its choices depend on the sets, so
	--       only its kind is checked here; ExpansionChoice checks it against the sets.
	if type(a.expansion) ~= "number" and a.expansion ~= "other" then a.expansion = "all" end
	return a
end

-- ---------------------------------------------------------------------------------------------
-- Data: the set catalogue, cached
-- ---------------------------------------------------------------------------------------------

local cache -- WHAT: { key, cat, tmogCount } for the last build. WHY: Grouping ~10,000 items is done once, not on every open.
local job -- WHAT: The build under way: { key, co, tmogCount, started, async }, or nil. WHY: It may take several frames (#45).
local failed -- WHAT: { key, text } of the last build that gave no sets. WHY: The page's redraw must not start it again.
local waiting = {} -- WHAT: Work put off until the sets are ready: { label, fn }, in order (Album.WhenReady).

local toldWaiting -- WHAT: True once the "free roll waits" line was printed. WHY: Once a session, not on every redraw (#46).

-- WHAT: Milliseconds of building per frame. WHY: At 60 frames a second a frame lasts about 16, so the game stays smooth
--       and Forever's ~11,000 items are still done in moments.
Album.BUILD_MS = 8
-- WHAT: The pages' text while the sets are being built (the bytes are an ellipsis).
Album.BUILDING = "Building sets\226\128\166"
local NO_SCAN = "Global Alt Helper has no item data yet. Type /gah scanitems once, then reopen the Album."

-- WHAT: Says once, on Forever, that some sets now use the game's names; `replaced` is the merge's list of scan sets a
--       transmog set took the place of. WHY: PRD-003 story 27: a set's new name isn't a surprise. The mark is saved, so
--       it never prints again; Retail never had the old names, so it isn't told.
local function TellGameNames(replaced)
	local sets = ns.InitDB().sets
	if sets.gameNamesTold or not replaced or next(replaced) == nil or ns.Game.IsRetail() then return end
	sets.gameNamesTold = true
	ns.Print("some sets now use the game's own names, from the Collections window. Your pieces keep their grades.")
end

-- WHAT: Milliseconds since the game started, or nil where the game's clock is missing (tests).
local function Clock() return debugprofilestop and debugprofilestop() or nil end

-- WHAT: The pause function for job `j`: gives up the frame once BUILD_MS are used. Only every 16th call reads the clock.
-- WHY:  It is called for every item, so it must cost next to nothing. Without a clock it never waits: a one-frame build.
local function PauseFor(j)
	local calls = 0
	return function()
		calls = calls + 1
		if calls % 16 ~= 0 then return end
		local now = Clock()
		if now and now - j.started >= Album.BUILD_MS then coroutine.yield() end
	end
end

-- WHAT: Runs the waiting work, one entry per frame, each in ns.Safe.
-- WHY:  Each entry re-checks thousands of pieces with ATT; all at once would be the long frame #45 avoids. Work that still
--       finds no sets (a new build started) puts itself back.
local function RunWaiting()
	local w = table.remove(waiting, 1)
	if not w then return end
	ns.Safe(w.label, w.fn)
	if #waiting > 0 and not job then C_Timer.After(0, RunWaiting) end
end

-- WHAT: Pages that show sets. WHY: Only these are redrawn when a build ends; others have nothing new to show.
local SET_PAGES = { album = true, here = true, wardrobe = true, card = true, cards = true, set = true }

-- WHAT: After a build ends: redraws the open page if it was showing "Building sets", then starts the waiting work.
-- WHY:  A build that ended within the call that asked for it needs no redraw: that page gets its sets right away.
local function BuildEnded(j)
	if j.async and ns.CurrentPage and SET_PAGES[ns.CurrentPage() or ""] then ns.RefreshOpenPage() end
	if #waiting > 0 then C_Timer.After(0, RunWaiting) end
end

-- WHAT: One frame's share of job `j`; books the next frame while there is more to do.
local function Step(j)
	-- WHAT: A build replaced by a newer one (or dropped) stops here.
	if job ~= j then return end
	j.started = Clock()
	local ok, cat = coroutine.resume(j.co)
	if ok and coroutine.status(j.co) ~= "dead" then
		j.async = true
		C_Timer.After(0, function() Step(j) end)
		return
	end
	job = nil
	if not ok then
		-- WHAT: A bug in the build: say so once and keep the text for the pages. WHY: Trying again would fail the same way,
		--       on every redraw; a new scan, a changed setting or /reload does start a new build.
		failed = { key = j.key, text = "The sets could not be built. Type /reload to try again." }
		ns.Print("building the sets failed: " .. tostring(cat))
	elseif cat then
		cache, failed = { key = j.key, cat = cat, tmogCount = j.tmogCount }, nil
		TellGameNames(cat.replaced)
	elseif j.async then
		failed = { key = j.key, text = NO_SCAN }
	end
	BuildEnded(j)
end

-- WHAT: Starts building the sets for cache key `key` and does the first share at once. Any earlier build is dropped.
-- WHY:  Copying GAH's items, grouping, the transmog sets, the merge and the expansions all pause, so none of them holds up
--       a frame. A small build ends within this call.
local function StartBuild(key, mode, minPieces, tmogCount)
	local j = { key = key, tmogCount = tmogCount }
	local pause = PauseFor(j)
	j.co = coroutine.create(function()
		local items = ns.GahBridge.Items(nil, pause)
		if not items then return nil end
		local scan = ns.SetCatalogue.Build(items, { mode = mode, minPieces = minPieces, pause = pause })
		-- WHAT: No transmog sets without TransmogSets.lua. WHY: After an update, a new file only loads after a full restart.
		local T = ns.TransmogSets
		local cat = ns.SetCatalogue.Merge(scan, T and T.Read(items, pause) or {}, pause)
		-- WHAT: Sets with nothing to collect go here. WHY: Every page reads its sets from this one list (#46).
		ns.SetCatalogue.DropEmpty(cat, pause)
		ns.SetCatalogue.FillExpansions(cat, ns.Game.ItemExpansion, pause)
		-- WHAT: Items that loaded during the build. WHY: Reading a set asks for its items, and many arrive before the end (#52).
		if T then T.FillLate(cat, pause) end
		return cat
	end)
	job = j
	Step(j)
end

-- WHAT: While the sets are being built, keeps `fn` to run once they're ready and returns true; else returns false.
--       A `label` already waiting isn't added again.
-- WHY:  For work no page redraw repeats (grading loot, the popup's snapshot, realm records, a card request): it must be
--       late, not lost (#45).
function Album.WhenReady(label, fn)
	if not job then return false end
	for _, w in ipairs(waiting) do if w.label == label then return true end end
	waiting[#waiting + 1] = { label = label, fn = fn }
	return true
end

-- WHAT: The current set catalogue (GAH's scan sets merged with the game's transmog sets), rebuilt when ATT's mode, the
--       minimum size, GAH's item scan or the number of transmog sets changes; then, unless
--       `skipCheck`, every piece not yet owned is re-checked with ATT. Returns the catalogue, or nil and the text to
--       show instead (also while a build is still running, see Album.WhenReady).
-- WHY:  Looks collected while playing show the next time the Album opens, without regrouping. A filter click only
--       re-sorts what is already known, so it skips the ATT check (thousands of lookups) and stays instant.
function Album.Data(skipCheck)
	local minPieces = ns.InitDB().sets.minPieces
	-- WHAT: How many transmog sets the game lists; a skipCheck call reuses the last count.
	-- WHY:  A patch adding sets rebuilds the list (#42). Counting walks Retail's 3,500 sets, so filter clicks don't.
	--       The guard covers a /reload after an update: a new file only loads after a full restart.
	local T = ns.TransmogSets
	local last = job or cache
	local tmogCount = skipCheck and last and last.tmogCount or (T and T.Count() or 0)
	-- WHAT: The cache key: counting mode (GAH's saved one when ATT can't be asked live), minimum size, GAH's scan time,
	--       transmog-set count. WHY: Any of them changes the set list, also in the middle of a build.
	local mode = ns.AttBridge.Mode(ns.GahBridge.ItemsSavedMode())
	local key = mode .. ":" .. minPieces .. ":" .. tostring(ns.GahBridge.ItemsScannedAt()) .. ":" .. tmogCount
	if cache and cache.key == key then
		-- WHAT: A build for other settings is dropped when they change back. WHY: The sets here are the right ones; work
		--       waiting for that build can run with them.
		if job then
			job = nil
			if #waiting > 0 then C_Timer.After(0, RunWaiting) end
		end
	else
		if failed and failed.key == key then return nil, failed.text end
		if not (job and job.key == key) then StartBuild(key, mode, minPieces, tmogCount) end
		if job then return nil, Album.BUILDING end
		if not cache or cache.key ~= key then return nil, failed and failed.key == key and failed.text or NO_SCAN end
	end
	if not skipCheck then
		-- WHAT: Expansions still unknown are asked again on every checked call. WHY: The game loads items in the background,
		--       so sets first under "Other" find their expansion the next time a page opens (#43); filter clicks stay instant.
		ns.SetCatalogue.FillExpansions(cache.cat, ns.Game.ItemExpansion)
		-- WHAT: The same for names and levels of items the game hadn't loaded (#52).
		if T then T.FillLate(cache.cat) end
		ns.SetCatalogue.Recount(cache.cat, ns.AttBridge.Checker())
		-- WHAT: The one-time free roll, right after a fresh ATT check, and a chat line saying how many pieces it graded.
		-- WHY:  It needs pieces' owned state as ATT sees it now; this runs at login (the popup's snapshot), so the free
		--       roll happens without opening anything. Grades.FreeRoll does nothing once it has run.
		local scannedAt = ns.GahBridge.ItemsScannedAt()
		local n = ns.Grades and ns.Grades.FreeRoll(cache.cat, scannedAt)
		if n then
			ns.Print("free roll: " .. n .. " collected set pieces graded. Hover a set in the Album to see its grade.")
		elseif ns.Grades and not scannedAt and not toldWaiting and ns.Grades.FreeRollDue() then
			-- WHAT: Says why nothing is graded yet. WHY: Someone who stopped the scan would otherwise never learn that the
			--       free roll is waiting for it (#46).
			toldWaiting = true
			ns.Print("the free roll waits for Global Alt Helper's item scan to finish. Type /gah scanitems to start or "
				.. "resume it, then reopen the Codex.")
		end
	end
	return cache.cat
end

-- WHAT: Forgets the cached catalogue and any build under way. WHY: Tests start clean; a later "rescan" button can use it.
function Album.ClearCache() cache, job, failed, waiting = nil, nil, nil, {} end

-- ---------------------------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------------------------

-- WHAT: Layout sizes. The sidebar on the left; the controls, summary and tile grid to its right.
local SIDE_W, SIDE_ROW_H = 190, 26
local MAIN_X = SIDE_W + 12 -- WHAT: Where the right-hand part starts.
local COLS, TILE_W, TILE_H, GAP = 5, 104, 124, 8
local ROW_H = TILE_H + GAP
-- WHAT: Tile rows kept as frames. WHY: The grid shows about three rows; one spare covers a part-scrolled view.
local POOL_ROWS = 4
local ICON = 44
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark" -- WHAT: Shown while an item's icon isn't known.
local GOLD, GREY_EDGE = ns.C.GOLD, { 0.32, 0.30, 0.26 }
-- WHAT: Each edition's colour for a finished tile's border, name, count and bar; gold when not yet graded.
-- WHY:  The edition should be visible at a glance across the grid, like foil on a card. Silver is a cool blue-steel,
--       not a light grey: a light grey looked the same as the white names of started sets (owner, 2026-12-17).
local EDITION_COLOURS = { Bronze = { 0.80, 0.50, 0.20 }, Silver = { 0.55, 0.68, 0.88 }, Gold = GOLD, Masterwork = { 1, 0.5, 0.1 } }
Album.EDITION_COLOURS = EDITION_COLOURS

-- WHAT: An item's icon (a texture file number) from its item number.
-- WHY:  The game knows every item's icon without a server round trip; the 12.x engine has C_Item.GetItemIconByID,
--       older clients the global GetItemIcon.
local function ItemIcon(id)
	local f = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
	local icon = f and id and f(id)
	return icon or QUESTION
end
-- WHAT: Shared with the set-progress popup. WHY: One place that knows how to get an item's icon.
Album.ItemIcon = ItemIcon

-- WHAT: The shared 1-pixel border and its recolouring (Core.lua). WHY: One look for every page's tiles (#21).
local Border, Paint = ns.UI.Border, ns.UI.Paint

-- WHAT: Hides the game tooltip. WHY: One OnLeave handler shared by every chip and tile.
local function HideTooltip() if GameTooltip then GameTooltip:Hide() end end

-- WHAT: A flat button (dark fill, thin border, label) that shows when it is the selected one: gold border and text.
-- WHY:  Used for the sidebar groups and the filter chips; one look for "this is the current choice" everywhere.
local function Chip(parent, w, h, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints()
	b.edges = Border(b)
	b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	b.label:SetPoint("LEFT", 8, 0)
	b.label:SetPoint("RIGHT", -8, 0)
	b.label:SetJustifyH("LEFT")
	b.label:SetWordWrap(false)
	b.right = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.right:SetPoint("RIGHT", -8, 0)
	b:SetScript("OnClick", onClick)
	-- WHAT: A light lift on hover. WHY: Shows the chip can be clicked.
	b:SetScript("OnEnter", function(self) if not self.selected then self.bg:SetColorTexture(0.2, 0.19, 0.17, 0.95) end end)
	b:SetScript("OnLeave", function(self) if not self.selected then self.bg:SetColorTexture(0.1, 0.1, 0.1, 0.9) end end)
	return b
end

-- WHAT: Draws a chip selected or not.
local function Select(b, on)
	b.selected = on
	b.bg:SetColorTexture(on and 0.24 or 0.1, on and 0.2 or 0.1, on and 0.08 or 0.1, on and 0.95 or 0.9)
	Paint(b.edges, on and GOLD or GREY_EDGE)
	if on then b.label:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) else b.label:SetTextColor(0.95, 0.95, 0.95) end
end

-- WHAT: The tooltip for a tile: name, armour and level, then each piece with its icon, green when owned.
-- WHY:  Shows which pieces are still missing without leaving the Album; the icons match the bags.
local function TileTooltip(tile)
	local s = tile.set
	if not s or not GameTooltip then return end
	local g = Album.GradeOf(s)
	local t = Album.Card(s, g)
	GameTooltip:SetOwner(tile, "ANCHOR_RIGHT")
	GameTooltip:SetText(s.name)
	GameTooltip:AddLine(t.armor .. ", " .. t.level:lower() .. (s.levelGuessed and " (estimated)" or ""), 0.8, 0.8, 0.8)
	GameTooltip:AddLine(t.count, 1, 0.82, 0)
	-- WHAT: The grade spelled out, in the edition's colour (gold while unfinished). WHY: The tile shows the number only.
	local line = Album.GradeLine(g)
	if line then
		local c = EDITION_COLOURS[t.edition] or GOLD
		GameTooltip:AddLine(line, c[1], c[2], c[3])
	end
	-- WHAT: The set's realm record, light blue. WHY: PRD story 29: what to beat, on the set's card (#12).
	local rec = ns.Records and ns.Records.Line(s.key)
	if rec then GameTooltip:AddLine(rec, 0.5, 0.8, 1) end
	local mode = Album.mode or "looks"
	for _, p in ipairs(s.pieces) do
		if p.ap ~= nil then
			local text = "|T" .. ItemIcon(p.id) .. ":16:16|t " .. p.n
			if ns.SetCatalogue.IsCollected(p, mode) then
				-- WHAT: An owned piece's grade after its name. WHY: Shows which pieces pull the set's grade up or down.
				local r = ns.Grades and ns.Grades.Of(p.id)
				GameTooltip:AddLine(text .. (r and ("  |cffbbbbbb" .. ns.Grades.Text(r) .. "|r") or ""), 0.3, 1, 0.3)
			else
				GameTooltip:AddLine(text, 0.55, 0.55, 0.55)
			end
		end
	end
	GameTooltip:Show()
end

-- WHAT: Makes one tile: dark panel and border, framed icon, name (two lines), count, progress bar.
local function NewTile(parent)
	local c = CreateFrame("Frame", nil, parent)
	c:SetSize(TILE_W, TILE_H)
	c.bg = c:CreateTexture(nil, "BACKGROUND")
	c.bg:SetAllPoints()
	c.edges = Border(c)
	-- WHAT: The icon sits in a black slot with its own border, like an item slot.
	local slot = CreateFrame("Frame", nil, c)
	slot:SetSize(ICON + 6, ICON + 6)
	slot:SetPoint("TOP", 0, -10)
	local slotBg = slot:CreateTexture(nil, "BACKGROUND")
	slotBg:SetAllPoints()
	slotBg:SetColorTexture(0, 0, 0, 1)
	c.slotEdges = Border(slot)
	c.icon = slot:CreateTexture(nil, "ARTWORK")
	c.icon:SetSize(ICON, ICON)
	c.icon:SetPoint("CENTER")
	-- WHAT: Trim the icon's built-in edge. WHY: Game icons carry a light rim that looks messy inside a slot border.
	c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	c.name = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	c.name:SetPoint("TOP", slot, "BOTTOM", 0, -6)
	c.name:SetWidth(TILE_W - 10)
	c.name:SetHeight(24)
	c.name:SetJustifyH("CENTER")
	c.name:SetJustifyV("TOP")
	-- WHAT: At most two lines, cut with "...". WHY: A long set name must not run into the count below.
	if c.name.SetMaxLines then c.name:SetMaxLines(2) end
	c.count = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	c.count:SetPoint("BOTTOM", 0, 13)
	local track = c:CreateTexture(nil, "ARTWORK")
	track:SetColorTexture(0.22, 0.21, 0.19, 1)
	track:SetPoint("BOTTOMLEFT", 8, 6)
	track:SetSize(TILE_W - 16, 4)
	c.fill = c:CreateTexture(nil, "OVERLAY")
	c.fill:SetPoint("BOTTOMLEFT", 8, 6)
	c.fill:SetHeight(4)
	c:EnableMouse(true)
	c:SetScript("OnEnter", TileTooltip)
	c:SetScript("OnLeave", HideTooltip)
	-- WHAT: A left click opens the set's page. WHY: Issue #20: every set has a page with the character wearing it.
	c:SetScript("OnMouseUp", function(self, button)
		if button == "LeftButton" and self.set and ns.ShowSet then HideTooltip(); ns.ShowSet(self.set.key) end
	end)
	return c
end

-- WHAT: Fills a tile from a set.
-- WHY:  Three looks: finished (border, name, count and bar in the edition's colour, gold until graded; warm panel),
--       started (normal), not started (dark, shadowed icon and dim name, kept readable: the owner wants the names
--       visible, 2026-12-07).
local function FillTile(c, s)
	local t = Album.Card(s, Album.GradeOf(s))
	local colour = EDITION_COLOURS[t.edition] or GOLD
	c.set = s
	c.name:SetText(t.name)
	c.count:SetText(t.count)
	local main = Album.MainPiece(s)
	c.icon:SetTexture(ItemIcon(main and main.id))
	local started = s.collected > 0
	c.icon:SetDesaturated(not started)
	if started then c.icon:SetVertexColor(1, 1, 1) else c.icon:SetVertexColor(0.35, 0.35, 0.35) end
	if t.finished then
		c.bg:SetColorTexture(0.2, 0.15, 0.05, 0.95)
		Paint(c.edges, colour); Paint(c.slotEdges, colour)
		c.name:SetTextColor(colour[1], colour[2], colour[3])
		c.count:SetTextColor(colour[1], colour[2], colour[3])
	else
		c.bg:SetColorTexture(0.11, 0.105, 0.1, 0.92)
		Paint(c.edges, GREY_EDGE); Paint(c.slotEdges, { 0.4, 0.38, 0.33 })
		if started then c.name:SetTextColor(0.95, 0.95, 0.95) else c.name:SetTextColor(0.6, 0.6, 0.6) end
		c.count:SetTextColor(0.7, 0.7, 0.7)
	end
	-- WHAT: Bar width by share owned (a sliver at 0 so the bar never vanishes); the edition's colour when finished,
	--       green otherwise.
	c.fill:SetWidth(math.max(1, (TILE_W - 16) * t.fill))
	if t.finished then c.fill:SetColorTexture(colour[1], colour[2], colour[3], 1) else c.fill:SetColorTexture(0.2, 0.75, 0.3, 1) end
end

-- WHAT: Places the pooled tiles on the rows now in view. WHY: 558 sets would be 558 frames; drawing only what is
--       visible keeps the window light and scrolling smooth.
local function Layout(frame)
	local list = frame.list or {}
	local first = math.floor((frame.scroll:GetVerticalScroll() or 0) / ROW_H)
	for j = 0, POOL_ROWS - 1 do
		local row = first + j
		for col = 0, COLS - 1 do
			local tile = frame.tiles[j * COLS + col + 1]
			local s = list[row * COLS + col + 1]
			if s then
				tile:ClearAllPoints()
				tile:SetPoint("TOPLEFT", col * (TILE_W + GAP), -row * ROW_H)
				FillTile(tile, s)
				tile:Show()
			else
				tile.set = nil
				tile:Hide()
			end
		end
	end
end

-- WHAT: Redraws after a filter change: back to the top, and without the ATT re-check (see Album.Data).
local function Refilter(frame)
	frame.scroll:SetVerticalScroll(0)
	frame.filterOnly = true
	ns.ShowPage("album")
end

-- WHAT: A chip's width from its label's length. WHY: Short labels get small chips, as in a tab strip.
local function ChipWidth(text) return 18 + 7 * #text end
-- WHAT: Shared with the Cards tab. WHY: Its armour filter looks and works like this page's.
Album.Chip, Album.SelectChip, Album.ChipWidth = Chip, Select, ChipWidth

-- WHAT: A row of chips for one control (`key` in OPTIONS), left to right from (x, y); widths by label length.
local function ChipRow(frame, key, x, y, labels)
	frame.chips[key] = {}
	for _, value in ipairs(Album.OPTIONS[key]) do
		local text = labels[value] or tostring(value)
		local w = ChipWidth(text)
		local b = Chip(frame, w, 22, function()
			Album.Settings()[key] = value
			Refilter(frame)
		end)
		b:SetPoint("TOPLEFT", x, y)
		b.label:SetText(text)
		b.label:SetJustifyH("CENTER")
		b.value = value
		x = x + w + 4
		frame.chips[key][#frame.chips[key] + 1] = b
	end
	return x
end

-- WHAT: Layout of the expansion chips: the width they wrap at, and the height of one line of chips.
local MAIN_W, LINE_H = 596, 28

-- WHAT: Where chips of these widths go, wrapping at `max`: a list of { x, line } (line 0 is the first) and the number of
--       lines. WHY: Retail's expansions don't fit one line, and each new expansion adds a chip.
function Album.WrapChips(widths, max)
	local out, x, line = {}, 0, 0
	for i, w in ipairs(widths) do
		if x > 0 and x + w > max then x, line = 0, line + 1 end
		out[i] = { x, line }
		x = x + w + 4
	end
	return out, #widths > 0 and line + 1 or 0
end

-- WHAT: Places the summary, zone line and tile grid `shift` below their usual places.
-- WHY:  They make room for the expansion chips only while those show, so Forever's Album keeps its layout.
local function PlaceBelow(frame, shift)
	frame.summary:ClearAllPoints()
	frame.summary:SetPoint("TOPLEFT", MAIN_X, -58 - shift)
	frame.zones:ClearAllPoints()
	frame.zones:SetPoint("TOPLEFT", MAIN_X, -74 - shift)
	frame.zones:SetPoint("RIGHT", -4, 0)
	frame.scroll:ClearAllPoints()
	frame.scroll:SetPoint("TOPLEFT", MAIN_X, -104 - shift)
	frame.scroll:SetPoint("BOTTOMRIGHT", -26, 0)
end

-- WHAT: Shows one chip per expansion choice under the Armour row, `choice` selected; no `choices` hides them all.
-- WHY:  The choices follow the sets, so the chips are filled on each refresh and reused, unlike the fixed rows.
local function FillExpansionChips(frame, choices, choice)
	choices = choices or {}
	local texts, widths = {}, {}
	for i, value in ipairs(choices) do
		-- WHAT: "All expansions" on the first chip. WHY: Says what the row filters, as "All armour" does.
		texts[i] = value == "all" and "All expansions" or ExpansionText(value)
		widths[i] = ChipWidth(texts[i])
	end
	local places, lines = Album.WrapChips(widths, MAIN_W)
	for i, value in ipairs(choices) do
		local b = frame.expansionChips[i]
		if not b then
			b = Chip(frame, widths[i], 22, function(self)
				Album.Settings().expansion = self.value
				Refilter(frame)
			end)
			b.label:SetJustifyH("CENTER")
			frame.expansionChips[i] = b
		end
		b.value = value
		b:SetSize(widths[i], 22)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", MAIN_X + places[i][1], -56 - places[i][2] * LINE_H)
		b.label:SetText(texts[i])
		Select(b, value == choice)
		b:Show()
	end
	for i = #choices + 1, #frame.expansionChips do frame.expansionChips[i]:Hide() end
	PlaceBelow(frame, lines * LINE_H)
end

-- WHAT: Builds the page's widgets (once): the sidebar of groups, the search box, the Show and Armour chips, the Sort
--       button, the summary and zone lines, and the tile grid.
local function Build(frame)
	-- WHAT: The sidebar: a dark panel with a header and one chip per level group.
	local side = CreateFrame("Frame", nil, frame)
	side:SetPoint("TOPLEFT", 0, 0)
	side:SetPoint("BOTTOMLEFT", 0, 0)
	side:SetWidth(SIDE_W)
	local sideBg = side:CreateTexture(nil, "BACKGROUND")
	sideBg:SetAllPoints()
	sideBg:SetColorTexture(0.06, 0.06, 0.06, 0.85)
	Paint(Border(side), GREY_EDGE)
	local head = side:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	head:SetPoint("TOPLEFT", 10, -10)
	head:SetText("Sets")
	frame.sideCount = side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.sideCount:SetPoint("TOPRIGHT", -10, -12)
	frame.groups = {}
	for i, level in ipairs(Album.OPTIONS.level) do
		local b = Chip(side, SIDE_W - 12, SIDE_ROW_H - 2, function()
			Album.Settings().level = level
			Refilter(frame)
		end)
		b:SetPoint("TOPLEFT", 6, -36 - (i - 1) * SIDE_ROW_H)
		b.label:SetText(Album.GroupName(level))
		b.value = level
		frame.groups[i] = b
	end

	-- WHAT: First control row: search box, then the Show chips.
	frame.chips = {}
	local search = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
	search:SetSize(170, 22)
	search:SetPoint("TOPLEFT", MAIN_X + 6, 0)
	search:SetAutoFocus(false)
	-- WHAT: Filter as you type. WHY: HookScript keeps the template's own placeholder and clear-button handling.
	search:HookScript("OnTextChanged", function(self)
		frame.searchText = self:GetText()
		Refilter(frame)
	end)
	frame.search = search
	ChipRow(frame, "show", MAIN_X + 186, 0, LABELS.show)
	-- WHAT: Second row: the Armour chips, then the Sort button (left-click forward, right-click back).
	local x = ChipRow(frame, "armor", MAIN_X, -28, { all = "All armour", other = "Other" })
	local sort = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	sort:SetSize(150, 22)
	sort:SetPoint("TOPLEFT", x + 8, -28)
	sort:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	sort:SetScript("OnClick", function(_, mouse)
		local a = Album.Settings()
		a.sort = Album.Cycle("sort", a.sort, mouse == "RightButton" and -1 or 1)
		Refilter(frame)
	end)
	frame.sort = sort
	-- WHAT: The expansion chips, made on refresh (FillExpansionChips). WHY: Which ones exist depends on the sets.
	frame.expansionChips = {}

	frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.zones = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.zones:SetJustifyH("LEFT")

	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	frame.content = CreateFrame("Frame", nil, scroll)
	-- WHAT: Exactly the tiles' width (no gap after the last column). WHY: Fits the scroll area without overflowing it.
	frame.content:SetSize(COLS * TILE_W + (COLS - 1) * GAP, 1)
	scroll:SetScrollChild(frame.content)
	-- WHAT: Re-place the tiles whenever the view scrolls. WHY: HookScript keeps the template's own scroll handling.
	scroll:HookScript("OnVerticalScroll", function() Layout(frame) end)
	frame.scroll = scroll
	PlaceBelow(frame, 0)
	frame.tiles = {}
	for i = 1, POOL_ROWS * COLS do frame.tiles[i] = NewTile(frame.content) end
end

-- WHAT: The sets to list under the saved choices `a` (armor, level, show, sort, expansion), `reach` (from ReachLevel) and
--       a page's search text; also returns the expansion choices (nil hides the control) and the one in force.
-- WHY:  The Wardrobe lists its sets with this too, so "same filters as the Album" holds exactly.
function Album.List(sets, a, reach, search)
	local choices = Album.Expansions(sets)
	local expansion = Album.ExpansionChoice(a.expansion, choices)
	local list = Album.Filter(sets, { armor = a.armor, level = a.level, show = a.show, reach = reach, search = search,
		expansion = expansion })
	return Album.Sort(list, a.sort), choices, expansion
end

-- WHAT: Fills the page: current sets, filtered and sorted by the saved choices. WHY: Called each time it is shown.
local function Refresh(frame)
	local a = Album.Settings()
	for _, key in ipairs({ "show", "armor" }) do
		for _, b in ipairs(frame.chips[key]) do Select(b, b.value == a[key]) end
	end
	for _, b in ipairs(frame.groups) do Select(b, b.value == a.level) end
	frame.sort:SetText(Album.Label("sort", a.sort))
	local highest = Album.Highest()
	local reach = Album.ReachLevel(highest)
	frame.zones:SetText(Album.ZoneLine(a.level, highest))
	local cat, why = Album.Data(frame.filterOnly)
	frame.filterOnly = nil
	if not cat then
		frame.summary:SetText(why)
		frame.sideCount:SetText("")
		for _, b in ipairs(frame.groups) do b.right:SetText("") end
		frame.list = {}
		FillExpansionChips(frame, nil)
		frame.content:SetHeight(1)
		Layout(frame)
		return
	end
	-- WHAT: The counting mode, for the tile tooltips. WHY: "Owned" in the tooltip must match the count on the tile.
	Album.mode = cat.mode
	-- WHAT: Each group's "finished/total", and the whole Album's finished count in the header.
	local counts = Album.GroupCounts(cat.sets, reach)
	for _, b in ipairs(frame.groups) do
		local n = counts[b.value]
		b.right:SetText(n[1] .. "/" .. n[2])
	end
	frame.sideCount:SetText(counts.all[1] .. " finished")
	local list, choices, expansion = Album.List(cat.sets, a, reach, frame.searchText)
	FillExpansionChips(frame, choices, expansion)
	frame.list = list
	frame.summary:SetText(Album.Summary(list, cat.sets))
	frame.content:SetHeight(math.max(1, math.ceil(#list / COLS) * ROW_H))
	Layout(frame)
end

ns.RegisterPage({ id = "album", title = "Album", Build = Build, Refresh = Refresh })
