-- Collector's Codex: the set-progress popup.
-- WHAT: When the game says a look was learned, compares every set's owned count with the last snapshot and shows a
--       small panel with each set that moved: its icon, name and a bar filling from the old share to the new one.
--       A finished set gets a gold "Set complete!" heading and a chat line. Clicking the panel opens the first set's
--       page. The panel stays until closed with its X (or the click); more looks while it is open are added to it.
-- WHY:  Issue #19: learning a set piece should feel like progress. No sound (ATT plays its own when a look is
--       learned; a second one would compete). Comparing counts, rather than translating the event's source number to
--       an item, means whatever ATT and the game now count is what shows, and it matches the Album.
local _, ns = ...
local Toast = {}
ns.Toast = Toast

local BATCH = 3        -- WHAT: Seconds to wait for more looks. WHY: A vendor spree becomes one panel, not ten.
local PRIME_DELAY = 8  -- WHAT: Seconds after login before the first snapshot. WHY: Lets ATT and the game finish loading.
local MAX_ROWS = 4     -- WHAT: Set rows in one panel; the rest are "+N more sets". WHY: Keeps the panel small.
-- WHAT: Seconds for a bar to fill.
-- WHY:  The panel no longer fades on its own (owner, 2026-12-21: it went too fast to read which sets moved), so only
--       the fill is timed.
local FILL = 0.8
local GOLD = ns.C.GOLD -- (the shared gold, ns.C in Core.lua, #29)

-- ---------------------------------------------------------------------------------------------
-- Pure parts (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: Each set's owned count, by key, plus the counting mode and minimum size it was taken under.
-- WHY:  A later count is only comparable under the same mode and minimum; otherwise the numbers mean other things.
function Toast.Snapshot(cat)
	local counts = {}
	for _, s in ipairs(cat.sets) do counts[s.key] = s.collected end
	return { counts = counts, mode = cat.mode, minPieces = cat.minPieces }
end

-- WHAT: Sorts changes in place: finished sets first, then the most complete, then by name.
-- WHY:  A completion is the bigger news, so it leads; shared by Changes and Merge so both order the panel alike.
local function SortChanges(list)
	table.sort(list, function(a, b)
		if a.finished ~= b.finished then return a.finished end
		if a.to ~= b.to then return a.to > b.to end
		return a.set.name:lower() < b.set.name:lower()
	end)
	return list
end

-- WHAT: The sets whose owned count went up since `snap`, as { set, from, to, finished } (from/to are shares, 0 to 1).
--       Finished sets first, then the most complete, then by name. Nothing when the mode or minimum size changed.
-- WHY:  Only sets that existed in the snapshot are compared, so a rebuilt catalogue can't announce old pieces as new.
function Toast.Changes(snap, cat)
	local out = {}
	if not snap or snap.mode ~= cat.mode or snap.minPieces ~= cat.minPieces then return out end
	for _, s in ipairs(cat.sets) do
		local before = snap.counts[s.key]
		if before and s.collected > before and s.total > 0 then
			out[#out + 1] = { set = s, from = before / s.total, to = s.collected / s.total, finished = s.collected >= s.total }
		end
	end
	return SortChanges(out)
end

-- WHAT: The changes still on an open panel (`old`) joined with new ones: a set in both keeps its first "from" and
--       takes the new "to"; the rest are added. Sorted as Changes sorts.
-- WHY:  The panel stays until closed (owner, 2026-12-21), so a second batch of looks must not replace sets not read
--       yet; a set that moved twice shows its whole progress since the panel opened.
function Toast.Merge(old, new)
	local out, byKey = {}, {}
	for _, c in ipairs(old or {}) do
		local copy = { set = c.set, from = c.from, to = c.to, finished = c.finished }
		out[#out + 1] = copy
		byKey[c.set.key] = copy
	end
	for _, c in ipairs(new or {}) do
		local had = byKey[c.set.key]
		if had then had.set, had.to, had.finished = c.set, c.to, c.finished
		else out[#out + 1] = { set = c.set, from = c.from, to = c.to, finished = c.finished } end
	end
	return SortChanges(out)
end

-- WHAT: The panel's heading, its rows (at most MAX_ROWS) and how many sets didn't fit.
function Toast.Panel(changes)
	local anyDone = false
	for _, c in ipairs(changes) do if c.finished then anyDone = true end end
	local rows = {}
	for i = 1, math.min(MAX_ROWS, #changes) do rows[i] = changes[i] end
	return { heading = anyDone and "Set complete!" or "Set progress", complete = anyDone, rows = rows,
		more = #changes - #rows }
end

-- WHAT: The chat lines for finished sets. WHY: The panel is gone once closed; the chat line stays so a completion can be looked up.
function Toast.ChatLines(changes)
	local out = {}
	for _, c in ipairs(changes) do if c.finished then out[#out + 1] = "Set complete: " .. c.set.name end end
	return out
end

-- WHAT: The names on the cards that the finished sets among the changes give, in the panel's order: its own person's role,
--       or the set's name. Empty with the card messages off and where there is no card game (Retail).
-- WHY:  PRD-004 #56. Only changes since the last snapshot are asked about, so sets finished long ago are never announced.
function Toast.NewCards(changes)
	local out = {}
	if not ns.Cards or not ns.Cards.MessagesOn() then return out end
	for _, c in ipairs(changes) do
		if c.finished and #c.set.pieces >= ns.People.MIN_ITEMS then
			out[#out + 1] = { key = c.set.key, set = c.set, name = ns.Cards.Title({ set = c.set, person = ns.People.Of(c.set) }) }
		end
	end
	return out
end

-- ---------------------------------------------------------------------------------------------
-- The panel
-- ---------------------------------------------------------------------------------------------

local panel
local ROW_H, BAR_W = 24, 120

-- WHAT: The shared 1-pixel border (Core.lua). WHY: A plain border like the Album's tiles, one copy (#21).
local Border = ns.UI.Border

-- WHAT: Builds the panel once: dark box, heading, MAX_ROWS rows (icon, name, bar), the "+N more" line.
-- WHY:  A Button so a click can open the Album; not named, so it adds no global.
local function Build()
	panel = CreateFrame("Button", nil, UIParent)
	panel:SetSize(320, 40)
	panel:SetPoint("TOP", UIParent, "TOP", 0, -140)
	panel:SetFrameStrata("HIGH")
	panel:Hide()
	panel.bg = panel:CreateTexture(nil, "BACKGROUND")
	panel.bg:SetAllPoints()
	panel.edges = Border(panel)
	panel.heading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	panel.heading:SetPoint("TOPLEFT", 10, -8)
	panel.hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	panel.hint:SetPoint("TOPRIGHT", -30, -10)
	panel.hint:SetText("Click to open the set")
	-- WHAT: The X in the top corner: closes the panel and forgets its sets. WHY: Owner, 2026-12-21: the panel stays
	--       until the player has read it. The game's own close button, so it looks like every other X.
	local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	close:SetSize(24, 24)
	close:SetPoint("TOPRIGHT", 0, 0)
	close:SetScript("OnClick", function() Toast.Close() end)
	panel.close = close
	panel.rows = {}
	for i = 1, MAX_ROWS do
		local r = {}
		local y = -30 - (i - 1) * ROW_H
		r.icon = panel:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(18, 18)
		r.icon:SetPoint("TOPLEFT", 10, y)
		r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		r.name = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
		r.name:SetWidth(320 - 10 - 18 - 6 - BAR_W - 18)
		r.name:SetJustifyH("LEFT")
		r.name:SetWordWrap(false)
		r.track = panel:CreateTexture(nil, "ARTWORK")
		r.track:SetColorTexture(0.22, 0.21, 0.19, 1)
		r.track:SetSize(BAR_W, 8)
		r.track:SetPoint("TOPRIGHT", -10, y - 5)
		r.fill = panel:CreateTexture(nil, "OVERLAY")
		r.fill:SetHeight(8)
		r.fill:SetPoint("LEFT", r.track, "LEFT", 0, 0)
		panel.rows[i] = r
	end
	panel.more = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	panel.card = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	-- WHAT: Click: close the panel and open the page of the first set it shows (the Album if there is none).
	-- WHY:  Issue #20: the popup leads to the set it announced; the first row is a completed set when there is one.
	panel:SetScript("OnClick", function(self)
		local first = self.rows[1] and self.rows[1].change
		Toast.Close()
		if first and ns.ShowSet then ns.ShowSet(first.set.key)
		elseif ns.OpenPage then ns.OpenPage("album") end
	end)
	-- WHAT: Animates the bars from the old share to the new, then stops. WHY: The fill is the "progress" moment; the
	--       panel itself stays until closed.
	panel:SetScript("OnUpdate", function(self, elapsed)
		if self.t >= FILL then return end
		self.t = self.t + elapsed
		local k = math.min(1, self.t / FILL)
		for _, r in ipairs(self.rows) do
			if r.change then r.fill:SetWidth(math.max(1, BAR_W * (r.change.from + (r.change.to - r.change.from) * k))) end
		end
	end)
end

-- WHAT: The panel while it is on show, else nil. WHY: The card window (CardDrop.lua) opens beside it, not over it (#74).
function Toast.Shown() return panel and panel:IsShown() and panel or nil end

-- WHAT: Hides the panel and forgets the sets it showed. WHY: The next batch of looks then starts a fresh panel.
function Toast.Close()
	if panel then
		panel:Hide()
		panel.changes = nil
	end
end

-- WHAT: Fills the panel from the changes and shows it from the start (bars at their old share). While the panel is
--       open, the new changes are joined to the ones it already shows (Toast.Merge).
local function ShowPanel(changes)
	if not panel then Build() end
	if panel:IsShown() and panel.changes then changes = Toast.Merge(panel.changes, changes) end
	panel.changes = changes
	local p = Toast.Panel(changes)
	panel.heading:SetText(p.heading)
	-- WHAT: Gold box for a completion, dark otherwise.
	if p.complete then
		panel.bg:SetColorTexture(0.2, 0.15, 0.05, 0.95)
		ns.UI.Paint(panel.edges, GOLD)
	else
		panel.bg:SetColorTexture(0.08, 0.08, 0.08, 0.92)
		ns.UI.Paint(panel.edges, { 0.32, 0.30, 0.26 })
	end
	for i, r in ipairs(panel.rows) do
		local c = p.rows[i]
		r.change = c
		local shown = c ~= nil
		r.icon:SetShown(shown); r.name:SetShown(shown); r.track:SetShown(shown); r.fill:SetShown(shown)
		if c then
			local main = ns.Album.MainPiece(c.set)
			r.icon:SetTexture(ns.Album.ItemIcon(main and main.id))
			r.name:SetText(c.set.name)
			-- WHAT: Gold name and bar for a finished set, green bar otherwise (as on the Album's tiles).
			if c.finished then
				r.name:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
				r.fill:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
			else
				r.name:SetTextColor(0.95, 0.95, 0.95)
				r.fill:SetColorTexture(0.2, 0.75, 0.3, 1)
			end
			r.fill:SetWidth(math.max(1, BAR_W * c.from))
		end
	end
	local height = 30 + #p.rows * ROW_H + 4
	if p.more > 0 then
		panel.more:ClearAllPoints()
		panel.more:SetPoint("TOPLEFT", 34, -height + 2)
		panel.more:SetText("+" .. p.more .. (p.more == 1 and " more set" or " more sets"))
		panel.more:Show()
		height = height + 16
	else
		panel.more:Hide()
	end
	-- WHAT: The last line: the card a finished set gave, or how many. WHY: One line, however many sets were finished.
	local cards = Toast.NewCards(changes)
	panel.card:SetShown(#cards > 0)
	if #cards > 0 then
		panel.card:ClearAllPoints()
		panel.card:SetPoint("TOPLEFT", 10, -height)
		panel.card:SetText(#cards == 1 and "New card: " .. cards[1].name or #cards .. " new cards on the Cards tab")
		height = height + 18
	end
	panel:SetHeight(height)
	panel.t = 0
	panel:Show()
	-- WHAT: A card already on show moves aside. WHY: Both are in the middle of the screen (#74). Retail has no card window.
	if ns.CardDrop then ns.CardDrop.Place() end
end

-- ---------------------------------------------------------------------------------------------
-- Events: snapshot at login, batch the "look learned" events, wait out combat
-- ---------------------------------------------------------------------------------------------

local snapshot      -- WHAT: The last Toast.Snapshot. nil until the first one is taken.
local generation = 0 -- WHAT: Bumped per event. WHY: Only the last timer of a burst runs the check.
local told = {} -- WHAT: Sets whose card was announced, by key. WHY: A count that dips and returns must not announce it twice.
local afterCombat = {} -- WHAT: Work waiting for combat to end: "prime" and/or "check".

-- WHAT: True while in combat. WHY: The check re-reads thousands of pieces and the PRD says stay quiet in combat.
local InCombat = ns.InCombat -- (Core.lua; one combat check for every file, #30)

-- WHAT: Takes the first snapshot (catalogue built and re-checked, as when the Album opens).
local function Prime()
	if InCombat() then afterCombat.prime = true; return end
	local cat = ns.Album.Data()
	-- WHAT: Sets still being built: try again when they're ready (#45). WHY: Without a snapshot no progress can show.
	if not cat then ns.Album.WhenReady("popup snapshot", Prime); return end
	snapshot = Toast.Snapshot(cat)
end

-- WHAT: Re-checks owned pieces, shows the sets that moved, prints finished ones, and moves the snapshot on.
local function Check()
	if InCombat() then afterCombat.check = true; return end
	local cat = ns.Album.Data()
	if not cat then ns.Album.WhenReady("popup check", Check); return end
	-- WHAT: No snapshot yet (the first one failed): take one now; this burst can't be compared.
	if not snapshot then snapshot = Toast.Snapshot(cat); return end
	local changes = Toast.Changes(snapshot, cat)
	snapshot = Toast.Snapshot(cat)
	if #changes == 0 then return end
	for _, line in ipairs(Toast.ChatLines(changes)) do ns.Print(line) end
	ShowPanel(changes)
	for _, card in ipairs(Toast.NewCards(changes)) do
		if not told[card.key] then
			told[card.key] = true
			ns.Print("New card: " .. card.name .. ". It's on the Cards tab.")
			-- WHAT: The card itself, in its window (#74). WHY: After the panel, so the window knows to open beside it.
			if ns.CardDrop then ns.CardDrop.FromSet(card.set, cat.mode) end
		end
	end
end

-- WHAT: A sample popup from real sets: the most complete unfinished set shown finishing, and two more moving one
--       piece forward. Nothing is saved or counted. WHY: "/codex testpopup" lets the look be checked at any time.
function Toast.Preview()
	local cat, why = ns.Album.Data(true)
	if not cat then ns.Print(why); return end
	local list = {}
	for _, s in ipairs(cat.sets) do if s.total > 1 and s.collected < s.total then list[#list + 1] = s end end
	table.sort(list, function(a, b) return a.collected / a.total > b.collected / b.total end)
	local changes = {}
	for i = 1, math.min(3, #list) do
		local s = list[i]
		local to = i == 1 and 1 or (s.collected + 1) / s.total
		changes[i] = { set = s, from = s.collected / s.total, to = to, finished = to >= 1 }
	end
	if #changes == 0 then ns.Print("no unfinished sets to show."); return end
	-- WHAT: A fresh panel, not joined to an open one. WHY: The sample shouldn't mix with real progress.
	Toast.Close()
	ShowPanel(changes)
end

Toast._Check, Toast._Prime = Check, Prime -- WHAT: For the tests. WHY: The event flow is tested without the game's timer.

-- WHAT: One look learned: (re)start the batch timer. WHY: Looks learned within BATCH seconds share one panel.
local function OnLookLearned()
	generation = generation + 1
	local mine = generation
	C_Timer.After(BATCH, function() if mine == generation then Check() end end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
-- WHAT: The game's "appearance source learned" event (ATT listens to the same one on Forever).
events:RegisterEvent("TRANSMOG_COLLECTION_SOURCE_ADDED")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		C_Timer.After(PRIME_DELAY, Prime)
	elseif event == "TRANSMOG_COLLECTION_SOURCE_ADDED" then
		OnLookLearned()
	elseif event == "PLAYER_REGEN_ENABLED" then
		-- WHAT: Combat over: run what waited, snapshot first. WHY: A check needs a snapshot to compare with.
		if afterCombat.prime then afterCombat.prime = nil; Prime() end
		if afterCombat.check then afterCombat.check = nil; Check() end
	end
end)
