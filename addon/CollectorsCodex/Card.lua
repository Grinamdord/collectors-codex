-- Collector's Codex: the Collector's Card, the page the window opens on.
-- WHAT: One card for the whole account: rank and title from a collection score, the alts, the best finished sets
--       with their grades and editions, and a button that puts a plain-text summary into the chat box.
-- WHY:  Issue #6 (PRD stories 1-4, 8, 9). The score, titles and best-sets rule are the owner's picks (2026-12-18).
--       Realm records, season standing and the daily streak (stories 5-7) join the card in later issues.
local _, ns = ...
local Card = {}
ns.Card = Card

-- ---------------------------------------------------------------------------------------------
-- Tunable numbers (owner, 2026-12-18)
-- ---------------------------------------------------------------------------------------------

-- WHAT: Points per finished set, the extra points a finished set's edition adds, points per graded piece, the rank
--       titles by lowest score (ascending), and how many best sets the card shows.
-- WHY:  PRD: "the formula is a tunable table". Every finished set and graded piece counts, and quality counts more.
--       The thresholds put a collection like the owner's (16 finished sets, 246 graded pieces: 451) on rank 5 of 12,
--       leaving room to grow. Each realm record held adds perRecord (owner, 2026-12-22, issue #12).
Card.TABLE = {
	perSet = 10,
	editionBonus = { Bronze = 0, Silver = 5, Gold = 15, Masterwork = 30 },
	perPiece = 1,
	perRecord = 20,
	ranks = {
		{ 0, "Rummager" }, { 25, "Gatherer" }, { 100, "Hoarder" }, { 250, "Collector" }, { 400, "Curator" },
		{ 700, "Archivist" }, { 1100, "Connoisseur" }, { 1600, "Antiquarian" }, { 2300, "Master Curator" },
		{ 3200, "Grand Archivist" }, { 4400, "Keeper of the Codex" }, { 6000, "Living Legend" },
	},
	best = 6,
}

-- WHAT: Editions from best to least. WHY: The summary and the chat line list editions in this order.
Card.EDITION_ORDER = { "Masterwork", "Gold", "Silver", "Bronze" }

local DOT = ns.C.DOT -- WHAT: A middle dot between spaces (ns.C in Core.lua, #29). WHY: Same separator as the Album.
local CHAT_MAX = 255      -- WHAT: The longest line the chat box sends. WHY: A longer one would be cut off.

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The number of entries in a table keyed by item number. WHY: Saved grades are keyed, so # doesn't count them.
local CountKeys = ns.Count -- (Core.lua; one key count for every file, #30)

-- WHAT: How many of a set's pieces have a Masterwork grade saved. WHY: Breaks ties between equally graded sets.
local function MasterworkPieces(s, records)
	local n = 0
	for _, p in ipairs(s.pieces or {}) do
		local r = records and records[p.id]
		if p.ap ~= nil and r and r.mw then n = n + 1 end
	end
	return n
end

-- WHAT: Goes through every set once. `gradeOf(s)` gives a set's grade summary (Grades.SetGrade's shape); `records`
--       are the saved piece grades. Returns { finished, editions = { [name] = count }, pieces, graded = list of
--       { set, grade, edition, mw } for finished, graded sets }.
-- WHY:  The score, the stats line and the best sets all come from one pass, using the Album's own set grades so the
--       card and the Album agree.
function Card.Summarize(sets, gradeOf, records)
	local out = { finished = 0, editions = {}, pieces = CountKeys(records), graded = {} }
	for _, s in ipairs(sets or {}) do
		local g = gradeOf(s)
		if g and g.finished then
			out.finished = out.finished + 1
			-- WHAT: A finished set with no graded piece yet counts as finished but has no edition. WHY: It is done, but
			--       there is no grade to show or to rank by.
			if g.grade and g.edition then
				out.editions[g.edition] = (out.editions[g.edition] or 0) + 1
				out.graded[#out.graded + 1] = { set = s, grade = g.grade, edition = g.edition, mw = MasterworkPieces(s, records) }
			end
		end
	end
	return out
end

-- WHAT: The collection score: points per finished set, each finished set's edition bonus, points per graded piece,
--       points per realm record held (`summary.records`, 0 when not given).
-- WHY:  The owner's formula (2026-12-18, records 2026-12-22); every number comes from Card.TABLE.
function Card.Score(summary)
	local T = Card.TABLE
	local score = summary.finished * T.perSet + summary.pieces * T.perPiece + (summary.records or 0) * T.perRecord
	for name, n in pairs(summary.editions) do score = score + n * (T.editionBonus[name] or 0) end
	return score
end

-- WHAT: The rank for a score: { rank (1-based), title, nextTitle, toNext (points still needed) }; nextTitle and
--       toNext are nil at the top rank.
-- WHY:  PRD story 3: the rank grows with the collection, and showing the next title gives something to aim for.
function Card.Rank(score)
	local ranks = Card.TABLE.ranks
	local i = 1
	for j, r in ipairs(ranks) do if score >= r[1] then i = j end end
	local nxt = ranks[i + 1]
	return { rank = i, title = ranks[i][2], nextTitle = nxt and nxt[2], toNext = nxt and (nxt[1] - score) }
end

-- WHAT: The best `n` (default Card.TABLE.best) finished sets: highest grade first, then more Masterwork pieces,
--       then by name. Returns a new list; `graded` is left as it was.
-- WHY:  PRD story 4: show off the finest work. The name order makes the choice the same every time.
function Card.Best(graded, n)
	local list = {}
	for i, e in ipairs(graded or {}) do list[i] = e end
	table.sort(list, function(a, b)
		if a.grade ~= b.grade then return a.grade > b.grade end
		if a.mw ~= b.mw then return a.mw > b.mw end
		return (a.set.name or "") < (b.set.name or "")
	end)
	local out = {}
	for i = 1, math.min(n or Card.TABLE.best, #list) do out[i] = list[i] end
	return out
end

-- WHAT: The edition counts as text, best edition first: "9 Silver, 7 Bronze", or "" when there are none.
-- WHY:  Shared by the stats line and the chat line, so both word the editions the same way.
function Card.EditionText(editions)
	local parts = {}
	for _, name in ipairs(Card.EDITION_ORDER) do
		local n = editions[name]
		if n and n > 0 then parts[#parts + 1] = n .. " " .. name end
	end
	return table.concat(parts, ", ")
end

-- WHAT: Text that is safe to type into chat: "|" (the game's code character) becomes "/".
-- WHY:  PRD: the card is linked as plain text. A "|" in a set name would start a colour or link code and the chat
--       box would refuse or mangle the line.
local function Plain(text) return (tostring(text):gsub("|", "/")) end

-- WHAT: "1 set finished" or "16 sets finished", and "1 piece graded" or "246 pieces graded".
-- WHY:  The own card, its chat line and another player's card (CardView.lua) use the same words.
function Card.SetsText(n) return n == 1 and "1 set finished" or (n .. " sets finished") end
function Card.PiecesText(n) return n == 1 and "1 piece graded" or (n .. " pieces graded") end

-- WHAT: The plain-text chat line: "[Collector's Codex] Rank 5 Curator, 451 pts, 16 sets finished (9 Silver,
--       7 Bronze). Best: <set> Silver 72, <set> Silver 68", with as many best sets as fit in 255 characters.
-- WHY:  PRD story 9: share the card without special links. The line is cut at a whole set, never mid-name.
function Card.ChatLine(rank, score, summary, best)
	local sets = Card.SetsText(summary.finished)
	local eds = Card.EditionText(summary.editions)
	local line = "[Collector's Codex] Rank " .. rank.rank .. " " .. rank.title .. ", " .. score .. " pts, " .. sets
		.. (eds ~= "" and (" (" .. eds .. ")") or "") .. "."
	line = Plain(line)
	local sep = " Best: "
	for _, e in ipairs(best or {}) do
		local piece = sep .. Plain(e.set.name) .. " " .. e.edition .. " " .. e.grade
		if #line + #piece > CHAT_MAX then break end
		line = line .. piece
		sep = ", "
	end
	return line
end

-- WHAT: Everything the page shows, from the set list (`cat`), a grade function, the saved grades and the realm records
--       held (a list, or nil): { summary, score, rank, best, held }.
-- WHY:  One call for the page, kept apart from frames so it can be tested.
function Card.Model(sets, gradeOf, records, held)
	local summary = Card.Summarize(sets, gradeOf, records)
	summary.records = held and #held or 0
	local score = Card.Score(summary)
	return { summary = summary, score = score, rank = Card.Rank(score), best = Card.Best(summary.graded), held = held or {} }
end

-- WHAT: The header's lines: "Rank 5 · Curator", "451 points · 249 to Archivist" (or "· top rank") and "16 sets
--       finished: 9 Silver, 7 Bronze · 246 pieces graded".
-- WHY:  Kept apart from the frames so the wording is tested.
function Card.Header(m)
	local r = m.rank
	local nextText = r.nextTitle and (r.toNext .. " to " .. r.nextTitle) or "top rank"
	local s = m.summary
	local eds = Card.EditionText(s.editions)
	local sets, pieces = Card.SetsText(s.finished), Card.PiecesText(s.pieces)
	return {
		title = "Rank " .. r.rank .. DOT .. r.title,
		score = m.score .. " points" .. DOT .. nextText,
		stats = sets .. (eds ~= "" and (": " .. eds) or "") .. DOT .. pieces,
	}
end

-- ---------------------------------------------------------------------------------------------
-- Sharing with other players (issue #11; pure)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The version of the card message layout. WHY: A later layout change can be told apart and refused.
Card.FORMAT = "1"

-- WHAT: When the card last changed: the latest first or best date among the saved grades, or `created` when none.
-- WHY:  PRD story 11: a viewer sees how current a card is; a new grade is what changes a card.
function Card.Updated(records, created)
	local latest
	for _, r in pairs(records or {}) do
		for _, t in ipairs({ r.best, r.first }) do
			if type(t) == "number" and (not latest or t > latest) then latest = t end
		end
	end
	return latest or created
end

-- WHAT: A card as a flat list of message fields: format, updated, score, rank, title, sets finished, the edition
--       counts (Masterwork, Gold, Silver, Bronze), pieces graded, alts, how many best sets, then key, name, edition,
--       grade and Masterwork pieces for each best set.
-- WHY:  The compact summary PRD-001 shares; set pieces are only sent when a set is opened (Card.SetFields).
function Card.SummaryFields(m, updated, alts)
	local e = m.summary.editions
	local f = { Card.FORMAT, updated or 0, m.score, m.rank.rank, m.rank.title, m.summary.finished,
		e.Masterwork or 0, e.Gold or 0, e.Silver or 0, e.Bronze or 0, m.summary.pieces, alts or 0, #m.best }
	for _, b in ipairs(m.best) do
		f[#f + 1] = b.set.key; f[#f + 1] = b.set.name; f[#f + 1] = b.edition; f[#f + 1] = b.grade; f[#f + 1] = b.mw
	end
	return f
end

-- WHAT: Received text made safe to show (ns.SafeText): "|" becomes "/", line breaks and runs of spaces become one
--       space, and it's cut at 64 characters.
-- WHY:  Text from another player goes straight onto the page; a "|" would start a game text code (a colour, an
--       embedded texture), and a line break or a huge name would break the layout (#22).
local function Shown(text) return ns.SafeText(text, 64) end

-- WHAT: The card from received fields, or nil when they aren't a card this version reads.
-- WHY:  Another player's message is checked field by field instead of trusted.
function Card.ParseSummary(f)
	if type(f) ~= "table" or f[1] ~= Card.FORMAT then return nil end
	local n = {}
	for i = 2, 13 do
		if i ~= 5 then n[i] = tonumber(f[i]); if not n[i] then return nil end end
	end
	local c = { updated = n[2], score = n[3], rank = n[4], title = Shown(f[5]), finished = n[6],
		editions = { Masterwork = n[7], Gold = n[8], Silver = n[9], Bronze = n[10] }, pieces = n[11], alts = n[12],
		best = {} }
	for i = 1, math.min(n[13], Card.TABLE.best) do
		local j = 13 + (i - 1) * 5
		local grade, mw = tonumber(f[j + 4]), tonumber(f[j + 5])
		if not f[j + 1] or not grade then break end
		c.best[i] = { key = f[j + 1], name = Shown(f[j + 2]), edition = Shown(f[j + 3]), grade = grade, mw = mw or 0 }
	end
	return c
end

-- WHAT: One set's pieces as fields: key, name, then item ID, grade ("" when none), Masterwork ("1" or "") and owned
--       ("1" or "") per piece with a look. `owned(p)` says whether a piece is collected.
-- WHY:  The full set details, sent only when a viewer opens the set (issue #11). Item IDs mean the same on every
--       client, while set keys come from each player's own GAH data.
function Card.SetFields(s, records, owned)
	local f = { s.key, s.name }
	for _, p in ipairs(s.pieces or {}) do
		if p.ap ~= nil then
			local r = records and records[p.id]
			f[#f + 1] = p.id
			f[#f + 1] = r and r.g or ""
			f[#f + 1] = (r and r.mw) and "1" or ""
			f[#f + 1] = owned(p) and "1" or ""
		end
	end
	return f
end

-- WHAT: A set from received fields: { key, name, pieces = { { id, g (or nil), mw, owned } } }, or nil.
function Card.ParseSet(f)
	if type(f) ~= "table" or not f[1] or f[1] == "" then return nil end
	local out = { key = f[1], name = Shown(f[2]), pieces = {} }
	for j = 3, #f - 3, 4 do
		local id = tonumber(f[j])
		if id then
			out.pieces[#out.pieces + 1] = { id = id, g = tonumber(f[j + 1]), mw = f[j + 2] == "1", owned = f[j + 3] == "1" }
		end
	end
	return out
end

-- WHAT: The card model now, with the catalogue, or nil and why there's none.
-- WHY:  Shared by the Card page and the answer to another player's request, so both show the same card.
function Card.Current()
	local cat, why = ns.Album.Data()
	if not cat then return nil, why end
	local held = ns.Records and ns.Records.Mine() or nil
	return Card.Model(cat.sets, function(s) return ns.Album.GradeOf(s, cat.mode) end, ns.Grades.DB().pieces, held), cat
end

-- ---------------------------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------------------------

local GOLD = ns.C.GOLD -- (the shared gold, ns.C in Core.lua, #29)
local ALTS_W, ALT_ROW_H = 220, 18 -- WHAT: The alts column's width and row height.
local BEST_X = ALTS_W + 20        -- WHAT: Where the best sets start, right of the alts.
local BEST_W, BEST_H = 270, 58    -- WHAT: One best-set panel. WHY: Two columns of three fit beside the alts.
local ICON = 40

-- WHAT: The tunable maximum alts listed before "and N more". WHY: The column fits about 20 rows below its heading.
local MAX_ALTS = 20

-- WHAT: Fills the chat box with the card's line (not sent), or prints it when no chat box can be opened.
-- WHY:  PRD story 9. The player reads and sends it themselves. ChatFrameUtil.OpenChat is the 12.x name;
--       ChatFrame_OpenChat the older one (ATT uses the same pair).
local function ShareInChat(line)
	local open = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
	if open then open(line) else ns.Print(line) end
end

-- WHAT: The shared 1-pixel border (Core.lua). WHY: Same plain border as the Album's tiles (#21).
local Border = ns.UI.Border

-- WHAT: One best-set panel: icon, name and "Silver · 72", in the edition's colour; a click opens the set page.
-- WHY:  The best sets are the card's showpiece; the click leads to the set worn, like an Album tile.
local function NewBest(parent, i)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(BEST_W, BEST_H)
	local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
	b:SetPoint("TOPLEFT", BEST_X + col * (BEST_W + 10), -118 - row * (BEST_H + 10))
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints()
	b.bg:SetColorTexture(0.2, 0.15, 0.05, 0.95)
	b.edges = Border(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(ICON, ICON)
	b.icon:SetPoint("LEFT", 9, 0)
	-- WHAT: Trim the icon's built-in rim. WHY: Same look as the Album's slots.
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	b.name:SetPoint("TOPLEFT", ICON + 18, -10)
	b.name:SetPoint("RIGHT", -8, 0)
	b.name:SetJustifyH("LEFT")
	b.name:SetWordWrap(false)
	b.grade = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.grade:SetPoint("BOTTOMLEFT", ICON + 18, 12)
	b:SetScript("OnClick", function(self) if self.set and ns.ShowSet then ns.ShowSet(self.set.key) end end)
	return b
end

-- WHAT: Fills one best-set panel from an entry of Card.Best.
-- WHY:  The edition colours are the Album's, so a set looks the same on the card as on its Album tile.
local function FillBest(b, e)
	local c = (ns.Album and ns.Album.EDITION_COLOURS[e.edition]) or GOLD
	b.set = e.set
	local main = ns.Album and ns.Album.MainPiece(e.set)
	b.icon:SetTexture(ns.Album and ns.Album.ItemIcon(main and main.id))
	b.name:SetText(e.set.name)
	b.name:SetTextColor(c[1], c[2], c[3])
	b.grade:SetText(e.edition .. DOT .. e.grade .. (e.mw > 0 and (DOT .. e.mw .. " Masterwork") or ""))
	ns.UI.Paint(b.edges, c)
	b:Show()
end

-- WHAT: Builds the page's widgets (once): header, share button, alts column, best-set panels and a message line.
-- WHY:  Everything is made once and only refilled by Refresh, like the other pages, so opening the card is cheap.
local function Build(frame)
	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	frame.title:SetPoint("TOPLEFT", 6, -6)
	frame.score = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.score:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -6)
	frame.stats = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	frame.stats:SetPoint("TOPLEFT", frame.score, "BOTTOMLEFT", 0, -4)
	-- WHAT: The realm records held, right-aligned under the share button. WHY: PRD story 5; the left side is full.
	frame.records = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.records:SetPoint("TOPRIGHT", -6, -40)
	frame.records:SetWidth(400)
	frame.records:SetJustifyH("RIGHT")
	-- WHAT: The records line never wraps. WHY: A second line lay on top of the streak line (#51); Records.HeldText
	--       already cuts the names to fit, this keeps one line even for one very long set name.
	frame.records:SetWordWrap(false)
	-- WHAT: The daily streak and today's goals under the records line (#13). WHY: PRD stories 7, 44, 45.
	frame.streak = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.streak:SetPoint("TOPRIGHT", -6, -56)
	frame.streak:SetWidth(400)
	frame.streak:SetJustifyH("RIGHT")
	frame.today = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.today:SetPoint("TOPRIGHT", -6, -72)
	frame.today:SetWidth(480)
	frame.today:SetJustifyH("RIGHT")
	-- WHAT: Redraws the two calendar lines every TODAY_TICK seconds while the page shows.
	-- WHY:  The hot zone's time left counts down and the hot zone changes every two hours; OnUpdate runs only while
	--       the page is shown, and only these two lines are redrawn, not the whole card.
	--       (ns.Every, shared with the Here page and the Community tab, #32; read each time so it can be changed.)
	ns.Every(frame, function() return Card.TODAY_TICK end, function(self) Card.FillToday(self) end)
	frame.share = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.share:SetSize(130, 24)
	frame.share:SetPoint("TOPRIGHT", -6, -6)
	frame.share:SetText("Share in chat")
	frame.share:SetScript("OnClick", function() if frame.line then ShareInChat(frame.line) end end)
	frame.altsHead = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.altsHead:SetPoint("TOPLEFT", 6, -94)
	frame.alts = {}
	for i = 1, MAX_ALTS + 1 do
		local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		fs:SetPoint("TOPLEFT", 10, -114 - (i - 1) * ALT_ROW_H)
		fs:SetWidth(ALTS_W - 10)
		fs:SetJustifyH("LEFT")
		frame.alts[i] = fs
	end
	frame.bestHead = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.bestHead:SetPoint("TOPLEFT", BEST_X, -94)
	frame.bestHead:SetText("Best sets")
	frame.best = {}
	for i = 1, Card.TABLE.best do frame.best[i] = NewBest(frame, i) end
	-- WHAT: The line shown when there are no best sets or no set data. WHY: An empty area must say why.
	frame.message = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.message:SetPoint("TOPLEFT", BEST_X, -118)
	frame.message:SetWidth(BEST_W * 2 + 10)
	frame.message:SetJustifyH("LEFT")
end

-- WHAT: The alts column: heading "Alts (7)" and one "Name  60" line each, in class colour, then "and N more".
-- WHY:  PRD story 8: the card reflects the whole account. The names come from GAH, as on the Roster.
local function FillAlts(frame)
	local alts, found = ns.GahBridge.Alts()
	frame.altsHead:SetText(found and ("Alts (" .. #alts .. ")") or "Alts")
	for i, fs in ipairs(frame.alts) do
		local a = alts[i]
		if not found and i == 1 then
			fs:SetText("Global Alt Helper hasn't saved any characters yet.")
		elseif i > MAX_ALTS and a then
			fs:SetText("and " .. (#alts - MAX_ALTS) .. " more (see Roster)")
		elseif a then
			local name = ns.ClassName(a.name, a.classColor)
			fs:SetText(name .. "  |cffbbbbbb" .. (a.level or 0) .. "|r")
		else
			fs:SetText("")
		end
	end
end

Card.TODAY_TICK = 30 -- WHAT: Seconds between redraws of the calendar lines. WHY: Time left is shown in minutes.

-- WHAT: Fills the streak line (with the season standing) and today's line. Without Calendar.lua the first holds only
--       the season. WHY: Shown even before the set list is ready: the streak and today's goals don't need it.
function Card.FillToday(frame)
	local cal = ns.Calendar
	-- WHAT: The season standing (#15), after the streak when there is one. WHY: PRD story 6; the line has room for it.
	local season = ns.Season and ns.Season.CardLine()
	if not cal then
		-- WHAT: Only the season, and no Commission line. WHY: The season doesn't need Calendar.lua.
		frame.streak:SetText(season or "")
		frame.today:SetText("")
		return
	end
	local a, st = cal.Today(), cal.DB()
	frame.streak:SetText(cal.StreakText(st, a.day) .. (season and (DOT .. season) or ""))
	frame.today:SetText(cal.CardLine(a, st))
end

-- WHAT: Fills the card from the current set list and saved grades. WHY: Called each time the page is shown, so the
--       card is never stale; Album.Data re-checks owned pieces with ATT, as the Album does.
local function Refresh(frame)
	FillAlts(frame)
	Card.FillToday(frame)
	local m, why = Card.Current()
	for _, b in ipairs(frame.best) do b:Hide() end
	if not m then
		frame.title:SetText("Collector's Card")
		frame.score:SetText(""); frame.stats:SetText(""); frame.records:SetText("")
		frame.message:SetText(why or "")
		frame.line = nil
		frame.share:Disable()
		return
	end
	local h = Card.Header(m)
	frame.title:SetText(h.title)
	frame.title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	frame.score:SetText(h.score)
	frame.stats:SetText(h.stats)
	frame.records:SetText(ns.Records and ns.Records.HeldText(m.held) or "")
	for i, e in ipairs(m.best) do FillBest(frame.best[i], e) end
	-- WHAT: Say why the area is empty. WHY: A new collector sees how to fill it instead of a blank space.
	frame.message:SetText(#m.best == 0 and "No finished sets yet. Finish a set in the Album and it shows here." or "")
	frame.line = Card.ChatLine(m.rank, m.score, m.summary, m.best)
	frame.share:Enable()
end

ns.RegisterPage({ id = "card", title = "Card", Build = Build, Refresh = Refresh })
