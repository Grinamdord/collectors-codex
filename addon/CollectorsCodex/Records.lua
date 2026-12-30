-- Collector's Codex: realm records (issue #12). The best grade per set on the realm, with its holder and date.
-- WHAT: Each client keeps the realm's records and merges every record it hears of: the higher grade wins, and at the
--       same grade the earlier date. A player's own record for a set counts only real grades (not the free roll).
--       New or better own records are whispered to the Codex users online; a client asks two users for all their
--       records once per session; a beaten record of yours gets a quiet chat line.
-- WHY:  PRD stories 19, 29, 34, 41-43. The owner's choices (2026-12-22): a set has a record grade only when it is
--       finished and every piece has a real grade; records held add to the card score; records show in the Album
--       tooltip, the set page and Wardrobe, the Here page and the Card.
local _, ns = ...
-- WHAT: Where the community doesn't run (Retail, for now), this file stops here and ns.Records stays unset.
-- WHY:  PRD-003 #40: nothing is counted or shown on Retail until release 2 keeps it per realm (#47); every page and
--       the tracker already skip a missing ns.Records, so they need no Retail checks of their own.
if not ns.Game.Community() then return end
local Records = {}
ns.Records = Records

-- WHAT: `unpack` is global in WoW's Lua 5.1 and table.unpack in the tests' Lua 5.3. WHY: One name for both.
local unpack = unpack or table.unpack

Records.SYNC_ASKS = 2   -- WHAT: Users asked for a sync per session. WHY: PRD-001: a newcomer asks one or two users.
Records.SYNC_GAP = 60   -- WHAT: Seconds before the same player's sync request is answered again.
Records.MAX_SEND = 150  -- WHAT: The most records sent in one sync answer. WHY: About 50 messages, the queue's size.
Records.FIELDS = 6      -- WHAT: Fields per record in a message: key, set name, grade, holder, account, date.
                        -- WHY:  Pack and Unpack must agree on it; a change needs every client updated.
local LOGIN_WAIT = 15   -- WHAT: Seconds after login before own records are worked out. WHY: ATT and GAH load first.
local DOT = ns.C.DOT -- WHAT: A middle dot between spaces (ns.C in Core.lua, #29). WHY: Same separator as other pages.

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: A piece's best real grade: { g, mw, at }, or nil when it has only a free-roll grade.
-- WHY:  Grades.Keep saves `real` since #12; a piece graded before then has none saved, so its kept grade counts when
--       that grade's source wasn't the free roll (dated when it was rolled).
function Records.RealOf(r)
	if type(r) ~= "table" then return nil end
	if r.real then return r.real end
	if r.src and r.src ~= "free" and r.g then return { g = r.g, mw = r.mw, at = r.best or r.first } end
	return nil
end

-- WHAT: The player's own record grade for a set: { g, at }, or nil. It exists only when every piece with a look is
--       collected and has a real grade; g is their average (rounded), at the latest of their dates.
-- WHY:  PRD story 19 and the owner's choice: records are earned after install, so a free-roll piece must be
--       obtained again before the set counts.
function Records.Own(s, records, mode)
	local sum, n, latest = 0, 0, 0
	for _, p in ipairs(s.pieces or {}) do
		if p.ap ~= nil then
			if not ns.SetCatalogue.IsCollected(p, mode) then return nil end
			local real = Records.RealOf(records and records[p.id])
			if not real then return nil end
			sum, n = sum + real.g, n + 1
			if (real.at or 0) > latest then latest = real.at end
		end
	end
	if n == 0 then return nil end
	return { g = math.floor(sum / n + 0.5), at = latest }
end

-- WHAT: True when record `a` beats record `b`: a higher grade, or the same grade reached earlier.
-- WHY:  PRD-001's merge rule; every client applies it the same way, so all end up with the same records.
function Records.Better(a, b)
	if not b then return true end
	if a.g ~= b.g then return a.g > b.g end
	return (a.at or 0) < (b.at or 0)
end

-- WHAT: Merges one record into `sets` (key -> record). Returns true and the record it replaced (or nil) when it won.
-- WHY:  One rule (Better) for own and received records, so every client ends up holding the same winner.
function Records.Merge(sets, rec)
	local old = sets[rec.key]
	if old and not Records.Better(rec, old) then return false end
	sets[rec.key] = rec
	return true, old
end

-- WHAT: The date of a record as "2026-12-20". WHY: Records are compared by day at a glance; the time isn't needed.
local Date = date or (os and os.date)
local function Day(t) return (Date and t) and Date("%Y-%m-%d", t) or "?" end

-- WHAT: The record line: "You hold the realm record: 85 Superb (2026-12-20)" or "Realm record: 85 Superb by <name>,
--       2026-12-20"; nil without a record. WHY: PRD story 29: holder, grade and date, to know what to beat.
function Records.Text(rec, myAcct)
	if not rec then return nil end
	local grade = rec.g .. " " .. ns.Grades.Band(rec.g)
	if rec.acct == myAcct then return "You hold the realm record: " .. grade .. " (" .. Day(rec.at) .. ")" end
	return "Realm record: " .. grade .. " by " .. rec.holder .. ", " .. Day(rec.at)
end

-- WHAT: The short form for tight spaces: "your record 85" or "record 85 by <name>". WHY: The Here and Wardrobe lines.
function Records.Short(rec, myAcct)
	if not rec then return nil end
	if rec.acct == myAcct then return "your record " .. rec.g end
	return "record " .. rec.g .. " by " .. rec.holder
end

-- WHAT: The records an account holds, by set name. WHY: PRD story 5: the Card lists them.
function Records.Held(sets, acct)
	local list = {}
	for _, rec in pairs(sets or {}) do if rec.acct == acct then list[#list + 1] = rec end end
	table.sort(list, function(a, b) return (a.name or "") < (b.name or "") end)
	return list
end

-- WHAT: The Card's line: "Realm records held: 5 · Alpha, Beta, +3 more", at most `maxLen` characters (default
--       HELD_LEN), or "none yet". The first name always shows; the count is always the full total.
-- WHY:  The Card has one line of room for records (#51: a longer line wrapped onto the streak line); the count
--       matters more than every name, and "+N more" says how many were left out.
Records.HELD_LEN = 70 -- WHAT: About 400 pixels of the Card's small font. WHY: The records line is 400 wide.
function Records.HeldText(held, maxLen)
	if #held == 0 then return "Realm records held: none yet" end
	maxLen = maxLen or Records.HELD_LEN
	local line, shown = "Realm records held: " .. #held .. DOT, 0
	for i, rec in ipairs(held) do
		local part = (i > 1 and ", " or "") .. rec.name
		-- WHAT: Room left for this name plus the "+N more" still needed after it. WHY: The tail must fit too, so the
		--       line never ends up longer than maxLen once it is added.
		local rest = #held - i
		local tail = rest > 0 and (", +" .. rest .. " more") or ""
		if i > 1 and #line + #part + #tail > maxLen then break end
		line, shown = line .. part, i
	end
	-- WHAT: Names that didn't fit, as a count. WHY: The full list stays on the Records page.
	if shown < #held then line = line .. ", +" .. (#held - shown) .. " more" end
	return line
end

-- WHAT: Records as messages: each a list of fields (6 per record) that fits in one addon message.
-- WHY:  Many small "R" messages instead of one long split one, so a lost message loses only a few records.
function Records.Pack(list)
	local out, cur = {}, {}
	for _, rec in ipairs(list) do
		local f = { rec.key, rec.name, rec.g, rec.holder, rec.acct, rec.at }
		local try = {}
		for _, v in ipairs(cur) do try[#try + 1] = v end
		for _, v in ipairs(f) do try[#try + 1] = v end
		if ns.Comms.Encode("R", unpack(try)) then
			cur = try
		elseif #cur > 0 then
			out[#out + 1] = cur
			cur = ns.Comms.Encode("R", unpack(f)) and f or {}
		end
	end
	if #cur > 0 then out[#out + 1] = cur end
	return out
end

-- WHAT: Received text made safe to show (ns.SafeText): no "|", one line, cut at 64 characters. WHY: A "|" would start
--       a game text code on the page, and set names and holders come from other players (#22).
local function Shown(text) return ns.SafeText(text, 64) end

-- WHAT: The records in a received "R" message, each checked; bad ones are skipped.
-- WHY:  The fields come from another player's client and may be old, broken or forged.
function Records.Unpack(fields)
	local out = {}
	for j = 1, #fields - Records.FIELDS + 1, Records.FIELDS do
		local key, g, acct, at = fields[j], tonumber(fields[j + 2]), fields[j + 4], tonumber(fields[j + 5])
		if key and key ~= "" and g and g >= 0 and g <= 100 and acct and acct ~= "" and at then
			out[#out + 1] = { key = key, name = Shown(fields[j + 1]), g = math.floor(g), holder = Shown(fields[j + 3]),
				acct = Shown(acct), at = at }
		end
	end
	return out
end

-- WHAT: The quiet line for a beaten record: "<name> took the realm record for <set>: 85 Superb (yours was 80)."
-- WHY:  PRD story 43: noticed, without a popup or sound.
function Records.BeatenText(rec, old)
	return rec.holder .. " took the realm record for " .. rec.name .. ": " .. rec.g .. " " .. ns.Grades.Band(rec.g)
		.. " (yours was " .. old.g .. ")."
end

-- ---------------------------------------------------------------------------------------------
-- Saved data and the community
-- ---------------------------------------------------------------------------------------------

-- WHAT: The saved records: { sets = { [key] = record } }. WHY: Kept between sessions; records outlive a logout. In
--       ns.RealmDB, so Retail keeps them per realm (#47).
function Records.DB()
	local db = ns.RealmDB()
	db.records = db.records or {}
	db.records.sets = db.records.sets or {}
	return db.records
end

-- WHAT: This account's ID. WHY: "Yours" means this account, on any alt; the random ID says nothing about the player.
local function Account() return ns.Grades.DB().account end

-- WHAT: The record for one set, or nil.
function Records.For(key) return key and Records.DB().sets[key] or nil end

-- WHAT: The record line for one set, or nil. WHY: One call for the pages.
function Records.Line(key) return Records.Text(Records.For(key), Account()) end

-- WHAT: The short record text for one set, or nil.
function Records.ShortLine(key) return Records.Short(Records.For(key), Account()) end

-- WHAT: The records this account holds. WHY: The Card lists them and scores them.
function Records.Mine() return Records.Held(Records.DB().sets, Account()) end

-- WHAT: Redraws the open page. WHY: A record arriving or changing shows at once.
local function Redraw() if ns.RefreshOpenPage then ns.RefreshOpenPage() end end

-- WHAT: Sends records to one player as "R" messages. Returns false when the queue had no room.
local function SendTo(name, list)
	for _, fields in ipairs(Records.Pack(list)) do
		if not ns.Comms.Send(name, "R", unpack(fields)) then return false end
	end
	return true
end

-- WHAT: Moves the records of scan sets a transmog set replaced (`replaced`: old key -> the new set) to the new set,
--       keeping the better one when it already has a record. Returns true when any moved.
-- WHY:  ADR-021: the record now belongs to the transmog set. Left under the old key it would still count towards the
--       Card's score, twice once the new set has its own. Run on every update, since an older client may send the old
--       key again.
function Records.MoveReplaced(sets, replaced)
	local moved = false
	for oldKey, s in pairs(replaced or {}) do
		local rec = sets[oldKey]
		if rec then
			Records.Merge(sets, { key = s.key, name = s.name, g = rec.g, holder = rec.holder, acct = rec.acct, at = rec.at })
			sets[oldKey] = nil
			moved = true
		end
	end
	return moved
end

-- WHAT: Works out the player's own records from the current sets and grades, merges them, and whispers the new or
--       better ones to every confirmed Codex user. Returns the records that changed.
-- WHY:  Called after a real piece is graded and once after login; PRD story 41: records reach others by themselves.
function Records.Update()
	local cat = ns.Album and ns.Album.Data()
	if not cat then
		-- WHAT: Sets still being built: work the records out when they're ready (#45). WHY: At login nothing asks again.
		if ns.Album then ns.Album.WhenReady("records", Records.Update) end
		return {}
	end
	local sets, pieces, acct = Records.DB().sets, ns.Grades.DB().pieces, Account()
	local holder = ns.Comms and ns.Comms.Self() or "?"
	local changed = {}
	-- WHAT: Replaced sets' records move first. WHY: An own record then compares with the moved one instead of looking new.
	local moved = Records.MoveReplaced(sets, cat.replaced)
	for _, s in ipairs(cat.sets) do
		local own = Records.Own(s, pieces, cat.mode)
		if own then
			local rec = { key = s.key, name = s.name, g = own.g, holder = holder, acct = acct, at = own.at }
			local won, old = Records.Merge(sets, rec)
			if won then
				changed[#changed + 1] = rec
				-- WHAT: Say so when it takes another player's record. WHY: A first record is quiet; beating someone isn't.
				if old and old.acct ~= acct then ns.Print("you took the realm record for " .. s.name .. ": " .. rec.g .. " "
					.. ns.Grades.Band(rec.g) .. " (" .. old.holder .. " had " .. old.g .. ").") end
			end
		end
	end
	if #changed > 0 and ns.Comms and ns.Comms.IsOn() then
		for _, u in pairs(ns.Comms.users) do SendTo(u.name, changed) end
	end
	if #changed > 0 or moved then Redraw() end
	-- WHAT: Tells the season of the records won (#15), in ns.Safe. WHY: A record taken this month earns season points;
	--       a season bug mustn't stop the records.
	if #changed > 0 and ns.Season then ns.Safe("season", ns.Season.OnRecordsWon, changed) end
	return changed
end

-- WHAT: Takes records from another player ("R"), merges them, and notes a beaten record of this account's.
-- WHY:  PRD story 43: a beaten record is told in one quiet chat line, not a popup.
function Records.OnRecords(sender, fields)
	local sets, acct, any = Records.DB().sets, Account(), false
	for _, rec in ipairs(Records.Unpack(fields)) do
		local won, old = Records.Merge(sets, rec)
		if won then
			any = true
			if old and old.acct == acct and rec.acct ~= acct then ns.Print(Records.BeatenText(rec, old)) end
		end
	end
	if any then Redraw() end
end

local lastSync = {} -- WHAT: Asker key -> when last answered. WHY: A repeated request isn't answered again for a while.

Records.syncHooks = {} -- WHAT: Functions also told of each sync request answered. WHY: The noticeboard (#14).

-- WHAT: Registers a function(sender) called after a sync request is answered.
-- WHY:  A newcomer's one sync request also brings the notices still up, without a second request kind (owner, #14).
function Records.OnSync(fn) Records.syncHooks[#Records.syncHooks + 1] = fn end

-- WHAT: Answers a sync request ("W") with the realm records this client knows, newest first, up to MAX_SEND.
-- WHY:  PRD story 42: a newcomer gets the realm's records straight away, not only the answerer's own.
function Records.OnSyncRequest(sender, _, key)
	local now = GetTime and GetTime() or 0
	if lastSync[key] and now - lastSync[key] < Records.SYNC_GAP then return end
	lastSync[key] = now
	local list = {}
	for _, rec in pairs(Records.DB().sets) do list[#list + 1] = rec end
	table.sort(list, function(a, b) return (a.at or 0) > (b.at or 0) end)
	for i = Records.MAX_SEND + 1, #list do list[i] = nil end
	SendTo(sender, list)
	-- WHAT: Each hook in ns.Safe. WHY: A noticeboard bug mustn't stop the records answer, which is already queued.
	for _, fn in ipairs(Records.syncHooks) do ns.Safe("sync hook", fn, sender) end
end

local asked = {} -- WHAT: Users asked for a sync this session.
local askedCount = 0

-- WHAT: Asks a newly confirmed user for a sync, for the first SYNC_ASKS users of the session.
-- WHY:  PRD story 42; asking everyone would flood the queue with copies of the same records.
function Records.OnNewUser(key, name)
	if askedCount >= Records.SYNC_ASKS or asked[key] then return end
	asked[key] = true
	askedCount = askedCount + 1
	ns.Comms.Send(name, "W")
end

-- WHAT: The /codex records report: works out own records now, then "you hold 3 of 12 realm records known: Alpha,
--       Beta, Gamma". WHY: Lets the player check records without waiting for a drop or opening each set.
function Records.Report()
	Records.Update()
	local known = ns.Count(Records.DB().sets)
	local mine = Records.Mine()
	local names = {}
	for i = 1, math.min(5, #mine) do names[i] = mine[i].name end
	return "you hold " .. #mine .. " of " .. known .. " realm records known" .. (#names > 0 and (": " .. table.concat(names, ", ")
		.. (#mine > 5 and ", ..." or "")) or "") .. "."
end

-- WHAT: Clears the session's sync state. WHY: Tests start again; the game starts each session fresh anyway.
function Records._ResetSession() asked, askedCount, lastSync = {}, 0, {} end

-- WHAT: Registers the messages and the new-user hook. WHY: Comms.lua loads first.
if ns.Comms then
	ns.Comms.Handle("R", Records.OnRecords)
	ns.Comms.Handle("W", Records.OnSyncRequest)
	ns.Comms.OnUser(Records.OnNewUser)
end

-- WHAT: Works out own records once after login, in ns.Safe. WHY: Records earned before this version need no new drop.
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
	C_Timer.After(LOGIN_WAIT, function() ns.Safe("records", Records.Update) end)
end)
