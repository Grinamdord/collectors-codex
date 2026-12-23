-- Collector's Codex: the piece tracker.
-- WHAT: Notices a set piece being obtained, works out how (drop, quest reward, crafted, vendor buy), rolls its grade
--       and prints a chat line with the grade, band name and source.
-- WHY:  Issue #5 (PRD stories 15-17, 21). The signals are the ones issue #2 checked on WoW: Forever: the player's own
--       loot chat lines, QUEST_LOOT_RECEIVED and a hook on BuyMerchantItem. The combat log is forbidden on 12.x and
--       isn't needed. "You receive item:" lines with neither a quest nor a vendor signal are skipped (owner,
--       2026-12-17). Rolls and chat lines wait until combat ends; the grade uses the moment the piece was obtained,
--       so waiting doesn't change it.
local _, ns = ...
local Tracker = {}
ns.Tracker = Tracker

local WINDOW = 2    -- WHAT: Seconds a quest or vendor signal and its "You receive item:" line may be apart.
                    -- WHY:  #2 measured 0.2-0.8 s for vendor buys and the same moment for quest rewards.
local PUSH_WAIT = 1 -- WHAT: Seconds a "You receive item:" line waits before it's classified.
                    -- WHY:  QUEST_LOOT_RECEIVED can arrive just after the line; waiting lets either order pair up.
local MARK_AGE = 10 -- WHAT: Seconds a quest or vendor signal is kept. WHY: Unpaired signals mustn't pile up.

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: A Lua pattern from one of the game's format strings: magic characters escaped, "%s" (or "%1$s") becomes
--       the captured item link and "%d" the count, anchored at both ends.
-- WHY:  Built from the client's own LOOT_ITEM_* strings, so the lines are read in any client language.
function Tracker.ToPattern(fmt)
	local p = (fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"))
	-- WHAT: After escaping, "%s" reads "%%s" and "%1$s" reads "%%1%$s". WHY: Those are what get replaced.
	p = (p:gsub("%%%%%d%%%$s", "(.+)"))
	p = (p:gsub("%%%%%d%%%$d", "%%d+"))
	p = (p:gsub("%%%%s", "(.+)"))
	p = (p:gsub("%%%%d", "%%d+"))
	return "^" .. p .. "$"
end

-- WHAT: The game's loot-line format strings and what kind of line each is, the "x3" forms first.
-- WHY:  A single-item pattern would also match "[Item]x3." and swallow "x3" into the link, so the multiple forms
--       must be tried first. Only "SELF" lines: other players' loot isn't the player's.
local FORMATS = {
	{ "LOOT_ITEM_SELF_MULTIPLE", "loot" }, { "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "item" },
	{ "LOOT_ITEM_CREATED_SELF_MULTIPLE", "create" },
	{ "LOOT_ITEM_SELF", "loot" }, { "LOOT_ITEM_PUSHED_SELF", "item" }, { "LOOT_ITEM_CREATED_SELF", "create" },
}

local patterns -- WHAT: The built patterns, made on first use. WHY: The game's strings exist once the UI has loaded.

-- WHAT: The patterns in order, as { pattern, kind }; a format string the client doesn't have is left out.
-- WHY:  Built once and cached: the client's strings don't change in a session, and every loot line is matched.
function Tracker.Patterns()
	if patterns then return patterns end
	patterns = {}
	for _, f in ipairs(FORMATS) do
		local fmt = _G[f[1]]
		if type(fmt) == "string" then patterns[#patterns + 1] = { Tracker.ToPattern(fmt), f[2] } end
	end
	return patterns
end

-- WHAT: The item number in an item link or "item:ID" text, or nil.
-- WHY:  Grades are kept by item number, and chat lines and merchant links carry it only inside the link.
function Tracker.ItemID(link)
	return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

-- WHAT: Reads one loot chat line: its kind ("loot", "item" or "create"), item number and item link, or nil when it
--       isn't one of the player's own item lines.
-- WHY:  Only the *_SELF strings are matched, so party members' loot lines are never graded as the player's.
function Tracker.Parse(line)
	if type(line) ~= "string" then return nil end
	for _, p in ipairs(Tracker.Patterns()) do
		local link = line:match(p[1])
		local id = link and Tracker.ItemID(link)
		if id then return p[2], id, link end
	end
	return nil
end

-- WHAT: Removes and returns true for the first signal time in `list` within WINDOW seconds of `t`.
-- WHY:  Each signal pairs with one line, so two quick buys of the same item pair one to one (#2: 5 of 5).
local function Take(list, t)
	for i, mt in ipairs(list or {}) do
		if math.abs(mt - t) <= WINDOW then table.remove(list, i); return true end
	end
	return false
end

-- WHAT: The source of an item line: "drop" for "You receive loot:", "craft" for "You create:", and for "You receive
--       item:" "quest" or "vendor" when a matching signal (`marks.quest[id]` / `marks.vendor[id]`, lists of times)
--       is within WINDOW seconds of `t`; otherwise nil (skipped).
-- WHY:  Quest first: a quest reward is never bought, and QUEST_LOOT_RECEIVED names the exact item.
function Tracker.Classify(kind, itemID, t, marks)
	if kind == "loot" then return "drop" end
	if kind == "create" then return "craft" end
	if kind ~= "item" then return nil end
	if Take(marks.quest[itemID], t) then return "quest" end
	if Take(marks.vendor[itemID], t) then return "vendor" end
	return nil
end

-- WHAT: Records a quest or vendor signal for an item at time `t`, dropping signals older than MARK_AGE.
-- WHY:  The signal comes before or just after its chat line; old unpaired ones are dropped so they can't pair with a
--       later, unrelated hand-over of the same item.
function Tracker.Mark(marks, which, itemID, t)
	local all = marks[which]
	local list = {}
	for _, mt in ipairs(all[itemID] or {}) do if t - mt <= MARK_AGE then list[#list + 1] = mt end end
	list[#list + 1] = t
	all[itemID] = list
end

-- WHAT: The chat line for one roll: "[Item] 82 Superb (Drop)" for a first copy, "..., up from 40 Sturdy" when it beat
--       the saved grade, "[Item] rolled 40 Sturdy (Vendor), kept 82 Superb" when it didn't.
-- WHY:  PRD story 21: the grade comes with how the piece was obtained; a worse copy says what was kept. A rare or boss
--       drop with a luck record (#9) ends with it: "..., dropped in 3 kills, expected 20: lucky".
function Tracker.ChatLine(link, roll, old, luck)
	local G = ns.Grades
	local src = G.SOURCES[roll.src] or roll.src
	local tail = luck and (", " .. ns.Luck.Text(luck)) or ""
	if old and not G.Better(roll, old) then
		return link .. " rolled " .. G.Text(roll) .. " (" .. src .. "), kept " .. G.Text(old) .. tail
	end
	return link .. " " .. G.Text(roll) .. " (" .. src .. ")" .. (old and (", up from " .. G.Text(old)) or "") .. tail
end

-- ---------------------------------------------------------------------------------------------
-- Events: read the lines, pair the signals, grade after combat
-- ---------------------------------------------------------------------------------------------

local marks = { quest = {}, vendor = {} } -- WHAT: Recent quest and vendor signals by item number.
local pending = {}  -- WHAT: Classified pieces waiting to be graded: { id, src, at, link, luck }.
local index, indexCat -- WHAT: The set pieces with a look (piece records), by item number, and their catalogue.

-- WHAT: True while in combat. WHY: PRD story 49: stay quiet in combat.
local function InCombat() return InCombatLockdown and InCombatLockdown() end

-- WHAT: Every set piece with a look in the Album's set list, by item number, rebuilt when the list changes.
-- WHY:  Only pieces the Album counts get grades (as with the free roll). Data(true) reuses the Album's cached list
--       without a fresh ATT check, so this is cheap after the first build. The piece itself (not just `true`) is kept
--       because the luck score (#9) needs its source paths.
local function SetPieces()
	local cat = ns.Album.Data(true)
	if not cat then return nil end
	if cat ~= indexCat then
		index, indexCat = {}, cat
		for _, s in ipairs(cat.sets) do
			for _, p in ipairs(s.pieces) do if p.ap ~= nil then index[p.id] = p end end
		end
	end
	return index
end

-- WHAT: Session-only test switch ("/codex tracktest"): items that aren't set pieces also get a line naming the source
--       found, and nothing is saved for them. WHY: Each source can be checked in game with any item, without hunting
--       for a set piece from every source. Off after every /reload.
Tracker.test = false

-- WHAT: Turns the test switch on or off and says which. WHY: The slash command's entry point.
function Tracker.ToggleTest()
	Tracker.test = not Tracker.test
	ns.Print("tracker test " .. (Tracker.test and "on: every item obtained prints its source (until /reload)." or "off."))
end

local RECORD_WAIT = 3 -- WHAT: Seconds after grading before realm records are worked out (#12).

-- WHAT: Grades the waiting pieces that are set pieces and prints a line for each; others are dropped (or, in test
--       mode, named with their source). Waits while in combat (PLAYER_REGEN_ENABLED calls it again).
-- WHY:  PRD story 49: no grading or chat in combat. Each piece keeps the time it was obtained, so waiting doesn't
--       change its grade.
local function Flush()
	if InCombat() or #pending == 0 then return end
	local set = SetPieces()
	local list = pending
	pending = {}
	-- WHAT: No set list (no GAH item scan yet): nothing can be a set piece. WHY: The Album says how to make one.
	if not set then return end
	local graded = false
	for _, e in ipairs(list) do
		if set[e.id] then
			graded = true
			local roll, _, old = ns.Grades.Obtain(e.id, e.src, e.at)
			-- WHAT: A drop's luck, when it came from a rare or boss that lists it (#9). WHY: Other sources get none.
			local luck = e.src == "drop" and e.luck and ns.Luck and ns.Luck.Record(e.id, set[e.id], e.luck, e.at) or nil
			ns.Print(Tracker.ChatLine(e.link, roll, old, luck))
			-- WHAT: Tells the calendar where the piece was obtained (#13). WHY: A piece in today's Commission zone
			--       completes it. In pcall: a calendar bug mustn't stop grading.
			if ns.Calendar then
				local ok, err = pcall(ns.Calendar.OnPiece, e.zone, e.src)
				if not ok then ns.Print("calendar error: " .. tostring(err)) end
			end
			-- WHAT: Tells the season of the real roll (#15). WHY: Each real piece earns season points, a Masterwork is
			--       a Hall of Fame find. In pcall: a season bug mustn't stop grading.
			if ns.Season then
				local ok, err = pcall(ns.Season.OnRoll, roll, e.id, e.link)
				if not ok then ns.Print("season error: " .. tostring(err)) end
			end
		elseif Tracker.test then
			ns.Print(e.link .. ": " .. (ns.Grades.SOURCES[e.src] or e.src) .. (e.luck and Tracker.MobText(e.luck) or "")
				.. " (test: not a set piece, not graded)")
		end
	end
	-- WHAT: A real piece may finish or raise a realm record (#12), so records are worked out RECORD_WAIT seconds later.
	-- WHY:  Records need ATT's fresh collected state, which the tracker doesn't ask for at loot time and ATT may not
	--       have updated yet. In pcall: a records bug mustn't stop grading.
	if graded and ns.Records and C_Timer then
		C_Timer.After(RECORD_WAIT, function()
			local ok, err = pcall(ns.Records.Update)
			if not ok then ns.Print("records error: " .. tostring(err)) end
		end)
	end
end

-- WHAT: " from Hammerspine (NPC 1119, GAH has 7 kills)" for test mode. WHY: Shows in game that a drop's mob and GAH's
--       kill count are found, with any item, before a rare or boss set piece drops.
function Tracker.MobText(src)
	return " from " .. (src.name or "an unnamed mob") .. " (NPC " .. src.npc .. ", GAH has " .. src.kills
		.. (src.kills == 1 and " kill)" or " kills)")
end

-- WHAT: Queues one classified piece and grades it now unless in combat. `luck` = the drop's mob and kills, or nil.
--       The zone it was obtained in is kept with it.
-- WHY:  One path for every source, so combat deferral works the same for all of them. The zone is read now, not at
--       grading: a piece looted in combat is graded later, maybe after walking on, and must count where it was found
--       (the Daily Commission, #13).
local function Queue(id, src, at, link, luck)
	local zone = GetRealZoneText and GetRealZoneText() or ""
	pending[#pending + 1] = { id = id, src = src, at = at, link = link, luck = luck, zone = zone }
	Flush()
end

-- WHAT: One loot chat line. Drops and crafts are queued at once; "You receive item:" lines wait PUSH_WAIT seconds
--       for their quest or vendor signal. `at` (the saved, hashed time) is taken now, before any waiting.
-- WHY:  QUEST_LOOT_RECEIVED can arrive after the chat line (#2), and the grade must hash the moment obtained.
local function OnLootLine(msg)
	-- WHAT: Values the 12.x client marks as secret can't be read. WHY: PRD: secret values are ignored.
	if issecretvalue and issecretvalue(msg) then return end
	local kind, id, link = Tracker.Parse(msg)
	if not kind then return end
	local t, at = GetTime(), time()
	-- WHAT: For a drop, its mob and GAH's kill count right now (#9). WHY: Grading may wait for combat to end, and more
	--       kills by then would skew the count.
	local luck = kind == "loot" and ns.Luck and ns.Luck.Capture(id) or nil
	if kind ~= "item" then Queue(id, Tracker.Classify(kind, id, t, marks), at, link, luck); return end
	C_Timer.After(PUSH_WAIT, function()
		local src = Tracker.Classify(kind, id, t, marks)
		if src then Queue(id, src, at, link)
		-- WHAT: In test mode a skipped line says so. WHY: Shows an NPC hand-over really is skipped.
		elseif Tracker.test then ns.Print(link .. ": no quest or vendor signal (test: skipped)") end
	end)
end

-- WHAT: A vendor buy: marks the item bought. WHY: The "You receive item:" line follows 0.2-0.8 s later (#2).
local function OnBuy(index_)
	local id = GetMerchantItemLink and Tracker.ItemID(GetMerchantItemLink(index_))
	if id then Tracker.Mark(marks, "vendor", id, GetTime()) end
end

local events = CreateFrame("Frame")
events:RegisterEvent("CHAT_MSG_LOOT")
events:RegisterEvent("QUEST_LOOT_RECEIVED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, a1, a2)
	if event == "CHAT_MSG_LOOT" then
		OnLootLine(a1)
	elseif event == "QUEST_LOOT_RECEIVED" then
		-- WHAT: (questID, itemLink, quantity): marks the reward item. WHY: Pairs with its "You receive item:" line.
		local id = Tracker.ItemID(a2)
		if id then Tracker.Mark(marks, "quest", id, GetTime()) end
	elseif event == "PLAYER_REGEN_ENABLED" then
		Flush()
	end
end)
-- WHAT: Watches vendor buys without replacing the game's function. WHY: hooksecurefunc runs after it and can't taint.
if hooksecurefunc then hooksecurefunc("BuyMerchantItem", OnBuy) end
