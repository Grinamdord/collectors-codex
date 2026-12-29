-- Tests for CardView.lua: asking for another player's card and answering, the hidden card, no answer and saved
-- copies, set details only on click, the menu line, and the page's text.
-- Usage: node tests/lua/run.js test-cardview.lua addon/CollectorsCodex/CardView.lua
-- WHAT: Loads the real Comms.lua and Card.lua too. WHY: The request and answer go through the real message format.
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-ins for the game.
function CreateFrame() return setmetatable({}, { __index = function() return function() end end }) end
local timers, RunTimers = Test.StubTimers()
local clock = 0
function GetTime() return clock end
function time() return 1700000000 + clock end
Test.StubChat(function(unit) return unit == "target" and "Bob Builder" or "Me Myself" end)
local menus = {}
Menu = { ModifyMenu = function(tag, fn) menus[tag] = fn end }

-- WHAT: The other files' parts this one uses, with a small collection: two finished sets.
local db = { created = 1600000000 }
local pages, shown = {}, {}
local current
local records = { [11] = { g = 82, mw = true, first = 1650000000, best = 1660000000 }, [12] = { g = 60, first = 1650000000 },
	[21] = { g = 40, first = 1640000000 } }
local cat = { mode = "looks", sets = {
	{ key = "set:1", name = "Alpha Set", pieces = { { id = 11, ap = 1 }, { id = 12, ap = 1 } } },
	{ key = "set:2", name = "Beta Set", pieces = { { id = 21, ap = 1 }, { id = 22, ap = 1 } } },
} }
local hasData = true
local ns = Test.Namespace {
	VERSION = "0.1.0",
	InitDB = function() return db end,
	Print = function() end,
	RegisterPage = function(p) pages[p.id] = p end,
	OpenPage = function(id) current = id; shown[#shown + 1] = id end,
	CurrentPage = function() return current, current and "Title" end,
	RefreshOpenPage = function() shown[#shown + 1] = "refresh" end,
	ShowPage = function(id) current = id end,
	Album = {
		Data = function() if hasData then return cat end return nil, "no data" end,
		WhenReady = function() return false end,
		GradeOf = function(s)
			if s.key == "set:1" then return { finished = true, grade = 71, edition = "Silver" } end
			return { finished = true, grade = 40, edition = "Bronze" }
		end,
		ItemIcon = function() return 1 end,
	},
	Grades = { DB = function() return { pieces = records } end,
		Text = function(r) return r.g .. " Band" .. (r.mw and ", Masterwork" or "") end },
	GahBridge = { Alts = function() return { {}, {}, {} }, true end },
	SetPage = { Find = function(c, key) for _, s in ipairs(c.sets) do if s.key == key then return s end end end },
	SetCatalogue = { IsCollected = function(p) return p.id ~= 22 end },
}
assert(loadfile(ADDON_DIR .. "Comms.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_DIR .. "Card.lua"))("CollectorsCodex", ns)
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local V, C = ns.CardView, ns.Comms
check("page registered without a tab", pages.viewcard and pages.viewcard.noTab and pages.viewcard.title == "Card")
check("handlers registered", C.handlers.Q == V.Answer and C.handlers.C == V.OnCard and C.handlers.X == V.OnRefusal
	and C.handlers.S == V.OnSet)
check("menus hooked", menus.MENU_UNIT_PLAYER and menus.MENU_UNIT_FRIEND and menus.MENU_UNIT_CHAT_ROSTER)

-- WHAT: What this client has queued, decoded, and delivering it as if another player had sent it.
local function Queued()
	local out = {}
	for _, e in ipairs(C.queue.items) do out[#out + 1] = e end
	C.Clear(C.queue)
	return out
end
local function Deliver(list, from)
	for _, e in ipairs(list) do C.OnMessage("CCodex", e.text, "WHISPER", from) end
end

-- WHAT: The menu line: only on a confirmed Codex user, with their full name.
local function Menu(context)
	local lines, clicks = {}, {}
	local root = { CreateDivider = function() lines[#lines + 1] = "---" end,
		CreateButton = function(_, text, fn) lines[#lines + 1] = text; clicks[#clicks + 1] = fn end }
	menus.MENU_UNIT_PLAYER(nil, root, context)
	return lines, clicks
end
check("no line on a stranger's menu", #Menu({ name = "Bob" }) == 0)
C.users["bob builder"] = { name = "Bob Builder" }
local lines, clicks = Menu({ name = "Bob" })
check("a confirmed user's menu gets 'View card'", lines[2] == "View card", lines[2])
check("a target portrait gives the full name", #Menu({ unit = "target", name = "Bob" }) == 2)
local root = { CreateDivider = function() error("menu bug") end }
check("an error in the line never breaks the menu", pcall(menus.MENU_UNIT_FRIEND, nil, root, { name = "Bob" }))

-- WHAT: Clicking asks for the card and opens the page on "Asking...".
clicks[1]()
check("view opens the page while asking", current == "viewcard" and V.state.status == "asking" and V.state.name == "Bob Builder")
check("status text while asking", V.StatusText(V.state) == "Asking Bob Builder for their card...")
local q = Queued()
check("one request queued to the full name", #q == 1 and q[1].text == "Q:card" and q[1].target == "Bob Builder")

-- WHAT: Bob's side: answers with the card summary (split into parts if long), not the set pieces.
V.Answer("Me Myself", { "card" }, "me myself")
local answer = Queued()
check("the card is answered", #answer >= 1)
local all = ""
for _, e in ipairs(answer) do all = all .. e.text end
check("the summary carries no piece IDs", not all:find("11:82", 1, true) and not all:find(":21:", 1, true))
V.Answer("Me Myself", { "card" }, "me myself")
check("a repeat within 10 s gets no second answer", #Queued() == 0)

-- WHAT: The answer reaches the viewer: the card shows with its updated time, and is saved.
Deliver(answer, "Bob Builder")
local st = V.state
check("card shown", st.status == "card" and st.card and st.card.title ~= "" and not st.saved)
check("updated is the latest grade date", st.card.updated == 1660000000, st.card.updated)
check("best sets listed", #st.card.best == 2 and st.card.best[1].name == "Alpha Set" and st.card.best[1].key == "set:1")
check("saved for later", db.cards["bob builder"] and db.cards["bob builder"].card.score == st.card.score)
check("updated line", V.UpdatedText(st.card, false) == "Updated " .. V.When(1660000000))
check("answers from someone else are ignored", (function()
	V.OnCard("Ann Other", { "1", 1, 2, 3, "X", 0, 0, 0, 0, 0, 0, 0, 0 }, "ann other")
	return V.state.card.updated == 1660000000
end)())
local h = V.Header(st.card)
check("header lines", h.title:find("Rank", 1, true) and h.score:find("points", 1, true)
	and h.stats:find("2 sets finished: 1 Silver, 1 Bronze", 1, true) and h.stats:find("3 alts", 1, true), h.stats)

-- WHAT: The set's pieces are asked for only when it's clicked.
check("no set asked for yet", st.setKey == nil and V.SetStatusText(st) == "Click a set to see its pieces.")
V.OpenSet("set:2")
check("loading shows while asking", st.setStatus == "loading" and V.SetStatusText(st) == "Loading set...")
q = Queued()
check("set request queued", #q == 1 and q[1].text == "Q:set:set%3A2", q[1] and q[1].text)
V.Answer("Me Myself", { "set", "set:2" }, "me myself")
Deliver(Queued(), "Bob Builder")
check("set shown with pieces", st.setStatus == "shown" and st.set.name == "Beta Set" and #st.set.pieces == 2)
check("piece texts", V.PieceText(st.set.pieces[1]) == "40 Band" and V.PieceText(st.set.pieces[2]) == "not owned")
check("piece text for owned but ungraded", V.PieceText({ owned = true }) == "owned, not graded")
check("set saved with the card", db.cards["bob builder"].sets["set:2"].name == "Beta Set")
V.OpenSet("gone")
Queued()
V.Answer("Me Myself", { "set", "gone" }, "me myself")
Deliver(Queued(), "Bob Builder")
check("a set no longer there says so", st.setStatus == "missing" and V.SetStatusText(st) == "That set isn't on their card any more.")

-- WHAT: No answer: after the wait, the saved copy, marked as such; without one, "No answer".
clock = 100
V.Open("Bob")
Queued()
RunTimers()
st = V.state
check("no answer shows the saved copy", st.status == "card" and st.saved and st.card.updated == 1660000000)
check("saved copy is marked", V.UpdatedText(st.card, true, st.at):find("saved copy from", 1, true))
V.OpenSet("set:2")
check("a saved copy's set comes from the save, without asking", st.setStatus == "shown" and st.setSaved and #Queued() == 0)
V.Open("Zed Stranger")
Queued()
RunTimers()
check("no answer and no copy", V.state.status == "noanswer"
	and V.StatusText(V.state) == "No answer from Zed Stranger (offline, busy, or community off).")
-- WHAT: A late answer after the timeout still shows. WHY: The queue may be slow; a live card beats "no answer".
V.OnCard("Zed Stranger", ns.Card.SummaryFields(ns.Card.Current(), 5, 1), "zed stranger")
check("a late answer still shows", V.state.status == "card" and V.state.card.updated == 5)

-- WHAT: Hidden: the answer is "X:hidden" and nothing else; the viewer drops its saved copy.
clock = 200
V.SetHidden(true)
check("hidden saved", db.card.hidden == true and V.IsHidden())
V.Answer("Me Myself", { "card" }, "me myself")
local hq = Queued()
V.Answer("Me Myself", { "set", "set:1" }, "me myself")
local hs = Queued()
check("hidden answers 'hidden' and nothing else, card or set", #hq == 1 and hq[1].text == "X:hidden"
	and #hs == 1 and hs[1].text == "X:hidden")
V.Open("Bob Builder")
Queued()
V.OnRefusal("Bob Builder", { "hidden" }, "bob builder")
check("viewer shows hidden", V.state.status == "hidden" and V.StatusText(V.state) == "Bob Builder keeps their card hidden.")
check("hidden drops the saved copy", db.cards["bob builder"] == nil)
RunTimers()
check("the timeout doesn't replace 'hidden'", V.state.status == "hidden")
V.SetHidden(false)

-- WHAT: The Settings page's switch (PRD-002 #37): registered by CardView under Community, using the same functions.
local hideSetting = ns.Setting("card.hidden")
check("hide card is a registered setting", hideSetting and hideSetting.group == "Community" and hideSetting.kind == "toggle"
	and hideSetting.label == "Hide my card from other players" and hideSetting.get == V.IsHidden
	and hideSetting.set == V.SetHidden)
-- WHAT: Ticking the box makes a request answer "hidden", as /codex hidecard does. WHY: Both end in V.SetHidden.
clock = 250
ns.ChangeSetting("card.hidden", true)
V.Answer("Me Myself", { "card" }, "me myself")
local sq = Queued()
check("hidden through the setting answers 'hidden'", db.card.hidden == true and hideSetting.get() == true
	and #sq == 1 and sq[1].text == "X:hidden")
ns.ChangeSetting("card.hidden", false)
check("unticking shows the card again", db.card.hidden == false and not V.IsHidden())

-- WHAT: No set data on the other side: "X:none".
clock = 300
hasData = false
V.Answer("Me Myself", { "card" }, "me myself")
check("no data answers 'none'", Queued()[1].text == "X:none")
hasData = true
V.Answer("Me Myself", { "bogus" }, "me myself")
check("an unknown request is ignored", #Queued() == 0)

-- WHAT: Community off: nothing is asked; the page says why.
C.SetOn(false)
V.Open("Bob Builder")
check("off: nothing queued, page says so", #C.queue.items == 0 and V.state.status == "off"
	and V.StatusText(V.state):find("/codex community", 1, true))
check("off: no menu line", #Menu({ name = "Bob" }) == 0)
C.SetOn(true)

-- WHAT: Saved copies are capped, the oldest dropped first.
local many = {}
for i = 1, 55 do many["p" .. i] = { at = i } end
V.Prune(many, 50)
local n = 0
for _ in pairs(many) do n = n + 1 end
check("saved copies capped at 50, oldest dropped", n == 50 and many.p1 == nil and many.p5 == nil and many.p6 ~= nil)

-- WHAT: The menu name helper.
check("menu name from a unit", V.MenuName({ unit = "target", name = "Bob" }) == "Bob Builder")
check("menu name from a chat name", V.MenuName({ name = "Ann Other" }) == "Ann Other" and V.MenuName(nil) == nil)
check("best set text", V.BestText({ name = "Eps", edition = "Gold", grade = 90 }) == "Eps \194\183 Gold 90")

-- WHAT: A whisper to oneself goes the whole way: ask, answer, card shown. WHY: The solo in-game check.
clock = 500
V.Open("Me Myself")
Deliver(Queued(), "Me Myself")
Deliver(Queued(), "Me Myself")
check("own card through a self-whisper", V.state.status == "card" and V.state.name == "Me Myself" and #V.state.card.best == 2)

-- WHAT: A card request during a set build (#45) is answered with the card when the sets are ready, not with "none".
local kept
hasData = false
ns.Album.WhenReady = function(_, fn) kept = fn; return true end
clock = 900
V.Answer("Ann Other", { "card" }, "ann")
check("a request during a build isn't answered yet", #Queued() == 0 and kept ~= nil)
hasData = true
kept()
local late = Queued()
check("and gets the card afterwards", late[1] and late[1].text:find("^C:") ~= nil, late[1] and late[1].text)

Test.Done()
