-- Collector's Codex: the hunt noticeboard and the Community tab (issue #14).
-- WHAT: A Codex user posts a short notice ("farming Hogger for gloves, join me") with the zone they're in; it is
--       whispered to every confirmed Codex user online and shows on their Community tab for an hour. Each player has
--       one notice (posting again replaces it) and can take it down. A newcomer's records sync also brings the
--       notices still up.
-- WHY:  PRD story 46. The owner's choices (2026-12-23): a Community tab with a text box, Post and Remove, plus
--       /codex post and /codex unpost; notices last 1 hour, one per player; late joiners get them with #12's sync.
local _, ns = ...

-- WHAT: Where the community doesn't run (Retail, for now), the tab is a single line saying so, and the file stops.
-- WHY:  PRD-003 #40, story 22: the tab stays where players expect it but doesn't pretend to work; ns.Community stays
--       unset, so Season.lua (which stops too) and /codex post have nothing to call.
if not ns.Game.Community() then
	ns.RegisterPage({ id = "community", title = "Community", Build = function(frame)
		frame.notYet = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		frame.notYet:SetPoint("TOP", 0, -60)
		frame.notYet:SetText("The community isn't on Retail yet. It comes in a later version of the Codex.")
	end, Refresh = function() end })
	return
end
local Community = {}
ns.Community = Community

-- WHAT: `unpack` is global in WoW's Lua 5.1 and table.unpack in the tests' Lua 5.3. WHY: One name for both.
local unpack = unpack or table.unpack
local DOT = ns.C.DOT -- WHAT: A middle dot between spaces (ns.C in Core.lua, #29). WHY: Same separator as other pages.

Community.TTL = 3600      -- WHAT: Seconds a notice stays up. WHY: The owner's choice: one hour.
Community.FUTURE = 300    -- WHAT: Seconds a received notice may be dated ahead. WHY: Clocks differ a little; more is forged.
Community.TEXT_MAX = 80   -- WHAT: Most characters in a notice's text. WHY: "A short text"; fits one line and one message.
Community.ZONE_MAX = 40   -- WHAT: Most characters in a zone name. WHY: The longest real zone names are under 30.
Community.SYNC_MAX = 20   -- WHAT: The most notices sent in one sync answer. WHY: Keeps the shared queue for records.
Community.ROWS = 10       -- WHAT: Notices shown on the page. WHY: Ten two-line rows fill the space under the text box.

-- ---------------------------------------------------------------------------------------------
-- Pure: cleaning, merging and expiry
-- ---------------------------------------------------------------------------------------------

-- WHAT: Text made safe and short (ns.SafeText in Core.lua): no "|", one line, trimmed, cut at `max`.
-- WHY:  Notices come from other players and are drawn on FontStrings; one rule for all received text (#22).
local Clean = ns.SafeText

-- WHAT: The board key of a poster's name (lower case). WHY: The same as Comms' keys, so a whisper's sender matches.
function Community.Key(name) return type(name) == "string" and name:lower() or nil end

-- WHAT: True when a notice is still up at `now`. WHY: One rule for showing, keeping and accepting notices.
function Community.Live(n, now) return n.at > now - Community.TTL end

-- WHAT: True when a received notice can be taken: a poster, a date, not expired and not dated too far ahead.
-- WHY:  The fields come from another player's client and may be old, broken or forged.
function Community.Valid(n, now)
	return type(n) == "table" and type(n.poster) == "string" and n.poster ~= "" and type(n.at) == "number"
		and Community.Live(n, now) and n.at <= now + Community.FUTURE
end

-- WHAT: Puts a notice on `board` = { notices = { [key] = notice }, removed = { [key] = time } }. Returns true when it
--       changed the board.
-- WHY:  One notice per poster: a newer one replaces the older, an older copy (relayed late) changes nothing, and a
--       notice from before its poster took theirs down can't come back.
function Community.Merge(board, n)
	local key = Community.Key(n.poster)
	if board.removed[key] and board.removed[key] >= n.at then return false end
	local old = board.notices[key]
	if old and old.at >= n.at then return false end
	board.notices[key] = n
	return true
end

-- WHAT: Takes a poster's notice down as of time `at` and remembers that. Returns true when a notice was removed.
-- WHY:  The mark stops a copy of the old notice, still being relayed by others, from putting it back.
function Community.Remove(board, key, at)
	if not board.removed[key] or board.removed[key] < at then board.removed[key] = at end
	local old = board.notices[key]
	if old and old.at <= at then
		board.notices[key] = nil
		return true
	end
	return false
end

-- WHAT: Drops expired notices and removal marks older than a notice can live. WHY: The saved board stays small.
function Community.Prune(board, now)
	for key, n in pairs(board.notices) do if not Community.Live(n, now) then board.notices[key] = nil end end
	for key, at in pairs(board.removed) do if at <= now - Community.TTL then board.removed[key] = nil end end
end

-- WHAT: The notices up at `now`, newest first. WHY: The page and the sync answer both list them this way.
function Community.List(board, now)
	local list = {}
	for _, n in pairs(board.notices) do if Community.Live(n, now) then list[#list + 1] = n end end
	table.sort(list, function(a, b) if a.at ~= b.at then return a.at > b.at end return a.poster < b.poster end)
	return list
end

-- WHAT: A notice as message fields: poster, date, zone, text. WHY: One "N" message each, well under 255 bytes.
function Community.Fields(n) return { n.poster, n.at, n.zone, n.text } end

-- WHAT: A notice from received fields, its texts cleaned; nil when the poster or date is missing.
-- WHY:  Received text is shown on the page, so it is made safe before it is kept.
function Community.FromFields(f)
	local poster, at = Clean(f and f[1], 64), tonumber(f and f[2])
	if poster == "" or not at then return nil end
	local zone = Clean(f[3], Community.ZONE_MAX)
	return { poster = poster, at = math.floor(at), zone = zone ~= "" and zone or "Somewhere",
		text = Clean(f[4], Community.TEXT_MAX) }
end

-- WHAT: "just now", "12m ago" or "1h 5m ago". WHY: When a notice was posted, as PRD-001's "who posted and when".
function Community.AgeText(sec)
	local m = math.floor(math.max(0, sec) / 60)
	if m < 1 then return "just now" end
	if m < 60 then return m .. "m ago" end
	return math.floor(m / 60) .. "h " .. (m % 60) .. "m ago"
end

-- WHAT: "48m left" (rounded up, so the last minute says "1m left"). WHY: How long until the notice drops off.
function Community.LeftText(sec) return math.max(1, math.ceil(sec / 60)) .. "m left" end

-- WHAT: A notice's two lines: "Westfall: farming Hogger for gloves, join me" and "by <name> · 12m ago · 48m left".
-- WHY:  Where and what first, who and when underneath.
function Community.RowText(n, now)
	local head = n.zone .. ": " .. (n.text ~= "" and n.text or "(no text)")
	local sub = "by " .. n.poster .. DOT .. Community.AgeText(now - n.at) .. DOT .. Community.LeftText(n.at + Community.TTL - now)
	return head, sub
end

-- WHAT: The page's count line: "3 notices up · yours: 42m left", or how to start when the board is empty.
-- WHY:  Says at a glance whether anyone is hunting and whether your own notice is still up.
function Community.HeaderText(list, mine, now)
	local text = #list == 0 and "No notices up. Post what you're hunting and where, and other Codex users online see it for an hour."
		or (#list .. (#list == 1 and " notice up" or " notices up"))
	if mine then text = text .. DOT .. "yours: " .. Community.LeftText(mine.at + Community.TTL - now) end
	return text
end

-- ---------------------------------------------------------------------------------------------
-- The game: saved board, posting, removing, messages
-- ---------------------------------------------------------------------------------------------

-- WHAT: Server time in seconds. WHY: The same on every client (a computer's own clock may be minutes off), so ages
--       and expiry agree between players. One clock for every page (ns.ServerNow, #30).
Community.Now = ns.ServerNow

-- WHAT: The saved board, made on first use and pruned. WHY: Kept across /reload; notices expire on their own.
--       In ns.RealmDB, so Retail keeps each realm's hunts apart (#47).
function Community.DB()
	local db = ns.RealmDB()
	db.board = db.board or {}
	db.board.notices = db.board.notices or {}
	db.board.removed = db.board.removed or {}
	Community.Prune(db.board, Community.Now())
	return db.board
end

-- WHAT: This player's own notice while it's up, or nil.
function Community.Mine()
	local me = Community.Key(ns.Comms and ns.Comms.Self())
	local n = me and Community.DB().notices[me]
	return n and Community.Live(n, Community.Now()) and n or nil
end

-- WHAT: Redraws the open page. WHY: A notice arriving or going shows at once.
local function Redraw() if ns.RefreshOpenPage then ns.RefreshOpenPage() end end

-- WHAT: Sends to every other Codex user; returns how many it reached and how many there are (Comms.SendAll).
-- WHY:  A notice is for everyone online; the count says how far it got (#23).
local function SendAll(kind, fields)
	if not ns.Comms then return 0, 0 end
	return ns.Comms.SendAll(kind, fields)
end

-- WHAT: The words for how far a notice went: "sent to 12 of 15 Codex users online", or why it went nowhere.
local function ReachText(sent, total)
	local C = ns.Comms
	if not C or not C.IsOn() then return "on your board only: community is off (/codex community turns it on)." end
	if total == 0 then return "on your board; no other Codex user is online right now." end
	local text = "sent to " .. sent .. " of " .. total .. " Codex " .. (total == 1 and "user" or "users") .. " online"
	if sent < total then text = text .. " (the message queue is full; try again in a minute)" end
	return text .. "."
end

-- WHAT: Posts this player's notice with a zone and a text. Returns true and a line saying where it went, or false and
--       why it wasn't posted.
-- WHY:  Story 46. Posting again replaces the old notice (one per player); the own board takes it at once.
function Community.Post(text, zone)
	local clean = Clean(text, Community.TEXT_MAX)
	if clean == "" then return false, "write what you're hunting first, e.g. /codex post farming Hogger for gloves." end
	local me = ns.Comms and ns.Comms.Self()
	if not me then return false, "your name isn't known yet; try again in a moment." end
	local z = Clean(zone, Community.ZONE_MAX)
	local board = Community.DB()
	local poster = Clean(me, 64)
	local key = Community.Key(poster)
	local old = board.notices[key]
	-- WHAT: Dated after this player's last notice and last removal, even within the same second.
	-- WHY:  Other boards keep the newer notice and honour removals up to their date; an equal date would be ignored.
	local at = math.max(Community.Now(), (old and old.at or 0) + 1, (board.removed[key] or 0) + 1)
	local n = { poster = poster, at = at, zone = z ~= "" and z or "Somewhere", text = clean }
	-- WHAT: A new post clears this player's own removal mark. WHY: Taking a notice down mustn't block the next one.
	board.removed[key] = nil
	board.notices[key] = n
	Redraw()
	return true, "notice posted (" .. n.zone .. ": " .. clean .. "), " .. ReachText(SendAll("N", Community.Fields(n)))
end

-- WHAT: Takes this player's notice down and tells the others. Returns true and a line, or false when there is none.
-- WHY:  Story 46: a poster removes their notice once they're done, rather than leaving it up for the hour.
function Community.Unpost()
	local mine = Community.Mine()
	if not mine then return false, "you have no notice up." end
	local at = math.max(Community.Now(), mine.at)
	Community.Remove(Community.DB(), Community.Key(mine.poster), at)
	Redraw()
	return true, "notice taken down, " .. ReachText(SendAll("D", { at }))
end

-- WHAT: Takes a notice from another player ("N"): checks it, puts it on the board, and redraws when it changed.
-- WHY:  Both a fresh post and a sync answer use this message, so a relayed notice is checked the same way.
function Community.OnNotice(_, fields)
	local n = Community.FromFields(fields)
	if not n or not Community.Valid(n, Community.Now()) then return end
	if Community.Merge(Community.DB(), n) then Redraw() end
end

-- WHAT: Takes a removal ("D") and applies it to the sender's own notice only.
-- WHY:  The game names a whisper's sender, so only the poster can take their notice down; nobody can remove anyone
--       else's. A removal dated further ahead than a notice may be is limited to that, so it can't block later posts
--       for long, while one dated a little ahead (the poster's last notice was) still takes the notice down.
function Community.OnRemove(_, fields, key)
	local now = Community.Now()
	local at = math.min(tonumber(fields and fields[1]) or now, now + Community.FUTURE)
	if Community.Remove(Community.DB(), key, at) then Redraw() end
end

-- WHAT: Adds the notices still up to a sync answer: up to SYNC_MAX "N" messages to the player who asked.
-- WHY:  The owner's choice: a newcomer's one records sync also brings the board, so it isn't empty at every login.
function Community.OnSync(sender)
	if not ns.Comms then return end
	local list = Community.List(Community.DB(), Community.Now())
	for i = 1, math.min(#list, Community.SYNC_MAX) do
		if not ns.Comms.Send(sender, "N", unpack(Community.Fields(list[i]))) then return end
	end
end

-- WHAT: Registers the messages and the sync hook. WHY: Comms.lua and Records.lua load first.
if ns.Comms then
	ns.Comms.Handle("N", Community.OnNotice)
	ns.Comms.Handle("D", Community.OnRemove)
end
if ns.Records and ns.Records.OnSync then ns.Records.OnSync(Community.OnSync) end

-- ---------------------------------------------------------------------------------------------
-- The Community tab
-- ---------------------------------------------------------------------------------------------

local ROW_H = 34          -- WHAT: Height of one notice. WHY: Two lines: what and where, then who and when.
local LIST_TOP = 130      -- WHAT: Where the notices start. WHY: Below the text box and the result line.
local TICK = 30           -- WHAT: Seconds between redraws while shown. WHY: Ages and time left are in minutes.
local GOLD = ns.C.GOLD -- (the shared gold, ns.C in Core.lua, #29)

-- WHAT: The zone the player is in, "" when not known. WHY: A notice says where; the player needn't type it.
local function CurrentZone() return (GetRealZoneText and GetRealZoneText()) or "" end

-- WHAT: Posts the text box's text from the page and shows the result under it.
-- WHY:  The page's Post button and the Enter key do the same as /codex post.
local function PostFromPage(frame)
	local ok, msg = Community.Post(frame.box:GetText(), CurrentZone())
	frame.result:SetText(msg)
	if ok then frame.box:SetText(""); frame.box:ClearFocus() end
end

-- WHAT: Builds the noticeboard view's widgets once, on its own frame `v`: title, count line, zone line, text box,
--       Post and Remove, result line, rows. They are kept on the page frame too (`frame.count`, ...).
-- WHY:  The board is one of the tab's views (#15); keeping the fields on the page frame leaves Fill and its tests as
--       they were.
local function BuildBoard(frame, v)
	frame.title = v:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.title:SetPoint("TOPLEFT", 4, -4)
	frame.title:SetText("Hunt noticeboard")
	frame.title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	frame.count = v:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.count:SetPoint("TOPLEFT", 6, -30)
	frame.zone = v:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.zone:SetPoint("TOPLEFT", 6, -54)
	-- WHAT: The notice text box: Enter posts, Escape leaves it. WHY: A chat-like way to post without the slash command.
	local box = CreateFrame("EditBox", nil, v, "InputBoxTemplate")
	box:SetSize(520, 22)
	box:SetPoint("TOPLEFT", 12, -72)
	box:SetAutoFocus(false)
	box:SetMaxLetters(Community.TEXT_MAX)
	box:SetScript("OnEnterPressed", function() PostFromPage(frame) end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	frame.box = box
	frame.post = CreateFrame("Button", nil, v, "UIPanelButtonTemplate")
	frame.post:SetSize(90, 22)
	frame.post:SetPoint("TOPLEFT", 544, -72)
	frame.post:SetText("Post")
	frame.post:SetScript("OnClick", function() PostFromPage(frame) end)
	frame.remove = CreateFrame("Button", nil, v, "UIPanelButtonTemplate")
	frame.remove:SetSize(130, 22)
	frame.remove:SetPoint("TOPLEFT", 640, -72)
	frame.remove:SetText("Remove mine")
	frame.remove:SetScript("OnClick", function()
		local _, msg = Community.Unpost()
		frame.result:SetText(msg)
	end)
	frame.result = v:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.result:SetPoint("TOPLEFT", 6, -102)
	frame.result:SetWidth(780)
	frame.result:SetJustifyH("LEFT")
	frame.rows = {}
	for i = 1, Community.ROWS do
		local head = v:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		head:SetPoint("TOPLEFT", 8, -LIST_TOP - (i - 1) * ROW_H)
		head:SetWidth(780)
		head:SetJustifyH("LEFT")
		local sub = v:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		sub:SetPoint("TOPLEFT", 20, -LIST_TOP - (i - 1) * ROW_H - 16)
		frame.rows[i] = { head = head, sub = sub }
	end
	frame.more = v:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	frame.more:SetPoint("TOPLEFT", 8, -LIST_TOP - Community.ROWS * ROW_H)
end

-- ---------------------------------------------------------------------------------------------
-- Views: the tab shows one at a time (Noticeboard, then any added by later files)
-- ---------------------------------------------------------------------------------------------

-- WHAT: The tab's views in button order: { id, title, Build(frame, v), Fill(frame) }. The noticeboard comes first.
-- WHY:  PRD-001's Community page holds the noticeboard and the Hall of Fame (#15); Season.lua adds its views here
--       instead of new tabs (owner, 2026-12-23).
Community.views = {}
local pageFrame -- WHAT: The tab's frame once built. WHY: A view added after the window is built gets built at once.

-- WHAT: Makes one view's frame (hidden), its widgets and its button, top right, in button order.
local function MakeView(frame, view, i)
	view.frame = CreateFrame("Frame", nil, frame)
	view.frame:SetAllPoints()
	view.frame:Hide()
	view.Build(frame, view.frame)
	view.button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	view.button:SetSize(110, 22)
	view.button:SetPoint("TOPRIGHT", -6 - (3 - i) * 114, -2)
	view.button:SetText(view.title)
	view.button:SetScript("OnClick", function() Community.ShowView(frame, view.id) end)
end

-- WHAT: Adds a view to the tab. WHY: Season.lua (#15) adds the Season and Hall of Fame views without editing this file.
function Community.AddView(id, title, build, fill)
	local view = { id = id, title = title, Build = build, Fill = fill }
	Community.views[#Community.views + 1] = view
	if pageFrame then MakeView(pageFrame, view, #Community.views) end
end

-- WHAT: Shows one view, hides the others, greys out its button and fills it.
-- WHY:  Like the window's tabs: the open view's button is disabled to show which one is open.
function Community.ShowView(frame, id)
	frame.view = id
	for _, v in ipairs(Community.views) do
		local isIt = v.id == id
		v.frame:SetShown(isIt)
		v.button:SetEnabled(not isIt)
	end
	Community.Refresh(frame)
end

-- WHAT: Fills whichever view is open. WHY: The window's page refresh and the 30 s timer both call it.
function Community.Refresh(frame)
	for _, v in ipairs(Community.views) do
		if v.id == (frame.view or "board") then v.Fill(frame); return end
	end
end

-- WHAT: Builds the tab once: every view registered so far (the noticeboard open), and the redraw timer.
local function Build(frame)
	pageFrame = frame
	for i, view in ipairs(Community.views) do MakeView(frame, view, i) end
	Community.ShowView(frame, "board")
	-- WHAT: Redraws the open view every TICK seconds while the tab shows. WHY: Ages count up and expired notices drop off.
	ns.Every(frame, TICK, function(self) Community.Refresh(self) end) -- (shared ticker, #32)
end

-- WHAT: Fills the page from the saved board: count, zone, Remove enabled only with a notice up, and the rows.
-- WHY:  Its own function so the timer redraws without the window's page switch.
function Community.Fill(frame)
	local now = Community.Now()
	local list = Community.List(Community.DB(), now)
	local mine = Community.Mine()
	frame.count:SetText(Community.HeaderText(list, mine, now))
	local z = CurrentZone()
	frame.zone:SetText("Your notice will say where you are: " .. (z ~= "" and z or "Somewhere"))
	frame.remove:SetEnabled(mine ~= nil)
	for i, row in ipairs(frame.rows) do
		local n = list[i]
		if n then
			local head, sub = Community.RowText(n, now)
			row.head:SetText(head); row.sub:SetText(sub)
		else
			row.head:SetText(""); row.sub:SetText("")
		end
	end
	local more = #list - Community.ROWS
	frame.more:SetText(more > 0 and ("and " .. more .. " more") or "")
end

Community.AddView("board", "Noticeboard", BuildBoard, Community.Fill)
ns.RegisterPage({ id = "community", title = "Community", Build = Build, Refresh = Community.Refresh })
