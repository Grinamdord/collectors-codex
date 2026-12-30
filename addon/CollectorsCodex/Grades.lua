-- Collector's Codex: the grade engine and the one-time free roll.
-- WHAT: Every set piece collected gets a condition grade from 0 to 100 with a band name (Battered to Pristine) and a
--       rare Masterwork flag, derived by hash from fixed inputs (account ID, item, how it was obtained, when). A set's
--       grade is the average of its collected pieces' best grades; a finished set also gets an edition (Bronze,
--       Silver, Gold, Masterwork). At first run every piece already collected gets a free roll, once.
-- WHY:  PRD-001 (Grades): the same inputs always give the same grade, so other Codex users can recompute a shared
--       grade. The hash is a standard one (FNV-1a, then MurmurHash3's fmix32 finaliser), done with plain arithmetic
--       because WoW's Lua 5.1 has no bit operators; any language can reproduce it exactly.
local _, ns = ...
local Grades = {}
ns.Grades = Grades

-- ---------------------------------------------------------------------------------------------
-- Tunable numbers (PRD-001's proposed values)
-- ---------------------------------------------------------------------------------------------

-- WHAT: Everything a later balance pass may change, in one table: band names by lowest grade, the Masterwork chance,
--       the vendor cap, and editions by lowest set grade (each list in ascending order).
-- WHY:  Issue #4: "one tunable table". Code reads only from here, so a retune is a one-place edit.
Grades.TABLE = {
	bands = { { 0, "Battered" }, { 20, "Worn" }, { 40, "Sturdy" }, { 60, "Fine" }, { 80, "Superb" }, { 95, "Pristine" } },
	masterwork = 0.01,
	vendorCap = 60,
	editions = { { 0, "Bronze" }, { 50, "Silver" }, { 75, "Gold" }, { 95, "Masterwork" } },
}

-- WHAT: How a piece was obtained: the saved code and how it reads. WHY: Codes stay short in the saved data and in
--       the hashed text; the names are what players see (PRD story 21).
Grades.SOURCES = { drop = "Drop", quest = "Quest reward", craft = "Crafted", vendor = "Vendor", free = "Free roll" }

-- ---------------------------------------------------------------------------------------------
-- 32-bit arithmetic without bit operators
-- ---------------------------------------------------------------------------------------------

-- WHAT: Written as floats (".0"). WHY: Every step below stays under 2^53, which a float holds exactly. WoW's Lua 5.1
--       has only floats, but the test runtime (fengari) has 32-bit integers that wrap above 2^31; float constants make
--       the arithmetic float there too, so both give the same numbers.
local TWO32, TWO16 = 4294967296.0, 65536.0

-- WHAT: XOR of two 4-bit values, as a 16x16 table built once. WHY: XOR one nibble at a time needs only 8 lookups per
--       32-bit value, instead of 32 halvings bit by bit.
local XOR4 = {}
for a = 0, 15 do
	XOR4[a] = {}
	for b = 0, 15 do
		local r, bit, x, y = 0, 1, a, b
		for _ = 1, 4 do
			if x % 2 ~= y % 2 then r = r + bit end
			x, y, bit = math.floor(x / 2), math.floor(y / 2), bit * 2
		end
		XOR4[a][b] = r
	end
end

-- WHAT: a XOR b for whole numbers from 0 to 2^32 - 1. WHY: Needed by both FNV-1a and fmix32.
local function Xor(a, b)
	local r, scale = 0.0, 1.0 -- WHAT: Floats. WHY: The total passes 2^31 (see TWO32 above).
	for _ = 1, 8 do
		local x, y = a % 16, b % 16
		r = r + XOR4[x][y] * scale
		a, b, scale = math.floor(a / 16), math.floor(b / 16), scale * 16
	end
	return r
end

-- WHAT: (a * b) mod 2^32, multiplying in 16-bit halves. WHY: A full 32x32-bit product (up to 2^64) is past the 2^53
--       a Lua number holds exactly; the halves keep every step exact.
local function Mul(a, b)
	local alo, ahi = a % TWO16, math.floor(a / TWO16)
	local blo, bhi = b % TWO16, math.floor(b / TWO16)
	return (alo * blo + ((ahi * blo + alo * bhi) % TWO16) * TWO16) % TWO32
end

-- WHAT: The 32-bit FNV-1a hash of a string's bytes. WHY: Standard and tiny; published test values check this copy.
function Grades.Fnv1a(s)
	local h = 2166136261
	for i = 1, #s do h = Mul(Xor(h, s:byte(i)), 16777619) end
	return h
end

-- WHAT: MurmurHash3's 32-bit finaliser. WHY: FNV-1a alone changes little when one digit of the item number changes, so
--       neighbouring items would get related grades; fmix32 spreads every input bit over the whole result.
function Grades.Fmix(h)
	h = Xor(h, math.floor(h / 65536))
	h = Mul(h, 2246822507)
	h = Xor(h, math.floor(h / 8192))
	h = Mul(h, 3266489909)
	return Xor(h, math.floor(h / 65536))
end

-- WHAT: The hash used for grades: fmix32(FNV-1a(text)), a whole number from 0 to 2^32 - 1.
function Grades.Hash(s) return Grades.Fmix(Grades.Fnv1a(s)) end

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The name for a grade or set grade from an ascending { lowest, name } list. WHY: Shared by bands and editions.
local function Pick(list, g)
	local name = list[1][2]
	for _, row in ipairs(list) do if g >= row[1] then name = row[2] end end
	return name
end

-- WHAT: A grade's band name ("Battered" ... "Pristine"). WHY: PRD story 13: a grade reads like an item description.
function Grades.Band(g) return Pick(Grades.TABLE.bands, g) end

-- WHAT: A set grade's edition ("Bronze" ... "Masterwork"). WHY: PRD story 28: improving a set has visible steps.
function Grades.Edition(g) return Pick(Grades.TABLE.editions, g) end

-- WHAT: The text a roll hashes: "account|item|source|time", the time as a whole number.
-- WHY:  One fixed layout is what lets another user recompute the grade from the same four inputs.
function Grades.Inputs(account, itemID, source, at)
	return tostring(account) .. "|" .. string.format("%d", itemID) .. "|" .. tostring(source) .. "|" .. string.format("%d", at)
end

-- WHAT: One roll: { g = grade 0-100, mw = Masterwork flag, src = source, at = time }.
-- WHY:  The grade and the Masterwork flag come from two different hashes of the same inputs, so a Masterwork isn't
--       tied to a high grade. Vendor buys squeeze the roll into 0-vendorCap and never get Masterwork (PRD story 17:
--       buying a set mustn't beat farming it); scaling keeps vendor grades spread out instead of piling up at the cap.
function Grades.Roll(account, itemID, source, at)
	local text = Grades.Inputs(account, itemID, source, at)
	-- WHAT: math.floor makes the grade a whole number. WHY: The hash is a float; a grade must print as "82", not "82.0".
	local g = math.floor(Grades.Hash(text) % 101)
	local mw = (Grades.Hash("mw|" .. text) % 10000) < math.floor(Grades.TABLE.masterwork * 10000 + 0.5)
	if source == "vendor" then
		g = math.floor(g * (Grades.TABLE.vendorCap + 1) / 101)
		mw = false
	end
	return { g = g, mw = mw, src = source, at = at }
end

-- WHAT: True when roll `a` beats record `b`: a higher grade, or the same grade with Masterwork where `b` has none.
-- WHY:  Shared by Keep and the tracker's chat line ("up from" or "kept"), so both agree on what "better" means.
local function Better(a, b) return a.g > b.g or (a.g == b.g and a.mw and not b.mw) or false end
Grades.Better = Better

-- WHAT: The best real (not free-roll) roll after a new roll: { g, mw, at }, or nil while there is none.
-- WHY:  PRD story 19: realm records count only grades earned after install (issue #12). A free-roll grade kept as the
--       piece's best would otherwise hide a lower real one.
local function KeepReal(old, roll)
	local was = old and old.real
	if roll.src == "free" then return was end
	if not was or Better(roll, was) then return { g = roll.g, mw = roll.mw, at = roll.at } end
	return was
end

-- WHAT: The saved record after a new roll: { g, mw, src, first, best, real }. The better roll's grade, flag and source
--       are kept; `first` is when the piece was first graded, `best` when the kept grade was rolled, `real` the best
--       real roll (see KeepReal). Returns a new table.
-- WHY:  PRD story 15: a new copy rolls again and the better grade stays, so farming a piece again can still pay off.
function Grades.Keep(old, roll)
	local real = KeepReal(old, roll)
	if not old then return { g = roll.g, mw = roll.mw, src = roll.src, first = roll.at, best = roll.at, real = real } end
	if Better(roll, old) then return { g = roll.g, mw = roll.mw, src = roll.src, first = old.first, best = roll.at, real = real } end
	return { g = old.g, mw = old.mw, src = old.src, first = old.first, best = old.best, real = real }
end

-- WHAT: A set's grade from its collected pieces' saved grades (`records` = { [itemID] = record }), under the Album's
--       counting `mode`. Returns { grade (nil when no collected piece is graded), band, graded, collected, total,
--       finished, edition (finished sets only) }.
-- WHY:  PRD stories 26-28: the average of the pieces' best grades; an unfinished set shows a "so far" grade with how
--       many pieces are in, and earns its edition only when finished (owner, 2026-12-15).
function Grades.SetGrade(s, records, mode)
	local sum, graded, collected, total = 0, 0, 0, 0
	for _, p in ipairs(s.pieces or {}) do
		if p.ap ~= nil then
			total = total + 1
			if ns.SetCatalogue.IsCollected(p, mode) then
				collected = collected + 1
				local r = records and records[p.id]
				if r then sum, graded = sum + r.g, graded + 1 end
			end
		end
	end
	local out = { graded = graded, collected = collected, total = total, finished = total > 0 and collected >= total }
	if graded > 0 then
		out.grade = math.floor(sum / graded + 0.5)
		out.band = Grades.Band(out.grade)
		if out.finished then out.edition = Grades.Edition(out.grade) end
	end
	return out
end

-- WHAT: A piece's grade as text: "82 Superb", plus ", Masterwork" when flagged. WHY: One wording for every page.
function Grades.Text(r)
	if not r then return nil end
	return r.g .. " " .. Grades.Band(r.g) .. (r.mw and ", Masterwork" or "")
end

-- ---------------------------------------------------------------------------------------------
-- Saved data and the free roll
-- ---------------------------------------------------------------------------------------------

-- WHAT: The account's grades in the saved data: { account = ID, freeRollAt = time or nil, freeRollScan = time of
--       the GAH scan it used, or nil, pieces = { [itemID] = record } }, created on first use.
--       The account ID is a random 12-hex-digit code made once.
-- WHY:  Grades are account-wide (PRD story 53), per item (a piece in two sets has one grade). A random ID identifies
--       the account's rolls without revealing anything about the player (owner, 2026-12-15).
function Grades.DB()
	local db = ns.InitDB()
	db.grades = db.grades or {}
	local d = db.grades
	d.pieces = d.pieces or {}
	if type(d.account) ~= "string" or d.account == "" then
		d.account = string.format("%06x%06x", math.random(0, 16777215), math.random(0, 16777215))
	end
	return d
end

-- WHAT: The saved record for one item, or nil. WHY: The pages ask for one piece at a time.
function Grades.Of(itemID) return Grades.DB().pieces[itemID] end

-- WHAT: One copy of a piece obtained: rolls it (source "drop", "quest", "craft" or "vendor", `at` = when it was
--       obtained), saves the better of the new roll and the saved record, and returns the roll, the saved record and
--       the record before (nil for a first copy).
-- WHY:  PRD story 15: every copy rolls again and the better grade is kept, with the first and best dates. The old
--       record comes back so the chat line can say "up from" or "kept".
function Grades.Obtain(itemID, source, at)
	local d = Grades.DB()
	local old = d.pieces[itemID]
	local roll = Grades.Roll(d.account, itemID, source, at)
	local rec = Grades.Keep(old, roll)
	d.pieces[itemID] = rec
	return roll, rec, old
end

-- WHAT: True while the free roll still has to run: it never ran, or it ran in 0.1.0 and graded nothing.
-- WHY:  0.1.0 marked the roll done even when there was no finished GAH scan to grade from, so those collections would
--       stay ungraded for good (#46). A roll that recorded its scan is always done, also at 0 pieces. An older one worked
--       if any piece was first graded at the install time: `first` stays when a later copy beats the free grade.
function Grades.FreeRollDue()
	local d = Grades.DB()
	if not d.freeRollAt then return true end
	if d.freeRollScan then return false end
	local created = ns.InitDB().created
	for _, r in pairs(d.pieces) do if r.first == created then return false end end
	return true
end

-- WHAT: The one-time free roll: every set piece with a look that is collected (its own look, or the same look through
--       another item) and has no grade yet gets one, source "free", timed at the Codex's install time. Returns how many
--       pieces were graded, or nil when it had already run, or there is no catalogue or finished GAH scan yet.
--       `scannedAt` is when GAH finished the scan the catalogue was built from (nil while its first scan runs).
-- WHY:  PRD story 18: past collecting isn't wasted. The install time (CollectorsCodexDB.created) is the fixed "when"
--       input, so the free roll is reproducible. Shared looks count because the Album counts them as collected in
--       "looks" mode. `freeRollAt` and `freeRollScan` are set at the end, so it never runs again; without a catalogue or a
--       finished scan it waits for the next chance instead of marking itself done, since pieces the scan hasn't reached
--       yet would never get their roll (#46).
function Grades.FreeRoll(cat, scannedAt)
	if not cat or not scannedAt or not Grades.FreeRollDue() then return nil end
	local d = Grades.DB()
	local at, n = ns.InitDB().created, 0
	for _, s in ipairs(cat.sets or {}) do
		for _, p in ipairs(s.pieces or {}) do
			if p.ap ~= nil and ns.SetCatalogue.IsCollected(p, "looks") and not d.pieces[p.id] then
				d.pieces[p.id] = Grades.Keep(nil, Grades.Roll(d.account, p.id, "free", at))
				n = n + 1
			end
		end
	end
	d.freeRollAt, d.freeRollScan = time(), scannedAt
	return n
end
