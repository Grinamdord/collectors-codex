-- Collector's Codex: the Daily Commission, the two-hour hot zone and the daily streak (issue #13).
-- WHAT: Works out today's Commission zone and the current hot zone from the realm's date and time (and, on Retail,
--       the realm key) by a small hash, over this game's own zone list (Retail's since PRD-003 #49), so every Codex user
--       on the realm gets the same picks without sending a message. Getting a real set piece while in the Commission zone
--       completes it and keeps the daily streak going.
-- WHY:  PRD stories 7, 36, 44, 45 and PRD-001's "Calendar" module. The owner's choices (2026-12-22): the Commission
--       is a zone, done by getting a set piece there; days and two-hour windows follow realm time; the hot zone is
--       marked only (no bonus, so grades stay checkable from their inputs, story 20).
local _, ns = ...
local Calendar = {}
ns.Calendar = Calendar

local DOT = ns.C.DOT -- WHAT: A middle dot between spaces (ns.C in Core.lua, #29). WHY: Same separator as other pages.
local BRIGHT = "|cffffd100" -- WHAT: Gold text. WHY: "You're in the hot zone" must stand out on the Here page.

-- WHAT: Forever's zones the picks come from, in a fixed order: the classic levelling zones without the six race starting
--       zones (Dun Morogh, Elwynn Forest, Tirisfal Glades, Durotar, Mulgore, Teldrassil).
-- WHY:  The picks are an index into this list, so every client must hold the same list in the same order. It is kept
--       apart from Zones.lua so a later edit there can't quietly change everyone's picks; change it only on purpose,
--       knowing older clients will pick differently. Starting zones are left out because each serves one faction.
local FOREVER_ZONES = {
	"Loch Modan", "Silverpine Forest", "Westfall", "Darkshore", "The Barrens", "Redridge Mountains",
	"Stonetalon Mountains", "Duskwood", "Ashenvale", "Hillsbrad Foothills", "Wetlands", "Thousand Needles",
	"Alterac Mountains", "Arathi Highlands", "Desolace", "Stranglethorn Vale", "Badlands", "Swamp of Sorrows",
	"Dustwallow Marsh", "The Hinterlands", "Feralas", "Tanaris", "Searing Gorge", "Blasted Lands", "Azshara",
	"Felwood", "Un'Goro Crater", "Burning Steppes", "Western Plaguelands", "Eastern Plaguelands", "Winterspring",
	"Silithus", "Deadwind Pass",
}

-- WHAT: Retail's outdoor zones, oldest expansion first: { name, expansion (0 = Classic, as in ns.Game.ExpansionName),
--       lowest level, highest level }. Names, expansions and levels are the Retail client's own (12.1.7 data tables).
-- WHY:  PRD-003 #49. Frozen like Forever's list: any change moves everyone's picks, so add an expansion's zones only
--       with a new Codex version. Left out on purpose:
--         - starting zones (one faction's), cities, PvP zones and tiny areas;
--         - zones that may need a questline first (the owner's choice, 2026-12-29), such as Nazjatar or Zereth Mortis:
--           a locked Commission would break the streak;
--         - Nagrand, Shadowmoon Valley and Isle of Quel'Danas: two zones share each name, and zones are matched by name;
--         - Stranglethorn and Vashj'ir: split into sub-zones, so which name the game gives there isn't certain.
local RETAIL_ZONES = {
	{ "Loch Modan", 0, 5, 30 }, { "Silverpine Forest", 0, 5, 30 }, { "Westfall", 0, 5, 30 },
	{ "Darkshore", 0, 5, 30 }, { "Northern Barrens", 0, 5, 30 }, { "Southern Barrens", 0, 10, 30 },
	{ "Redridge Mountains", 0, 7, 30 }, { "Stonetalon Mountains", 0, 10, 30 }, { "Duskwood", 0, 10, 30 },
	{ "Ashenvale", 0, 7, 30 }, { "Hillsbrad Foothills", 0, 7, 30 }, { "Wetlands", 0, 10, 30 },
	{ "Thousand Needles", 0, 15, 30 }, { "Arathi Highlands", 0, 10, 30 }, { "Desolace", 0, 10, 30 },
	{ "Badlands", 0, 15, 30 }, { "Swamp of Sorrows", 0, 15, 30 }, { "Dustwallow Marsh", 0, 15, 30 },
	{ "The Hinterlands", 0, 10, 30 }, { "Feralas", 0, 15, 30 }, { "Tanaris", 0, 15, 30 },
	{ "Searing Gorge", 0, 15, 30 }, { "Blasted Lands", 0, 15, 30 }, { "Azshara", 0, 5, 30 },
	{ "Felwood", 0, 15, 30 }, { "Un'Goro Crater", 0, 15, 30 }, { "Burning Steppes", 0, 15, 30 },
	{ "Western Plaguelands", 0, 15, 30 }, { "Eastern Plaguelands", 0, 15, 30 }, { "Winterspring", 0, 15, 30 },
	{ "Silithus", 0, 15, 30 }, { "Deadwind Pass", 0, 10, 30 },
	{ "Hellfire Peninsula", 1, 10, 30 }, { "Zangarmarsh", 1, 10, 30 }, { "Terokkar Forest", 1, 15, 30 },
	{ "Blade's Edge Mountains", 1, 20, 30 }, { "Netherstorm", 1, 25, 30 },
	{ "Borean Tundra", 2, 10, 30 }, { "Howling Fjord", 2, 10, 30 }, { "Dragonblight", 2, 15, 30 },
	{ "Grizzly Hills", 2, 15, 30 }, { "Zul'Drak", 2, 20, 30 }, { "Sholazar Basin", 2, 20, 30 },
	{ "Crystalsong Forest", 2, 25, 30 }, { "The Storm Peaks", 2, 25, 30 }, { "Icecrown", 2, 25, 30 },
	{ "Mount Hyjal", 3, 30, 35 }, { "Deepholm", 3, 30, 35 }, { "Uldum", 3, 30, 35 },
	{ "Twilight Highlands", 3, 30, 35 },
	{ "The Jade Forest", 4, 10, 35 }, { "Valley of the Four Winds", 4, 15, 35 }, { "Krasarang Wilds", 4, 15, 35 },
	{ "Kun-Lai Summit", 4, 20, 35 }, { "Townlong Steppes", 4, 25, 35 }, { "Dread Wastes", 4, 30, 35 },
	{ "Vale of Eternal Blossoms", 4, 30, 35 }, { "Timeless Isle", 4, 30, 35 },
	{ "Frostfire Ridge", 5, 10, 40 }, { "Gorgrond", 5, 15, 40 }, { "Talador", 5, 20, 40 },
	{ "Spires of Arak", 5, 30, 40 },
	{ "Azsuna", 6, 10, 45 }, { "Val'sharah", 6, 10, 45 }, { "Highmountain", 6, 10, 45 },
	{ "Stormheim", 6, 10, 45 }, { "Suramar", 6, 45, 45 },
	{ "Tiragarde Sound", 7, 10, 60 }, { "Drustvar", 7, 20, 60 }, { "Stormsong Valley", 7, 30, 60 },
	{ "Zuldazar", 7, 10, 60 }, { "Nazmir", 7, 20, 60 }, { "Vol'dun", 7, 30, 60 },
	{ "Bastion", 8, 10, 53 }, { "Maldraxxus", 8, 10, 55 }, { "Ardenweald", 8, 10, 58 },
	{ "Revendreth", 8, 10, 60 },
	{ "The Waking Shores", 9, 10, 70 }, { "Ohn'ahran Plains", 9, 20, 70 }, { "The Azure Span", 9, 30, 70 },
	{ "Thaldraszus", 9, 40, 70 }, { "The Forbidden Reach", 9, 70, 70 }, { "Zaralek Cavern", 9, 10, 80 },
	{ "Emerald Dream", 9, 10, 80 },
	{ "Isle of Dorn", 10, 70, 73 }, { "The Ringing Deeps", 10, 73, 75 }, { "Hallowfall", 10, 75, 78 },
	{ "Azj-Kahet", 10, 78, 80 },
	{ "Eversong Woods", 11, 80, 83 }, { "Zul'Aman", 11, 83, 88 }, { "Harandar", 11, 83, 88 },
	{ "Voidstorm", 11, 88, 90 },
}

-- WHAT: This game's zone names in pick order (Calendar.ZONES) and, on Retail, each name's { expansion, lowest, highest }
--       (Calendar.INFO; empty on Forever).
-- WHY:  The picks and the zone comparison need only names, so both games share that code; Forever's list has no levels.
Calendar.ZONES, Calendar.INFO = FOREVER_ZONES, {}
if ns.Game.IsRetail() then
	Calendar.ZONES = {}
	for i, z in ipairs(RETAIL_ZONES) do
		Calendar.ZONES[i] = z[1]
		Calendar.INFO[z[1]] = { exp = z[2], lo = z[3], hi = z[4] }
	end
end

Calendar.SLOT_HOURS = 2 -- WHAT: Hours per hot zone window. WHY: PRD story 45: a two-hour hot zone.

-- ---------------------------------------------------------------------------------------------
-- Pure: dates, the hash and the picks
-- ---------------------------------------------------------------------------------------------

-- WHAT: Days since 1970-01-01 for a calendar date (any year, month 1-12, day 1-31).
-- WHY:  The streak compares days ("yesterday", "two days ago") across month and year ends; this is the standard
--       civil-date count, in whole-number maths that gives the same answer in Lua 5.1 (the game) and 5.3 (the tests).
function Calendar.DayNumber(y, m, d)
	if m <= 2 then y = y - 1 end
	local era = math.floor(y / 400)
	local yoe = y - era * 400
	local mp = (m + 9) % 12
	local doy = math.floor((153 * mp + 2) / 5) + d - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return era * 146097 + doe - 719468
end

-- WHAT: A whole number from a text, the same on every client.
-- WHY:  WoW's Lua 5.1 has no bit operators, so this multiplies and takes remainders; every value stays far below
--       2^53, where Lua 5.1's numbers are still exact, so the game and the tests agree to the last digit.
function Calendar.Hash(text)
	-- WHAT: Starts as a float (7.0), so every step is float maths. WHY: The game's numbers are all doubles; the
	--       tests' Lua (fengari) keeps whole numbers as 32-bit integers, which wrap past 2^31 and would give other picks.
	local h = 7.0
	for i = 1, #text do h = (h * 31 + text:byte(i)) % 2147483647 end
	-- WHAT: One more mixing step. WHY: Dates differing only in their last digit would otherwise give neighbouring picks.
	return (h * 48271) % 2147483647
end

-- WHAT: "2026-12-22" for a date. WHY: The text the picks are hashed from; zero-padded so it's always the same.
function Calendar.DateText(y, m, d) return string.format("%04d-%02d-%02d", y, m, d) end

-- WHAT: The list index picked by a text. WHY: One place turns a hash into a zone, for both picks.
local function Pick(text) return Calendar.Hash(text) % #Calendar.ZONES + 1 end

-- WHAT: Everything about one moment `t` = { y, m, d, hour, min } in realm time: the day number, the date, today's
--       Commission zone, the window (slot) number, the hot zone and the minutes until the hot zone changes. `key` is
--       the realm key on Retail, nil on Forever.
-- WHY:  One pure function for the pages, the report and the tests. The hot zone moves to the next zone when it
--       lands on the Commission's, so there are always two places to go. The key makes a connected-realm group share
--       its picks while other realms get their own (#49); without one the hashed text is as it always was on Forever.
function Calendar.At(t, key)
	local date = Calendar.DateText(t.y, t.m, t.d)
	local seed = (key and (key .. ":") or "") .. date
	local c = Pick("C:" .. seed)
	local slot = math.floor(t.hour / Calendar.SLOT_HOURS)
	local h = Pick("H:" .. seed .. ":" .. slot)
	if h == c then h = h % #Calendar.ZONES + 1 end
	return {
		day = Calendar.DayNumber(t.y, t.m, t.d),
		date = date,
		commission = Calendar.ZONES[c],
		slot = slot,
		hot = Calendar.ZONES[h],
		left = (slot + 1) * Calendar.SLOT_HOURS * 60 - (t.hour * 60 + t.min),
	}
end

-- WHAT: "1h 12m left", "2h left" or "45m left". WHY: Time left in the hot zone, short enough for one line.
function Calendar.LeftText(minutes)
	local h, m = math.floor(minutes / 60), minutes % 60
	if h > 0 and m > 0 then return h .. "h " .. m .. "m left" end
	if h > 0 then return h .. "h left" end
	return m .. "m left"
end

-- WHAT: True when two zone names are the same, ignoring case and spaces at the ends.
-- WHY:  The game's zone text and the list are compared; a stray space or capital mustn't miss a Commission.
function Calendar.SameZone(a, b)
	if type(a) ~= "string" or type(b) ~= "string" then return false end
	-- WHAT: Trimmed (ns.Trim) and lower-cased. WHY: The same trim the Here page uses on zone names (#31).
	return ns.Trim(a):lower() == ns.Trim(b):lower()
end

-- ---------------------------------------------------------------------------------------------
-- Pure: the streak
-- ---------------------------------------------------------------------------------------------

-- WHAT: Records a Commission done on `day` in the streak `st` = { count, last, best }. Returns true when it changed.
-- WHY:  The day after the last one extends the streak; a later day starts it again at 1; the same day twice counts once.
function Calendar.Complete(st, day)
	if st.last == day then return false end
	st.count = (st.last == day - 1) and ((st.count or 0) + 1) or 1
	st.last = day
	if st.count > (st.best or 0) then st.best = st.count end
	return true
end

-- WHAT: The streak to show on `day`: its count while the last Commission was today or yesterday, else 0.
-- WHY:  "Missing a day resets it": once a whole day passes with no Commission done, the streak is gone, even before
--       the next one is done.
function Calendar.Current(st, day)
	if st.last and st.last >= day - 1 then return st.count or 0 end
	return 0
end

-- WHAT: True when today's Commission is done. WHY: The pages say "done" and a second piece prints nothing.
function Calendar.Done(st, day) return st.last == day end

-- WHAT: "Daily streak: 4 days (best 9)", "Daily streak: 1 day" or "Daily streak: none yet".
-- WHY:  The Card's streak line (PRD story 7). The best is shown once it's more than the current streak.
function Calendar.StreakText(st, day)
	local n = Calendar.Current(st, day)
	local text = n == 0 and "Daily streak: none yet" or ("Daily streak: " .. n .. (n == 1 and " day" or " days"))
	if (st.best or 0) > n then text = text .. " (best " .. st.best .. ")" end
	return text
end

-- WHAT: A zone with its notes in one pair of brackets: "Drustvar (BfA)", "Drustvar (BfA, levels 20-60, done)"; on Forever
--       just "Duskwood (done)" or "Duskwood". `note` is extra text or nil; `levels` adds the level range.
-- WHY:  With zones from every expansion, a Retail player may not know where one is (#49). Forever's list has no
--       expansions, so its texts stay as they were.
function Calendar.ZoneText(zone, note, levels)
	local info, notes = Calendar.INFO[zone], {}
	if info then
		notes[1] = ns.Game.ExpansionName(info.exp)
		if levels then notes[2] = "levels " .. info.lo .. "-" .. info.hi end
	end
	if note then notes[#notes + 1] = note end
	return #notes > 0 and (zone .. " (" .. table.concat(notes, ", ") .. ")") or zone
end

-- WHAT: "Duskwood (Commission, done)" or "(Commission, not done)". WHY: Shared by the Card and the report.
local function CommissionText(a, st, levels)
	return Calendar.ZoneText(a.commission, "Commission, " .. (Calendar.Done(st, a.day) and "done" or "not done"), levels)
end

-- WHAT: The Card's line: "Today: Duskwood (Commission, not done) · hot zone Westfall, 1h 12m left".
-- WHY:  PRD story 44-45: the Codex shows today's goals; the Card is the page opened most.
function Calendar.CardLine(a, st)
	return "Today: " .. CommissionText(a, st) .. DOT .. "hot zone " .. Calendar.ZoneText(a.hot) .. ", "
		.. Calendar.LeftText(a.left)
end

-- WHAT: The Here page's line for the zone the player is in: the hot zone (in gold when it's this zone) and the
--       Commission ("get a set piece here" when it's this zone and not done yet).
-- WHY:  PRD story 36: the hot zone shown when you're in it; the Commission is the other reason to be somewhere.
function Calendar.HereLine(a, st, zone)
	local hot = Calendar.SameZone(zone, a.hot)
		and (BRIGHT .. "You're in the hot zone|r, " .. Calendar.LeftText(a.left))
		or ("Hot zone: " .. Calendar.ZoneText(a.hot) .. ", " .. Calendar.LeftText(a.left))
	local done = Calendar.Done(st, a.day)
	local com
	if Calendar.SameZone(zone, a.commission) then
		com = BRIGHT .. "Today's Commission is here|r" .. (done and " (done)" or ": get a set piece here")
	else
		com = "Commission: " .. Calendar.ZoneText(a.commission, done and "done" or nil)
	end
	return hot .. DOT .. com
end

-- WHAT: The /codex today text, with each zone's levels on Retail. WHY: Checks the picks and the streak from chat, without
--       opening the window; chat has room for the levels, the pages' single lines don't.
function Calendar.ReportText(a, st)
	return "today's Commission: " .. CommissionText(a, st, true) .. DOT .. "hot zone: "
		.. Calendar.ZoneText(a.hot, nil, true) .. ", " .. Calendar.LeftText(a.left) .. DOT
		.. Calendar.StreakText(st, a.day):lower() .. "."
end

-- ---------------------------------------------------------------------------------------------
-- The game: realm time, saved streak, completing the Commission
-- ---------------------------------------------------------------------------------------------

-- WHAT: The realm's date and time now (ns.RealmNow in Core.lua). WHY: One realm clock, shared with the seasons (#48).
Calendar.Now = ns.RealmNow

-- WHAT: Today's picks now, for this realm's key on Retail. WHY: The pages and the tracker all ask for the same thing.
--       The key is asked each time, since the game knows the realm only from login on.
function Calendar.Today() return Calendar.At(Calendar.Now(), ns.Game.RealmKey()) end

-- WHAT: The saved streak, made on first use: { count, last, best }. WHY: Kept per account on Forever; per realm
--       on Retail (ns.RealmDB, #47), where each realm has its own Commission.
function Calendar.DB()
	local db = ns.RealmDB()
	db.streak = db.streak or { count = 0, best = 0 }
	return db.streak
end

-- WHAT: Told of each real set piece obtained and the zone it was obtained in; completes today's Commission when the
--       zone matches. Prints one line and redraws the open page when it does. Returns true when it completed it.
-- WHY:  The owner's choice: the Commission is done by getting a set piece in its zone. Free-roll grades are given
--       at install, not obtained, so they never count.
function Calendar.OnPiece(zone, src)
	if src == "free" then return false end
	local a = Calendar.Today()
	if not Calendar.SameZone(zone, a.commission) then return false end
	local st = Calendar.DB()
	if not Calendar.Complete(st, a.day) then return false end
	ns.Print("Daily Commission done: " .. a.commission .. ". " .. Calendar.StreakText(st, a.day) .. ".")
	if ns.RefreshOpenPage then ns.RefreshOpenPage() end
	return true
end

-- WHAT: The /codex today report. WHY: The slash command's entry point.
function Calendar.Report() return Calendar.ReportText(Calendar.Today(), Calendar.DB()) end
