-- Tests for Community.lua: cleaning text, one notice per poster, removal and expiry, the message round trip through
-- the real Comms, posting to users (and a full queue), the sync answer, and the page.
-- Usage: node tests/lua/run.js test-community.lua addon/CollectorsCodex/Community.lua
-- WHAT: Loads the real Comms.lua too. WHY: Notices go through the real message format and queue.
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: Stand-ins for the game: frames that keep text, scripts and enabled state; a server clock; the zone.
local function Fake()
	local o = { scripts = {} }
	return setmetatable(o, { __index = function(_, k)
		if k == "SetText" then return function(self, t) self.text = t end end
		if k == "GetText" then return function(self) return self.text or "" end end
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		if k == "SetEnabled" then return function(self, on) self.enabled = on end end
		if k == "SetShown" then return function(self, on) self.shown = on end end
		return function() return Fake() end
	end })
end
function CreateFrame() return Fake() end
C_Timer = { After = function() end, NewTicker = function() end }
function GetTime() return 0 end
local server = 1800000000
function GetServerTime() return server end
C_ChatInfo = { SendAddonMessage = function() return 0 end }
local me = "Me Myself"
function GetUnitName() return me end
function JoinTemporaryChannel() end
function GetChannelName() return 0 end
function LeaveChannelByName() end
local zone = "Elwynn Forest"
function GetRealZoneText() return zone end

local db = {}
local redraws, page = 0, nil
local syncHook
local ns = {
	VERSION = "0.1.0",
	InitDB = function() return db end,
	Print = function() end,
	RefreshOpenPage = function() redraws = redraws + 1 end,
	RegisterPage = function(p) page = p end,
	Records = { OnSync = function(fn) syncHook = fn end },
}
assert(loadfile(ADDON_DIR .. "Comms.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local K, C = ns.Community, ns.Comms
check("handlers and sync hook registered", C.handlers.N == K.OnNotice and C.handlers.D == K.OnRemove and syncHook == K.OnSync)
check("the Community tab registered", page and page.id == "community" and page.title == "Community" and not page.noTab)

-- ---------------------------------------------------------------------------------------------
-- Cleaning
-- ---------------------------------------------------------------------------------------------

check("a '|' shows as '/'", K.Clean("|cffff0000red|r", 80) == "/cffff0000red/r")
check("spaces and line breaks become one space, ends trimmed", K.Clean("  farming \n\n Hogger   now ", 80) == "farming Hogger now")
check("cut to the limit", #K.Clean(string.rep("x", 200), K.TEXT_MAX) == 80)
check("nothing is empty", K.Clean(nil, 80) == "")

-- ---------------------------------------------------------------------------------------------
-- One notice per poster, removal, expiry
-- ---------------------------------------------------------------------------------------------

local now = 10000
local function N(poster, at, text) return { poster = poster, at = at, zone = "Westfall", text = text or "hunting" } end
local board = { notices = {}, removed = {} }
check("first notice taken", K.Merge(board, N("Ann Other", 9000)) and board.notices["ann other"].at == 9000)
check("a newer notice replaces the old", K.Merge(board, N("Ann Other", 9500, "new")) and board.notices["ann other"].text == "new")
check("an older copy changes nothing", not K.Merge(board, N("Ann Other", 9200, "old")) and board.notices["ann other"].text == "new")
check("one notice per poster, case ignored", not K.Merge(board, N("ANN OTHER", 9500)) and board.notices["ann other"].text == "new")
K.Merge(board, N("Bob Builder", 9800))
check("removal takes the notice down", K.Remove(board, "ann other", 9600) and board.notices["ann other"] == nil)
check("a removed notice can't come back", not K.Merge(board, N("Ann Other", 9500, "new")) and board.notices["ann other"] == nil)
check("a notice posted after the removal is taken", K.Merge(board, N("Ann Other", 9700, "again")))
check("a removal older than the notice leaves it", not K.Remove(board, "ann other", 9650) and board.notices["ann other"] ~= nil)
check("live 59 minutes after posting", K.Live(N("x", now - 59 * 60), now))
check("expired 61 minutes after posting", not K.Live(N("x", now - 61 * 60), now))
check("exactly an hour is expired", not K.Live(N("x", now - 3600), now))
check("a valid received notice", K.Valid(N("x", now - 10), now))
check("an expired one is refused", not K.Valid(N("x", now - 3700), now))
check("one dated 4 minutes ahead is taken", K.Valid(N("x", now + 240), now))
check("one dated 6 minutes ahead is refused", not K.Valid(N("x", now + 360), now))
check("one with no poster is refused", not K.Valid({ poster = "", at = now }, now) and not K.Valid(nil, now))
board.notices["old"] = N("Old Timer", now - 4000)
board.removed["gone"] = now - 4000
K.Prune(board, now)
check("prune drops expired notices and old marks", board.notices["old"] == nil and board.removed["gone"] == nil
	and board.notices["bob builder"] ~= nil)
local list = K.List(board, now)
check("list newest first", #list == 2 and list[1].poster == "Bob Builder" and list[2].poster == "Ann Other")

-- ---------------------------------------------------------------------------------------------
-- Texts
-- ---------------------------------------------------------------------------------------------

check("ages", K.AgeText(20) == "just now" and K.AgeText(12 * 60 + 5) == "12m ago" and K.AgeText(65 * 60) == "1h 5m ago")
check("time left rounds up", K.LeftText(48 * 60) == "48m left" and K.LeftText(30) == "1m left" and K.LeftText(61) == "2m left")
local head, sub = K.RowText({ poster = "Ann Other", at = now - 12 * 60, zone = "Westfall", text = "farming Hogger for gloves" }, now)
check("row: where and what", head == "Westfall: farming Hogger for gloves", head)
check("row: who, when, time left", sub == "by Ann Other \194\183 12m ago \194\183 48m left", sub)
check("header: empty board says how to start", K.HeaderText({}, nil, now):find("^No notices up") ~= nil)
check("header: count and own notice", K.HeaderText({ 1, 2, 3 }, { at = now - 18 * 60 }, now) == "3 notices up \194\183 yours: 42m left")
check("header: one notice", K.HeaderText({ 1 }, nil, now) == "1 notice up")

-- ---------------------------------------------------------------------------------------------
-- Message fields
-- ---------------------------------------------------------------------------------------------

local f = K.Fields({ poster = "Ann Other", at = 123, zone = "Duskwood", text = "a: b | c" })
local kind, back = C.Decode(C.Encode("N", table.unpack(f)))
local n = K.FromFields(back)
check("notice survives the message format", kind == "N" and n.poster == "Ann Other" and n.at == 123 and n.zone == "Duskwood"
	and n.text == "a: b / c", n and n.text)
check("a notice without a date is refused", K.FromFields({ "Ann", "x", "Z", "t" }) == nil and K.FromFields(nil) == nil)
check("a missing zone says somewhere", K.FromFields({ "Ann", 5, "", "t" }).zone == "Somewhere")
check("a long notice fits one message", #C.Encode("N", table.unpack(K.Fields({ poster = string.rep("n", 64), at = server,
	zone = string.rep("z", 40), text = string.rep("t", 80) }))) <= 255)

-- ---------------------------------------------------------------------------------------------
-- Posting, receiving, removing (the game side)
-- ---------------------------------------------------------------------------------------------

local ok, line = K.Post("   ", zone)
check("an empty notice isn't posted", not ok and line:find("write what you're hunting", 1, true))
C.SetOn(false)
ok, line = K.Post("farming Hogger", zone)
check("community off: on the own board only", ok and line:find("community is off", 1, true) and K.Mine() ~= nil, line)
C.SetOn(true)
C.Clear(C.queue)
redraws = 0
ok, line = K.Post("farming   Hogger for gloves", zone)
check("no users online: says so", ok and line:find("no other Codex user is online", 1, true), line)
check("own notice replaces the earlier one, newer date", K.Mine().text == "farming Hogger for gloves" and K.Mine().at == server + 1
	and K.Mine().zone == "Elwynn Forest", K.Mine().at)
check("own board redrawn", redraws == 1)
-- WHAT: Two confirmed users. WHY: The handshake answer is how Comms confirms a user.
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Ann Other")
C.OnMessage("CCodex", "A:0.1.0", "WHISPER", "Bob Builder")
C.Clear(C.queue)
ok, line = K.Post("still farming Hogger", zone)
check("posted to every confirmed user", ok and line:find("sent to 2 of 2 Codex users online", 1, true), line)
local targets = {}
for _, e in ipairs(C.queue.items) do targets[e.target] = e.text end
check("an N message to each", targets["Ann Other"] and targets["Bob Builder"] and targets["Ann Other"]:sub(1, 2) == "N:")
-- WHAT: The other side: feed the queued message back as if Ann's client sent it from Bob's board.
local sent = targets["Ann Other"]
db.board = nil
me = "Ann Other"
redraws = 0
C.OnMessage("CCodex", sent, "WHISPER", "Me Myself")
local got = K.DB().notices["me myself"]
check("received: on the board with who and when", got and got.poster == "Me Myself" and got.text == "still farming Hogger"
	and got.at == server + 2 and redraws == 1)
C.OnMessage("CCodex", sent, "WHISPER", "Me Myself")
check("the same notice twice: no redraw", redraws == 1)
C.OnMessage("CCodex", "D:" .. (server + 2), "WHISPER", "Bob Builder")
check("someone else can't remove it", K.DB().notices["me myself"] ~= nil)
C.OnMessage("CCodex", "D:" .. (server + 2), "WHISPER", "Me Myself")
check("the poster's removal takes it down", K.DB().notices["me myself"] == nil and redraws == 2)
C.OnMessage("CCodex", sent, "WHISPER", "Cy Third")
check("a relayed old copy doesn't bring it back", K.DB().notices["me myself"] == nil)
local stale = C.Encode("N", "Old Timer", server - 4000, "Westfall", "gone")
C.OnMessage("CCodex", stale, "WHISPER", "Old Timer")
check("an expired notice isn't taken", K.DB().notices["old timer"] == nil)
C.OnMessage("CCodex", C.Encode("N", "Fresh One", server - 60, "Duskwood", "worgen"), "WHISPER", "Fresh One")
server = server + 3601
check("notices expire after an hour", K.DB().notices["fresh one"] == nil and #K.List(K.DB(), K.Now()) == 0)

-- WHAT: Back on this player's board: taking the notice down tells everyone; then there's nothing to take down.
db.board = nil
me = "Me Myself"
ok = K.Post("one more", zone)
C.Clear(C.queue)
ok, line = K.Unpost()
check("unpost takes it down and tells the users", ok and K.Mine() == nil and #C.queue.items == 2
	and C.queue.items[1].text:sub(1, 2) == "D:" and line:find("sent to 2 of 2", 1, true), line)
ok, line = K.Unpost()
check("nothing to take down", not ok and line == "you have no notice up.")
local mark = K.DB().removed["me myself"]
ok = K.Post("back again", zone)
check("posting after a removal works, dated after it, mark cleared", ok and mark and K.Mine() and K.Mine().at > mark
	and K.DB().removed["me myself"] == nil)
-- WHAT: A full queue: the reach line says how far it got.
C.Clear(C.queue)
for i = 1, C.queue.max - 1 do C.Push(C.queue, "x" .. i, "filler" .. i, "WHISPER") end
ok, line = K.Post("crowded", zone)
check("a full queue says so", ok and line:find("sent to 1 of 2", 1, true) and line:find("queue is full", 1, true), line)
C.Clear(C.queue)

-- WHAT: The sync answer: notices up, newest first, at most SYNC_MAX, as N messages to the asker.
db.board = { notices = {}, removed = {} }
for i = 1, 25 do db.board.notices["p" .. i] = { poster = "P" .. i, at = server - i, zone = "Z", text = "t" } end
K.OnSync("Cat Newcomer")
check("sync answer: up to 20 notices to the asker", #C.queue.items == 20 and C.queue.items[1].target == "Cat Newcomer"
	and C.queue.items[1].text:find("^N:P1:") ~= nil, C.queue.items[1] and C.queue.items[1].text)
C.Clear(C.queue)

-- ---------------------------------------------------------------------------------------------
-- The page
-- ---------------------------------------------------------------------------------------------

local frame = Fake()
page.Build(frame)
db.board = { notices = {}, removed = {} }
page.Refresh(frame)
check("empty page: how to start, Remove off", frame.count.text:find("^No notices up") and frame.remove.enabled == false
	and frame.rows[1].head.text == "")
check("the zone line names where you are", frame.zone.text:find("Elwynn Forest", 1, true) ~= nil)
frame.box.text = "farming Hogger"
frame.post.scripts.OnClick()
check("Post from the page: posted, box cleared, result shown", K.Mine() and frame.box.text == ""
	and frame.result.text:find("notice posted", 1, true) ~= nil)
page.Refresh(frame)
check("the page lists it, Remove on", frame.rows[1].head.text == "Elwynn Forest: farming Hogger" and frame.remove.enabled == true
	and frame.count.text:find("yours: 60m left", 1, true) ~= nil, frame.count.text)
for i = 1, 12 do db.board.notices["q" .. i] = { poster = "Q" .. i, at = server - 100 - i, zone = "Z", text = "t" } end
page.Refresh(frame)
check("more than ten: the rest counted", frame.more.text == "and 3 more", frame.more.text)
frame.remove.scripts.OnClick()
check("Remove from the page", K.Mine() == nil and frame.result.text:find("taken down", 1, true) ~= nil)
server = server + 600
frame.count.text = nil
frame.scripts.OnUpdate(frame, 29)
check("the page waits for the tick", rawget(frame.count, "text") == nil)
frame.scripts.OnUpdate(frame, 1)
check("the page redraws on the tick", rawget(frame.count, "text") ~= nil)

-- WHAT: Views (#15): the tab opens on the noticeboard; a view added after the tab is built gets built and switched to.
check("one view, the noticeboard, open", #K.views == 1 and frame.view == "board" and K.views[1].button.enabled == false)
local built, filled = 0, 0
K.AddView("extra", "Extra", function(_, v) built = built + 1; v.mark = true end, function() filled = filled + 1 end)
check("a late view is built at once", #K.views == 2 and built == 1 and K.views[2].frame.mark == true)
K.views[2].button.scripts.OnClick()
check("its button shows it and fills it", frame.view == "extra" and filled == 1 and K.views[2].frame.shown == true
	and K.views[1].frame.shown == false and K.views[2].button.enabled == false and K.views[1].button.enabled == true)
frame.scripts.OnUpdate(frame, 30)
check("the timer fills the open view", filled == 2)
K.ShowView(frame, "board")
check("back to the noticeboard", frame.view == "board" and K.views[1].frame.shown == true)

print(passes .. " passed, " .. fails .. " failed")
