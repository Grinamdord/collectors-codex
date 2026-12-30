-- Collector's Codex: monthly seasons, their standings and the Hall of Fame (issue #15).
-- WHAT: A season is a calendar month in realm time. Each real set piece obtained adds points (its grade / 10, a
--       Masterwork 10 more), and each realm record taken that month adds 20. Standings are shared with other Codex
--       users by whisper; when a new month starts, the top 3 go into the Hall of Fame and the standings start again.
--       The Hall also keeps Masterwork finds (shared by whisper) and lists the realm record holders.
-- WHY:  PRD stories 6, 47, 48. The owner's choices (2026-12-23): grade points; Masterwork finds shared with everyone
--       online; seasons and the Hall of Fame as views on the Community tab.
local _, ns = ...
-- WHAT: Where the community doesn't run (Retail, for now), this file stops here and ns.Season stays unset.
-- WHY:  PRD-003 #40: nothing is counted or shown on Retail until release 2 keeps it per realm (#47); every page and
--       the tracker already skip a missing ns.Season, so they need no Retail checks of their own.
if not ns.Game.Community() then return end
local Season = {}
ns.Season = Season

-- WHAT: `unpack` is global in WoW's Lua 5.1 and table.unpack in the tests' Lua 5.3. WHY: One name for both.
local unpack = unpack or table.unpack
-- WHAT: `date` in the game, os.date in the tests. WHY: The game's Lua has no `os` library.
local Date = date or (os and os.date)
local DOT = ns.C.DOT -- WHAT: A middle dot between spaces (ns.C in Core.lua, #29). WHY: Same separator as other pages.
local GOLD = "|cffffd100" -- WHAT: Gold text. WHY: The player's own row stands out in the standings.

Season.MW_BONUS = 10      -- WHAT: Extra points for a Masterwork roll. WHY: The owner's choice; a rare find counts.
Season.RECORD_POINTS = 20 -- WHAT: Points per realm record taken this month. WHY: Same weight as on the Card.
Season.WINNERS = 3        -- WHAT: Places kept in the Hall of Fame per season. WHY: The owner's choice: the top 3.
Season.MAX_POINTS = 100000 -- WHAT: The most points a received standing may claim. WHY: More can't be earned in a month.
Season.MAX_FINDS = 50     -- WHAT: Masterwork finds kept. WHY: The owner's choice; the Hall stays readable.
Season.MAX_SEASONS = 24   -- WHAT: Past seasons kept. WHY: Two years of winners.
Season.SYNC_STANDINGS = 30 -- WHAT: Standings sent in one sync answer. WHY: The top of the table; the queue is shared.
Season.SYNC_FINDS = 20    -- WHAT: Finds sent in one sync answer. WHY: The newest; the queue is shared.
Season.SEND_WAIT = 30     -- WHAT: Seconds own points changes are gathered before sending. WHY: A run of loot sends once.
Season.FIND_AGE = 31 * 86400 -- WHAT: How old a received find may be. WHY: Older finds are from past seasons' boards.

local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
	"November", "December" }

-- ---------------------------------------------------------------------------------------------
-- Pure: months, points, places
-- ---------------------------------------------------------------------------------------------

-- WHAT: "2026-12" for a moment { y, m, ... }. WHY: The season's key; every client in the realm gets the same one.
function Season.MonthKey(t) return string.format("%04d-%02d", t.y, t.m) end

-- WHAT: "December 2026" for a key. WHY: How the pages name a season.
function Season.MonthName(key)
	local y, m = tostring(key):match("^(%d+)-(%d+)$")
	return (y and MONTHS[tonumber(m)]) and (MONTHS[tonumber(m)] .. " " .. y) or tostring(key)
end

-- WHAT: The days in a month (leap Februaries included). WHY: How many days a season has left.
function Season.DaysIn(y, m)
	local days = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
	if m == 2 and (y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)) then return 29 end
	return days[m]
end

-- WHAT: "9 days left", "1 day left" or "last day". WHY: The season view's header.
function Season.LeftText(t)
	local n = Season.DaysIn(t.y, t.m) - t.d
	if n <= 0 then return "last day" end
	return n .. (n == 1 and " day left" or " days left")
end

-- WHAT: A real piece's points: its grade / 10, rounded, at least 1. WHY: The owner's choice: quality counts, and even
--       a poor piece is worth something.
function Season.PiecePoints(g) return math.max(1, math.floor((tonumber(g) or 0) / 10 + 0.5)) end

-- WHAT: A real roll's points: the piece's, plus MW_BONUS for a Masterwork. WHY: One place for the rule.
function Season.RollPoints(roll) return Season.PiecePoints(roll.g) + (roll.mw and Season.MW_BONUS or 0) end

-- WHAT: The standings as a list, most points first; at equal points the one who got there first.
-- WHY:  The earlier date breaks ties, as for realm records.
function Season.Ranked(entries)
	local list = {}
	for _, e in pairs(entries or {}) do if (e.points or 0) > 0 then list[#list + 1] = e end end
	table.sort(list, function(a, b)
		if a.points ~= b.points then return a.points > b.points end
		if (a.at or 0) ~= (b.at or 0) then return (a.at or 0) < (b.at or 0) end
		return tostring(a.acct) < tostring(b.acct)
	end)
	return list
end

-- WHAT: An account's place in a ranked list and the list's length; nil place when it isn't in it.
function Season.Place(list, acct)
	for i, e in ipairs(list) do if e.acct == acct then return i, #list end end
	return nil, #list
end

-- WHAT: "1st", "2nd", "3rd", "4th", "11th", "12th", "13th", "21st". WHY: Places read as on a podium.
function Season.Ordinal(n)
	local tens, ones = math.floor(n / 10) % 10, n % 10
	if tens ~= 1 and ones == 1 then return n .. "st" end
	if tens ~= 1 and ones == 2 then return n .. "nd" end
	if tens ~= 1 and ones == 3 then return n .. "rd" end
	return n .. "th"
end

-- WHAT: Puts a standing into `entries` (acct -> { acct, name, points, at }) when it is newer. Returns true on change.
-- WHY:  One standing per account; a client only ever raises its own points, so the newest copy is the truth.
function Season.MergeEntry(entries, e)
	local old = entries[e.acct]
	if old and (old.at or 0) >= e.at then return false end
	entries[e.acct] = e
	return true
end

-- WHAT: Adds a finished season's top places to the Hall: { month, top = { { name, points }, ... } }, newest first.
--       Returns true when it added one. WHY: PRD story 47: season winners are remembered; a month is added once.
function Season.Archive(hall, month, ranked)
	if #ranked == 0 then return false end
	for _, s in ipairs(hall.seasons) do if s.month == month then return false end end
	local top = {}
	for i = 1, math.min(Season.WINNERS, #ranked) do top[i] = { name = ranked[i].name, points = ranked[i].points } end
	table.insert(hall.seasons, 1, { month = month, top = top })
	for i = Season.MAX_SEASONS + 1, #hall.seasons do hall.seasons[i] = nil end
	return true
end

-- WHAT: Adds a Masterwork find, newest first, unless the same find is already kept; keeps MAX_FINDS. True when added.
-- WHY:  The same find can arrive twice (the finder's whisper and a sync answer).
function Season.AddFind(finds, f)
	for _, o in ipairs(finds) do if o.acct == f.acct and o.id == f.id and o.at == f.at then return false end end
	local pos = #finds + 1
	for i, o in ipairs(finds) do if f.at > o.at then pos = i; break end end
	table.insert(finds, pos, f)
	for i = Season.MAX_FINDS + 1, #finds do finds[i] = nil end
	return true
end

-- WHAT: The Card's part: "Season: 3rd of 7, 142 points", or "Season: no points yet". WHY: PRD story 6.
function Season.CardText(place, of, points)
	if not place or (points or 0) == 0 then return "Season: no points yet" end
	return "Season: " .. Season.Ordinal(place) .. " of " .. of .. ", " .. points .. " points"
end

-- WHAT: The standings rows: "1. Ann Other · 142 points", the player's own in gold. WHY: The season view's table.
function Season.StandingLines(ranked, acct, max)
	local lines = {}
	for i = 1, math.min(#ranked, max) do
		local e = ranked[i]
		local line = i .. ". " .. e.name .. DOT .. e.points .. " points"
		lines[i] = e.acct == acct and (GOLD .. line .. "|r") or line
	end
	return lines
end

-- WHAT: "30 points: 12 pieces, 1 Masterwork, 0 records". WHY: Shows where the player's own points came from.
function Season.OwnText(s)
	-- WHAT: "1 piece" / "2 pieces". WHY: Reads right for one and for many.
	local function n(c, one, many) return c .. " " .. (c == 1 and one or many) end
	return s.points .. " points: " .. n(s.pieces, "piece", "pieces") .. ", " .. s.mw .. " Masterwork, "
		.. n(Season.Count(s.records), "record", "records")
end

-- WHAT: The number of keys in a table. WHY: Records taken are kept as a set (key -> true).
-- (ns.Count: one key count for every file, #30.)
Season.Count = ns.Count

-- WHAT: The Hall's season-winner lines: "December 2026" then "1. Ann Other · 142", "2. ...". WHY: One column of the Hall.
function Season.WinnerLines(seasons)
	local lines = {}
	for _, s in ipairs(seasons) do
		lines[#lines + 1] = Season.MonthName(s.month)
		for i, w in ipairs(s.top) do lines[#lines + 1] = "  " .. i .. ". " .. w.name .. DOT .. w.points end
	end
	return lines
end

-- WHAT: "Ann Other: [Gloves of X] · Dec 14". WHY: A find says who, what and when.
function Season.FindLine(f)
	return f.name .. ": " .. f.item .. DOT .. (Date and Date("%b %d", f.at) or "?")
end

-- WHAT: The record holders, most records first: "Ann Other: 5 (Alpha, Beta, Gamma, ...)".
-- WHY:  PRD story 47: record holders in the Hall; read from #12's realm records, so nothing new is sent.
function Season.HolderLines(sets)
	local by = {}
	for _, rec in pairs(sets or {}) do
		local h = by[rec.acct] or { name = rec.holder, names = {} }
		h.names[#h.names + 1] = rec.name
		by[rec.acct] = h
	end
	local list = {}
	for _, h in pairs(by) do table.sort(h.names); list[#list + 1] = h end
	table.sort(list, function(a, b) if #a.names ~= #b.names then return #a.names > #b.names end return a.name < b.name end)
	local lines = {}
	for i, h in ipairs(list) do
		local shown = {}
		for j = 1, math.min(3, #h.names) do shown[j] = h.names[j] end
		lines[i] = h.name .. ": " .. #h.names .. " (" .. table.concat(shown, ", ") .. (#h.names > 3 and ", ..." or "") .. ")"
	end
	return lines
end

-- WHAT: Received text made safe (ns.SafeText in Core.lua). WHY: One rule for all received text (#22).
local Clean = ns.SafeText

-- WHAT: A standing from received "P" fields (acct, name, month, points, at), checked; nil when it doesn't fit.
-- WHY:  The fields come from another player's client: only this month's, with sane points.
function Season.StandingFrom(f, month)
	local acct, points, at = f and f[1], tonumber(f and f[4]), tonumber(f and f[5])
	if type(acct) ~= "string" or acct == "" or f[3] ~= month or not points or not at then return nil end
	if points < 0 or points > Season.MAX_POINTS or points ~= math.floor(points) then return nil end
	return { acct = Clean(acct, 64), name = Clean(f[2], 64), points = points, at = at }
end

-- WHAT: A find from received "F" fields (finder, acct, item ID, item name, at), checked; nil when it doesn't fit.
-- WHY:  Shown in the Hall, so texts are made safe and old or future-dated finds are refused.
function Season.FindFrom(f, now)
	local id, at = tonumber(f and f[3]), tonumber(f and f[5])
	if not id or not at or at > now + 300 or at < now - Season.FIND_AGE then return nil end
	local name, acct = Clean(f[1], 64), Clean(f[2], 64)
	if name == "" or acct == "" then return nil end
	local item = Clean(f[4], 64)
	return { name = name, acct = acct, id = math.floor(id), item = item ~= "" and item or ("item " .. id), at = at }
end

-- ---------------------------------------------------------------------------------------------
-- The game: saved season, standings, Hall; messages
-- ---------------------------------------------------------------------------------------------

-- WHAT: Realm date and time now. WHY: Seasons follow realm time, like the Daily Commission (#13).
function Season.Now()
	if ns.Calendar then return ns.Calendar.Now() end
	local l = Date("*t")
	return { y = l.year, m = l.month, d = l.day, hour = l.hour, min = l.min }
end

-- WHAT: Server time in seconds. WHY: Standings and finds are dated the same way on every client.
-- (ns.ServerNow: one server clock for every page, #30.)
Season.Clock = ns.ServerNow

-- WHAT: This account's ID and the player's name. WHY: Standings are per account; the name is who's shown.
local function Account() return ns.Grades.DB().account end
local function Self() return (ns.Comms and ns.Comms.Self()) or "?" end

-- WHAT: An empty season for `month`. `items` = item ID -> the most points it has earned this season.
-- WHY:  The start of every month; `items` lets an item count once per season.
local function Fresh(month) return { month = month, points = 0, pieces = 0, mw = 0, records = {}, items = {}, at = 0 } end

-- WHAT: The saved data, made on first use: db.season (own points this month), db.standings (this month's table) and
--       db.hall ({ seasons, finds }). A new month first moves the old month's top 3 into the Hall and starts again.
-- WHY:  The month can change while offline or during play; checking here means every reader sees the right season.
--       `db` is ns.RealmDB: on Retail each realm has its own points, standings and Hall (#47).
function Season.DB()
	local db = ns.RealmDB()
	local month = Season.MonthKey(Season.Now())
	db.hall = db.hall or {}
	db.hall.seasons = db.hall.seasons or {}
	db.hall.finds = db.hall.finds or {}
	db.season = db.season or Fresh(month)
	db.standings = db.standings or { month = month, entries = {} }
	if db.standings.month ~= month then
		Season.Archive(db.hall, db.standings.month, Season.Ranked(db.standings.entries))
		db.standings = { month = month, entries = {} }
	end
	if db.season.month ~= month then db.season = Fresh(month) end
	return db
end

-- WHAT: Redraws the open page. WHY: A new standing or find shows at once.
local function Redraw() if ns.RefreshOpenPage then ns.RefreshOpenPage() end end

-- WHAT: Sends to every other Codex user (Comms.SendAll). WHY: Standings and finds are for everyone (#23).
local function SendAll(kind, fields) if ns.Comms then ns.Comms.SendAll(kind, fields) end end

-- WHAT: This account's standing as message fields. WHY: The same fields for a change, a new user and a sync.
local function OwnFields(db)
	return { Account(), Self(), db.season.month, db.season.points, db.season.at }
end

-- WHAT: Sends this account's standing to everyone once, SEND_WAIT seconds after the first change.
-- WHY:  A run of loot changes the points many times; one message after it is enough.
local sendPending = false
local function SoonSend()
	if sendPending then return end
	sendPending = true
	-- WHAT: Sends the standing as it is when the wait ends. WHY: Carries every change made during the wait.
	local function go()
		sendPending = false
		local db = Season.DB()
		if db.season.points > 0 then SendAll("P", OwnFields(db)) end
	end
	if C_Timer then C_Timer.After(Season.SEND_WAIT, go) else go() end
end

-- WHAT: Adds points to this account's season and puts its standing in the table. WHY: The one place points change.
local function AddPoints(db, points)
	db.season.points = db.season.points + points
	db.season.at = Season.Clock()
	db.standings.entries[Account()] = { acct = Account(), name = Self(), points = db.season.points, at = db.season.at }
	SoonSend()
	Redraw()
end

-- WHAT: The points a roll adds for an item that has already earned `before` this season: only what it improves on.
-- WHY:  The owner's choice: an item counts once per season, so farming copies of a cheap piece earns nothing, while a
--       better roll of the same piece still adds the difference.
function Season.Gain(roll, before) return math.max(0, Season.RollPoints(roll) - (before or 0)) end

-- WHAT: Told of each real roll the tracker grades: adds what it gains for its item, and for a Masterwork saves and
--       shares the find (every Masterwork roll is a find, even a repeat).
-- WHY:  PRD story 48: standings from real grades only; a free roll is given at install, not obtained, so it never counts.
function Season.OnRoll(roll, itemID, link)
	if not roll or roll.src == "free" then return end
	local db = Season.DB()
	db.season.items = db.season.items or {}
	local before = db.season.items[itemID]
	if not before then db.season.pieces = db.season.pieces + 1 end
	if roll.mw then db.season.mw = db.season.mw + 1 end
	local gain = Season.Gain(roll, before)
	if gain > 0 then
		db.season.items[itemID] = (before or 0) + gain
		AddPoints(db, gain)
	end
	if roll.mw then
		local item = link and tostring(link):match("%[(.-)%]") or nil
		local f = { name = Self(), acct = Account(), id = itemID, item = item or ("item " .. tostring(itemID)), at = Season.Clock() }
		Season.AddFind(db.hall.finds, f)
		SendAll("F", { f.name, f.acct, f.id, f.item, f.at })
	end
end

-- WHAT: Told of the realm records this account just won (#12's Update): each set's record taken this month adds
--       RECORD_POINTS once. WHY: A record worked out at login for a set finished in an earlier month isn't this
--       season's; taking the same set's record twice in a month counts once.
function Season.OnRecordsWon(changed)
	local db = Season.DB()
	local month, added = db.season.month, 0
	for _, rec in ipairs(changed or {}) do
		local recMonth = (Date and rec.at) and Date("%Y-%m", rec.at) or nil
		if recMonth == month and not db.season.records[rec.key] then
			db.season.records[rec.key] = true
			added = added + Season.RECORD_POINTS
		end
	end
	if added > 0 then AddPoints(db, added) end
end

-- WHAT: Takes another player's standing ("P") for this month and puts it in the table when newer.
-- WHY:  This account's own standing is kept here, not from copies, which can only be older.
function Season.OnStanding(_, fields)
	local db = Season.DB()
	local e = Season.StandingFrom(fields, db.standings.month)
	if not e or e.acct == Account() then return end
	if Season.MergeEntry(db.standings.entries, e) then Redraw() end
end

-- WHAT: Takes a Masterwork find ("F") and keeps it in the Hall. WHY: PRD story 47: big moments are remembered.
function Season.OnFind(_, fields)
	local f = Season.FindFrom(fields, Season.Clock())
	if f and Season.AddFind(Season.DB().hall.finds, f) then Redraw() end
end

-- WHAT: Adds this month's standings and the newest finds to a sync answer, to the player who asked.
-- WHY:  A newcomer's one sync request (#12, #14) also fills their season table and Hall.
function Season.OnSync(sender)
	local C = ns.Comms
	if not C then return end
	local db = Season.DB()
	local ranked = Season.Ranked(db.standings.entries)
	for i = 1, math.min(#ranked, Season.SYNC_STANDINGS) do
		local e = ranked[i]
		if not C.Send(sender, "P", e.acct, e.name, db.standings.month, e.points, e.at) then return end
	end
	for i = 1, math.min(#db.hall.finds, Season.SYNC_FINDS) do
		local f = db.hall.finds[i]
		if not C.Send(sender, "F", f.name, f.acct, f.id, f.item, f.at) then return end
	end
end

-- WHAT: Tells a newly confirmed user this account's standing, when it has points.
-- WHY:  Players already online when this one logs in would otherwise not see its standing until its points change.
function Season.OnNewUser(_, name)
	local db = Season.DB()
	if db.season.points > 0 and ns.Comms then ns.Comms.Send(name, "P", unpack(OwnFields(db))) end
end

-- WHAT: This account's place, the table's size and its points. WHY: The Card and the season view both show them.
function Season.Standing()
	local db = Season.DB()
	local place, of = Season.Place(Season.Ranked(db.standings.entries), Account())
	return place, of, db.season.points
end

-- WHAT: The Card's season text. WHY: PRD story 6: the season standing on the card.
function Season.CardLine() return Season.CardText(Season.Standing()) end

-- WHAT: Registers the messages and hooks. WHY: Comms.lua and Records.lua load first.
if ns.Comms then
	ns.Comms.Handle("P", Season.OnStanding)
	ns.Comms.Handle("F", Season.OnFind)
	ns.Comms.OnUser(Season.OnNewUser)
end
if ns.Records and ns.Records.OnSync then ns.Records.OnSync(Season.OnSync) end

-- ---------------------------------------------------------------------------------------------
-- The Community tab's Season and Hall of Fame views
-- ---------------------------------------------------------------------------------------------

local ROWS = 15 -- WHAT: Standings shown. WHY: Fits under the header; the top of the table is what matters.
local HALL_LINES = 26 -- WHAT: Lines per Hall column. WHY: Fills the view's height.

-- WHAT: A text block: one FontString showing many lines, top-left aligned. WHY: Lists of plain lines need no rows.
local function Block(v, x, y, w, h, font)
	local fs = v:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
	fs:SetPoint("TOPLEFT", x, y)
	fs:SetSize(w, h)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	return fs
end

-- WHAT: Builds the season view: title, own points line and the standings.
local function BuildSeason(frame, v)
	frame.sTitle = Block(v, 4, -4, 460, 20, "GameFontNormalLarge")
	frame.sOwn = Block(v, 6, -32, 780, 16)
	frame.sRows = Block(v, 8, -58, 600, ROWS * 16 + 4, "GameFontNormal")
	frame.sNote = Block(v, 8, -66 - ROWS * 16, 780, 32, "GameFontDisableSmall")
end

-- WHAT: Fills the season view. WHY: PRD story 48: monthly standings, the player's own place among them.
function Season.FillSeason(frame)
	local db = Season.DB()
	local t = Season.Now()
	frame.sTitle:SetText(Season.MonthName(db.season.month) .. " season" .. DOT .. Season.LeftText(t))
	local ranked = Season.Ranked(db.standings.entries)
	local place, of = Season.Place(ranked, Account())
	frame.sOwn:SetText("Your season: " .. Season.OwnText(db.season) .. (place and (DOT .. Season.Ordinal(place) .. " of " .. of) or ""))
	local lines = Season.StandingLines(ranked, Account(), ROWS)
	frame.sRows:SetText(#lines > 0 and table.concat(lines, "\n")
		or "No points yet this month. Every real set piece you obtain earns points; the standings fill as Codex users play.")
	frame.sNote:SetText("Points: each real set piece adds its grade / 10 (at least 1), a Masterwork 10 more, each realm "
		.. "record taken this month 20. At the end of the month the top 3 go into the Hall of Fame.")
end

-- WHAT: Builds the Hall of Fame view: three columns, each a heading and a block of lines.
local function BuildHall(frame, v)
	frame.hTitle = Block(v, 4, -4, 460, 20, "GameFontNormalLarge")
	frame.hHeads, frame.hCols = {}, {}
	for i, head in ipairs({ "Season winners", "Masterwork finds", "Record holders" }) do
		local x = 6 + (i - 1) * 266
		frame.hHeads[i] = Block(v, x, -32, 256, 16, "GameFontNormal")
		frame.hHeads[i]:SetText(head)
		frame.hCols[i] = Block(v, x + 4, -52, 252, HALL_LINES * 14)
	end
end

-- WHAT: The first `n` lines joined, with "..." when more were left out, or `empty` when there are none.
local function Lines(list, n, empty)
	if #list == 0 then return empty end
	local out = {}
	for i = 1, math.min(n, #list) do out[i] = list[i] end
	if #list > n then out[#out + 1] = "..." end
	return table.concat(out, "\n")
end

-- WHAT: Fills the Hall of Fame. WHY: PRD story 47: record holders, Masterwork finds and season winners.
function Season.FillHall(frame)
	local db = Season.DB()
	frame.hTitle:SetText("Hall of Fame")
	local finds = {}
	for i, f in ipairs(db.hall.finds) do finds[i] = Season.FindLine(f) end
	local sets = ns.Records and ns.Records.DB().sets or {}
	frame.hCols[1]:SetText(Lines(Season.WinnerLines(db.hall.seasons), HALL_LINES, "No season has ended yet."))
	frame.hCols[2]:SetText(Lines(finds, HALL_LINES, "No Masterwork found yet."))
	frame.hCols[3]:SetText(Lines(Season.HolderLines(sets), HALL_LINES, "No realm records known yet."))
end

if ns.Community and ns.Community.AddView then
	ns.Community.AddView("season", "Season", BuildSeason, Season.FillSeason)
	ns.Community.AddView("hall", "Hall of Fame", BuildHall, Season.FillHall)
end
