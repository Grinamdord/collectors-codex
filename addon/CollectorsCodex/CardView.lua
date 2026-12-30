-- Collector's Codex: viewing another Codex user's card (issue #11).
-- WHAT: A right-click "View card" on a confirmed Codex user asks for their card summary by addon whisper and shows
--       it on a page without a tab, with when it was last updated. A best set's pieces are asked for only when that
--       set is clicked. Viewed cards are saved, so a player who doesn't answer still shows their last card. This file
--       also answers other players' requests, unless the player has hidden their card.
-- WHY:  PRD stories 10, 11 and 52, on the community transport from #10. The owner's choices (2026-12-22): only
--       confirmed users get the menu line; set details show as a piece list on their card; saved copies are kept.
local _, ns = ...
local View = {}
ns.CardView = View

-- WHAT: `unpack` is global in WoW's Lua 5.1 and table.unpack in the tests' Lua 5.3. WHY: One name for both.
local unpack = unpack or table.unpack

View.WAIT = 10        -- WHAT: Seconds to wait for an answer. WHY: Two queues (1.5 s per message) plus a split card.
View.ANSWER_GAP = 10  -- WHAT: Seconds before the same request from the same player is answered again.
View.MAX_SAVED = 50   -- WHAT: The most saved cards. WHY: Saved data mustn't grow without end; the oldest goes first.
View.SET_ROWS = 12    -- WHAT: Piece rows on the page. WHY: A set has at most about 10 pieces with a look.
-- WHAT: The menus the "View card" line is added to. WHY: #2 found PLAYER (target portrait) and FRIEND (a name in
--       chat) work on Forever; PARTY, RAID_PLAYER and CHAT_ROSTER weren't opened there but use the same call.
View.MENUS = { "MENU_UNIT_PLAYER", "MENU_UNIT_FRIEND", "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER", "MENU_UNIT_CHAT_ROSTER" }

local DOT = ns.C.DOT -- WHAT: A middle dot between spaces (ns.C in Core.lua, #29). WHY: Same separator as the Card.

-- ---------------------------------------------------------------------------------------------
-- Saved data
-- ---------------------------------------------------------------------------------------------

-- WHAT: The player's own card settings: { hidden }. WHY: PRD story 52: the card can be hidden from others.
local function CardSettings()
	local db = ns.InitDB()
	db.card = db.card or {}
	return db.card
end

-- WHAT: Saved copies of viewed cards: key -> { name, card, at (when received), sets = { [setKey] = set } }.
-- WHY:  The other collectors met on this realm; in ns.RealmDB, so Retail keeps each realm's apart (#47).
local function Saved()
	local db = ns.RealmDB()
	db.cards = db.cards or {}
	return db.cards
end

-- WHAT: Whether the player's card is hidden from others.
function View.IsHidden() return CardSettings().hidden == true end

-- WHAT: Hides or shows the player's card to others; prints nothing.
-- WHY:  The one setter the Settings page and "/codex hidecard" share (PRD-002, ADR-020). Answer() reads the saved
--       value on every request, so the change applies to the next one without anything else to redraw.
function View.SetHidden(on) CardSettings().hidden = on and true or false end

-- WHAT: The hidden card as a Community switch on the Settings page (PRD-002 #37).
-- WHY:  CardView owns the value, so it registers its own row (ADR-020). Guarded: a namespace without Core's
--       settings list (an older test stand-in) still loads this file.
if ns.RegisterSetting then
	ns.RegisterSetting({
		key = "card.hidden", group = "Community", order = 2, kind = "toggle",
		label = "Hide my card from other players",
		help = "Codex users asking for your card are told it's hidden, and get nothing else.",
		get = View.IsHidden,
		set = View.SetHidden,
	})
end

-- WHAT: Keeps at most MAX_SAVED saved cards, dropping the oldest received.
function View.Prune(saved, max)
	local list = {}
	for key, e in pairs(saved) do list[#list + 1] = { key = key, at = e.at or 0 } end
	if #list <= max then return end
	table.sort(list, function(a, b) return a.at < b.at end)
	for i = 1, #list - max do saved[list[i].key] = nil end
end

-- ---------------------------------------------------------------------------------------------
-- Pure text (tested without the game)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The clock and the date formatter. WHY: GetTime/time/date in the game; the tests' Lua has os.date.
local function Now() return GetTime and GetTime() or 0 end
local function Clock() return time and time() or 0 end
local Date = date or (os and os.date)

-- WHAT: A date as "2026-12-20 14:05". WHY: Same layout as the rest of the Codex's dates.
function View.When(t) return (Date and t) and Date("%Y-%m-%d %H:%M", t) or "?" end

-- WHAT: The card's header lines: "Rank 5 · Curator", "451 points" and "16 sets finished: 9 Silver · 246 pieces
--       graded · 7 alts". WHY: Another player's rank table may differ, so their title and score are shown as sent.
function View.Header(c)
	local eds = ns.Card.EditionText(c.editions)
	local sets = c.finished == 1 and "1 set finished" or (c.finished .. " sets finished")
	local pieces = c.pieces == 1 and "1 piece graded" or (c.pieces .. " pieces graded")
	local alts = c.alts == 1 and "1 alt" or (c.alts .. " alts")
	return {
		title = "Rank " .. c.rank .. DOT .. c.title,
		score = c.score .. " points",
		stats = sets .. (eds ~= "" and (": " .. eds) or "") .. DOT .. pieces .. DOT .. alts,
	}
end

-- WHAT: The updated line: "Updated 2026-12-20 14:05", plus "· saved copy from <date>" when no live answer came.
-- WHY:  PRD story 11: the viewer knows how current the card is, and whether it's live.
function View.UpdatedText(c, saved, at)
	return "Updated " .. View.When(c.updated) .. (saved and (DOT .. "saved copy from " .. View.When(at)) or "")
end

-- WHAT: The line for a state with no card to show, or nil when the card is shown.
function View.StatusText(state)
	local who = state.name or "?"
	if state.status == "asking" then return "Asking " .. who .. " for their card..." end
	if state.status == "hidden" then return who .. " keeps their card hidden." end
	if state.status == "none" then return who .. "'s Codex has no card yet (no set data)." end
	if state.status == "noanswer" then return "No answer from " .. who .. " (offline, busy, or community off)." end
	if state.status == "off" then return "Community is off, so cards can't be asked for. Turn it on with /codex community." end
	return nil
end

-- WHAT: A best set's button text: "Eps · Masterwork 96". WHY: Same wording as the card's own best sets.
function View.BestText(b) return b.name .. DOT .. b.edition .. " " .. b.grade end

-- WHAT: A piece's grade text from another player's set: "82 Superb, Masterwork", "owned, not graded" or "not owned".
function View.PieceText(p)
	if p.g then return ns.Grades.Text({ g = p.g, mw = p.mw }) end
	return p.owned and "owned, not graded" or "not owned"
end

-- WHAT: The line above the piece list for the set state. WHY: Says what's happening while the set is asked for.
function View.SetStatusText(state)
	if state.setStatus == "loading" then return "Loading set..." end
	if state.setStatus == "missing" then return "That set isn't on their card any more." end
	if state.setStatus == "noanswer" then return "No answer for that set." end
	if state.set then return state.set.name .. (state.setSaved and (DOT .. "saved copy") or "") end
	return "Click a set to see its pieces."
end

-- WHAT: The name a right-click menu is about: the unit's full name, or the name it was opened on.
-- WHY:  #2: a target portrait gives `unit`, a chat name only `name`; GetUnitName(unit, true) gives both parts. On
--       Retail the realm always goes with the name (a chat name's is in `server`), so the menu never means another
--       player of the same name (#48).
function View.MenuName(context)
	if type(context) ~= "table" then return nil end
	if context.unit and GetUnitName then
		local n = GetUnitName(context.unit, true)
		if type(n) == "string" and not (issecretvalue and issecretvalue(n)) then return ns.Comms.Qualify(n) end
	end
	return ns.Comms.Qualify(context.name, context.server)
end

-- ---------------------------------------------------------------------------------------------
-- Asking and answering
-- ---------------------------------------------------------------------------------------------

-- WHAT: The card on screen: { name, key, status, card, saved, at, setKey, set, setStatus, setSaved }.
View.state = nil
local lastAnswer = {} -- WHAT: "asker:what:key" -> when last answered. WHY: Repeated clicks get one answer.

-- WHAT: Redraws the viewer if it's the page on screen.
local function Redraw()
	if ns.CurrentPage and ns.CurrentPage() == "viewcard" and ns.RefreshOpenPage then ns.RefreshOpenPage() end
end

-- WHAT: Sends the answer to one request; while the sets are being built, waits for them. `id` names the request.
-- WHY:  A hidden card answers "X:hidden" and nothing else (PRD story 52); without set data, "X:none". Answering "none"
--       during a build would tell the asker there's no card when there is one (#45).
local function SendAnswer(sender, what, setKey, id)
	local Comms = ns.Comms
	if View.IsHidden() then Comms.Send(sender, "X", "hidden"); return end
	local m, cat = ns.Card.Current()
	if not m then
		if ns.Album.WhenReady("card request " .. id, function() SendAnswer(sender, what, setKey, id) end) then return end
		Comms.Send(sender, "X", "none")
		return
	end
	local records = ns.Grades.DB().pieces
	if what == "card" then
		local alts = ns.GahBridge.Alts()
		local updated = ns.Card.Updated(records, ns.InitDB().created)
		Comms.Send(sender, "C", unpack(ns.Card.SummaryFields(m, updated, #alts)))
	else
		local s = ns.SetPage.Find(cat, setKey)
		if not s then Comms.Send(sender, "S", setKey or "", ""); return end
		local owned = function(p) return ns.SetCatalogue.IsCollected(p, cat.mode) end
		Comms.Send(sender, "S", unpack(ns.Card.SetFields(s, records, owned)))
	end
end

-- WHAT: Answers one request ("Q:card" or "Q:set:<key>") from another player, at most once per ANSWER_GAP.
function View.Answer(sender, fields, key)
	local what, setKey = fields[1], fields[2]
	if what ~= "card" and what ~= "set" then return end
	local id = key .. ":" .. what .. ":" .. tostring(setKey)
	local now = Now()
	if lastAnswer[id] and now - lastAnswer[id] < View.ANSWER_GAP then return end
	lastAnswer[id] = now
	SendAnswer(sender, what, setKey, id)
end

-- WHAT: Takes a card answer from the player being viewed; saves it. WHY: Answers from anyone else are ignored.
function View.OnCard(sender, fields, key)
	local st = View.state
	if not st or st.key ~= key then return end
	local card = ns.Card.ParseSummary(fields)
	if not card then return end
	st.status, st.card, st.saved, st.at = "card", card, false, Clock()
	local saved = Saved()
	local old = saved[key]
	saved[key] = { name = sender, card = card, at = st.at, sets = old and old.sets or {} }
	View.Prune(saved, View.MAX_SAVED)
	Redraw()
end

-- WHAT: Takes "X:hidden" or "X:none". WHY: A hidden card also drops the saved copy: the player chose not to share.
function View.OnRefusal(sender, fields, key)
	local st = View.state
	if not st or st.key ~= key then return end
	if fields[1] == "hidden" then
		st.status, st.card = "hidden", nil
		Saved()[key] = nil
	elseif fields[1] == "none" then
		if st.status == "asking" then st.status = "none" end
		if st.setStatus == "loading" then st.setStatus = "noanswer" end
	end
	Redraw()
end

-- WHAT: Takes a set answer for the set being opened; saves it with the card.
function View.OnSet(sender, fields, key)
	local st = View.state
	if not st or st.key ~= key then return end
	local set = ns.Card.ParseSet(fields)
	if not set or set.key ~= st.setKey then return end
	if set.name == "" then st.setStatus, st.set = "missing", nil; Redraw(); return end
	st.set, st.setStatus, st.setSaved = set, "shown", false
	local e = Saved()[key]
	if e then e.sets = e.sets or {}; e.sets[set.key] = set end
	Redraw()
end

-- WHAT: Opens the viewer on one player and asks for their card; after WAIT seconds without an answer shows the
--       saved copy, or "no answer". WHY: PRD story 10. A player offline or in an instance can't answer.
function View.Open(name)
	local Comms = ns.Comms
	local user = Comms and Comms.UserFor(name)
	-- WHAT: The user's name, else the typed one in full. WHY: On Retail an answer comes from "Name-Realm" (#48).
	local full = user and user.name or (Comms and Comms.Qualify(name)) or name
	local st = { name = full, key = full:lower(), status = "asking" }
	View.state = st
	-- WHAT: Remember the page the viewer was opened from. WHY: Its back button returns there.
	local id, title
	if ns.CurrentPage then id, title = ns.CurrentPage() end
	if id and id ~= "viewcard" then View.back = { id = id, title = title } end
	if not Comms or not Comms.IsOn() then
		st.status = "off"
	elseif Comms.Send(full, "Q", "card") then
		C_Timer.After(View.WAIT, function()
			if View.state ~= st or st.status ~= "asking" then return end
			View.UseSavedCard(st)
			Redraw()
		end)
	else
		-- WHAT: The request couldn't be queued (queue full). WHY: The saved copy is still worth showing.
		View.UseSavedCard(st)
	end
	if ns.OpenPage then ns.OpenPage("viewcard") end
end

-- WHAT: Shows the saved copy of the card being viewed, or "no answer" when there is none.
function View.UseSavedCard(st)
	local saved = Saved()[st.key]
	if saved then st.status, st.card, st.saved, st.at = "card", saved.card, true, saved.at
	else st.status = "noanswer" end
end

-- WHAT: Asks for one best set's pieces; after WAIT seconds without an answer shows the saved copy, if any.
-- WHY:  PRD-001: full set details are sent only when a set is opened.
function View.OpenSet(setKey)
	local st = View.state
	if not st or not st.card then return end
	st.setKey, st.set, st.setStatus, st.setSaved = setKey, nil, "loading", false
	if not st.saved and ns.Comms.Send(st.name, "Q", "set", setKey) then
		C_Timer.After(View.WAIT, function()
			if View.state ~= st or st.setKey ~= setKey or st.setStatus ~= "loading" then return end
			View.UseSavedSet(st)
			Redraw()
		end)
	else
		-- WHAT: A saved copy's sets come from the save. WHY: The player didn't answer for the card either.
		View.UseSavedSet(st)
	end
	Redraw()
end

-- WHAT: Shows the saved copy of the open set, or "no answer" when there is none.
function View.UseSavedSet(st)
	local e = Saved()[st.key]
	local set = e and e.sets and e.sets[st.setKey]
	if set then st.set, st.setStatus, st.setSaved = set, "shown", true else st.setStatus = "noanswer" end
end

-- WHAT: Adds "View card" to a right-click menu when it's about a confirmed Codex user.
-- WHY:  The owner's choice: no line on other players' menus, where it could only fail.
function View.AddMenuLine(owner, root, context)
	if not ns.Comms or not ns.Comms.IsOn() then return end
	local user = ns.Comms.UserFor(View.MenuName(context))
	if not user then return end
	root:CreateDivider()
	root:CreateButton("View card", function() View.Open(user.name) end)
end

-- WHAT: The message handlers. WHY: Registered when the file loads; Comms.lua loads first.
if ns.Comms then
	ns.Comms.Handle("Q", View.Answer)
	ns.Comms.Handle("C", View.OnCard)
	ns.Comms.Handle("X", View.OnRefusal)
	ns.Comms.Handle("S", View.OnSet)
end

-- WHAT: The menu hooks, each in pcall. WHY: Menu.ModifyMenu is the 12.x way (#2); the old UnitPopup dropdowns taint,
--       and an error here must never break the game's own menu.
if Menu and Menu.ModifyMenu then
	for _, tag in ipairs(View.MENUS) do
		Menu.ModifyMenu(tag, function(owner, root, context) pcall(View.AddMenuLine, owner, root, context) end)
	end
end

-- ---------------------------------------------------------------------------------------------
-- The page
-- ---------------------------------------------------------------------------------------------

local GOLD = ns.C.GOLD -- (the shared gold, ns.C in Core.lua, #29)
local BEST_W, ROW_H, SET_X = 300, 24, 330

-- WHAT: An item's name, or "Item 12345" until the game has loaded it. WHY: Item data loads in the background.
local function ItemName(id)
	local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id))
	return name or ("Item " .. id)
end

-- WHAT: One piece row: icon, name and grade; hovering shows the item's tooltip.
local function NewPieceRow(frame, i)
	local r = CreateFrame("Button", nil, frame)
	r:SetSize(440, ROW_H)
	r:SetPoint("TOPLEFT", SET_X, -150 - (i - 1) * (ROW_H + 2))
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(ROW_H - 2, ROW_H - 2)
	r.icon:SetPoint("LEFT", 0, 0)
	r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	r.name:SetPoint("LEFT", ROW_H + 4, 0)
	r.name:SetWidth(230)
	r.name:SetJustifyH("LEFT")
	r.name:SetWordWrap(false)
	r.grade = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	r.grade:SetPoint("LEFT", ROW_H + 240, 0)
	r:SetScript("OnEnter", function(self)
		if not self.id or not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(self.id)
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	return r
end

-- WHAT: Builds the page's widgets once: back button, header lines, message line, best-set buttons, set pieces.
local function Build(frame)
	frame.back = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	frame.back:SetSize(100, 22)
	frame.back:SetPoint("TOPLEFT", 0, 0)
	frame.back:SetScript("OnClick", function() ns.ShowPage((View.back and View.back.id) or "card") end)
	frame.who = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.who:SetPoint("TOPLEFT", 112, -2)
	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	frame.title:SetPoint("TOPLEFT", 6, -34)
	frame.score = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.score:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -6)
	frame.stats = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	frame.stats:SetPoint("TOPLEFT", frame.score, "BOTTOMLEFT", 0, -4)
	frame.updated = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.updated:SetPoint("TOPLEFT", frame.stats, "BOTTOMLEFT", 0, -4)
	-- WHAT: The line shown instead of a card ("Asking...", "No answer..."). WHY: Says what is happening while waiting.
	frame.message = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.message:SetPoint("TOPLEFT", 6, -40)
	frame.message:SetWidth(760)
	frame.message:SetJustifyH("LEFT")
	frame.bestHead = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.bestHead:SetPoint("TOPLEFT", 6, -126)
	frame.bestHead:SetText("Best sets")
	frame.best = {}
	for i = 1, ns.Card.TABLE.best do
		local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		b:SetSize(BEST_W, ROW_H)
		b:SetPoint("TOPLEFT", 6, -150 - (i - 1) * (ROW_H + 4))
		b:SetScript("OnClick", function(self) if self.key then View.OpenSet(self.key) end end)
		frame.best[i] = b
	end
	frame.setHead = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	frame.setHead:SetPoint("TOPLEFT", SET_X, -126)
	frame.pieces = {}
	for i = 1, View.SET_ROWS do frame.pieces[i] = NewPieceRow(frame, i) end
end

-- WHAT: Fills the piece rows from the open set. WHY: Rows past the set's pieces are hidden.
local function FillPieces(frame, st)
	local pieces = st.set and st.setStatus == "shown" and st.set.pieces or {}
	for i, r in ipairs(frame.pieces) do
		local p = pieces[i]
		if p then
			r.id = p.id
			r.icon:SetTexture(ns.Album and ns.Album.ItemIcon(p.id))
			r.name:SetText(ItemName(p.id))
			r.grade:SetText(View.PieceText(p))
			if p.owned then r.name:SetTextColor(1, 1, 1) else r.name:SetTextColor(0.5, 0.5, 0.5) end
			r:Show()
		else
			r.id = nil
			r:Hide()
		end
	end
end

-- WHAT: Fills the page from View.state. WHY: Called on show and whenever an answer or a timeout changes the state.
local function Refresh(frame)
	local st = View.state or { status = "noanswer", name = "?" }
	frame.back:SetText("< " .. ((View.back and View.back.title) or "Card"))
	frame.who:SetText(st.name .. "'s card")
	local msg = View.StatusText(st)
	local c = not msg and st.card or nil
	frame.message:SetText(msg or "")
	local h = c and View.Header(c) or {}
	frame.title:SetText(h.title or "")
	frame.title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	frame.score:SetText(h.score or "")
	frame.stats:SetText(h.stats or "")
	frame.updated:SetText(c and View.UpdatedText(c, st.saved, st.at) or "")
	frame.bestHead:SetShown(c ~= nil)
	for i, b in ipairs(frame.best) do
		local e = c and c.best[i]
		if e then b.key = e.key; b:SetText(View.BestText(e)); b:Show() else b.key = nil; b:Hide() end
	end
	if c and #c.best == 0 then frame.bestHead:SetText("Best sets: none finished yet") else frame.bestHead:SetText("Best sets") end
	frame.setHead:SetText(c and View.SetStatusText(st) or "")
	FillPieces(frame, c and st or {})
end

ns.RegisterPage({ id = "viewcard", title = "Card", noTab = true, Build = Build, Refresh = Refresh })
