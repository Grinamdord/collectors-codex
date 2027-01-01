-- Tests for Toast.lua: which sets moved, the panel's contents, batching, combat waiting, chat lines and the click.
-- Usage: node tests/lua/run.js test-toast.lua addon/CollectorsCodex/Toast.lua
-- WHAT: The shared harness: check() and the summary line, the namespace with Core's helpers. WHY: One copy (#26).
local Test = dofile(TEST_DIR .. "harness.lua")
local check = Test.check

-- WHAT: Stand-in frames that keep their scripts, shown state, height and texts; other methods do nothing.
local frames = {}
local function Frame()
	local f = { scripts = {}, shown = true }
	frames[#frames + 1] = f
	return setmetatable(f, { __index = function(_, k)
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		if k == "Show" then return function(self) self.shown = true end end
		if k == "Hide" then return function(self) self.shown = false end end
		if k == "SetShown" then return function(self, on) self.shown = on end end
		if k == "IsShown" then return function(self) return self.shown end end
		if k == "SetText" then return function(self, s) self.text = s end end
		if k == "SetHeight" then return function(self, h) self.height = h end end
		if k == "IsMouseOver" then return function() return false end end
		if k == "CreateFontString" or k == "CreateTexture" then return function() return Frame() end end
		return function() end
	end })
end
function CreateFrame() return Frame() end
UIParent = {}
-- WHAT: A timer that runs only when the test says so. WHY: Batching is checked without waiting real seconds.
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function RunTimers() local t = timers; timers = {}; for _, fn in ipairs(t) do fn() end end
local combat = false
function InCombatLockdown() return combat end

-- WHAT: A catalogue the test changes by hand, behind a stand-in Album.
local function set(key, name, total, collected) return { key = key, name = name, total = total, collected = collected, pieces = {} } end
local cat = { mode = "looks", minPieces = 4, sets = { set("a", "Archer's", 10, 4), set("b", "Brigand's", 4, 3), set("c", "Cutthroat's", 8, 0) } }
local printed, opened = {}, nil
local ns = Test.Namespace {
	Album = { Data = function() return cat end, MainPiece = function() return nil end, ItemIcon = function() return 1 end },
	Print = function(s) printed[#printed + 1] = s end,
	OpenPage = function(id) opened = id end,
}
assert(loadfile(ADDON_FILE))("CollectorsCodex", ns)
local T = ns.Toast
local events = frames[1]
local function fire(e) events.scripts.OnEvent(events, e) end

-- WHAT: Pure parts.
local snap = T.Snapshot(cat)
check("snapshot keeps counts and the mode", snap.counts.a == 4 and snap.counts.c == 0 and snap.mode == "looks" and snap.minPieces == 4)
cat.sets[1].collected, cat.sets[2].collected = 5, 4
local ch = T.Changes(snap, cat)
check("only sets that went up, finished first", #ch == 2 and ch[1].set.key == "b" and ch[1].finished and ch[2].set.key == "a")
check("bars run from the old share to the new", ch[2].from == 0.4 and ch[2].to == 0.5)
check("a mode change compares nothing", #T.Changes({ counts = snap.counts, mode = "items", minPieces = 4 }, cat) == 0)
check("a new minimum size compares nothing", #T.Changes({ counts = snap.counts, mode = "looks", minPieces = 3 }, cat) == 0)
check("sets not in the snapshot are left out", #T.Changes({ counts = {}, mode = "looks", minPieces = 4 }, cat) == 0)
local p = T.Panel(ch)
check("completion heading", p.heading == "Set complete!" and p.complete and #p.rows == 2 and p.more == 0)
check("progress heading without a completion", T.Panel({ ch[2] }).heading == "Set progress")
local many = {}
for i = 1, 6 do many[i] = { set = set("k" .. i, "S" .. i, 4, 1), from = 0, to = 0.25, finished = false } end
p = T.Panel(many)
check("four rows, the rest as more", #p.rows == 4 and p.more == 2)
check("chat line for finished sets only", #T.ChatLines(ch) == 1 and T.ChatLines(ch)[1] == "Set complete: Brigand's")
-- WHAT: Joining a new batch to an open panel's sets (the panel stays until closed, owner 2026-12-21).
local a1 = { set = set("a", "Archer's", 10, 5), from = 0.4, to = 0.5, finished = false }
local c1 = { set = set("c", "Cutthroat's", 8, 1), from = 0, to = 0.125, finished = false }
local a2 = { set = set("a", "Archer's", 10, 10), from = 0.5, to = 1, finished = true }
local merged = T.Merge({ a1, c1 }, { a2 })
check("merge: a set in both keeps its first start and takes the new end", #merged == 2 and merged[1].set.key == "a"
	and merged[1].from == 0.4 and merged[1].to == 1 and merged[1].finished)
check("merge: sets only in the old batch stay", merged[2].set.key == "c" and merged[2].to == 0.125)
check("merge: the old list isn't changed", a1.to == 0.5 and not a1.finished)
check("merge: new sets are added and sorted", #T.Merge({ c1 }, { a1 }) == 2 and T.Merge({ c1 }, { a1 })[1].set.key == "a")
check("merge with nothing open is the new batch", #T.Merge(nil, { a1 }) == 1)

-- WHAT: The event flow: snapshot at login, a burst of looks makes one check, the panel and chat line follow.
cat.sets[1].collected, cat.sets[2].collected = 4, 3
fire("PLAYER_LOGIN")
RunTimers()
fire("TRANSMOG_COLLECTION_SOURCE_ADDED")
fire("TRANSMOG_COLLECTION_SOURCE_ADDED")
cat.sets[1].collected, cat.sets[2].collected = 5, 4
RunTimers()
local panel = frames[2]
check("one panel for a burst of looks", panel and panel.shown and #printed == 1 and printed[1] == "Set complete: Brigand's")
check("panel height fits two rows", panel.height == 30 + 2 * 24 + 4, panel and panel.height)
printed = {}
fire("TRANSMOG_COLLECTION_SOURCE_ADDED")
RunTimers()
check("nothing new: no chat line", #printed == 0)
panel.scripts.OnClick(panel)
check("without the set page, a click opens the Album and closes the panel", opened == "album" and not panel.shown)
local shownSet
ns.ShowSet = function(key) shownSet = key end
panel.shown = true
panel.scripts.OnClick(panel)
check("a click opens the first set's page (the completed one)", shownSet == "b")

-- WHAT: In combat the check waits for combat to end.
combat = true
fire("TRANSMOG_COLLECTION_SOURCE_ADDED")
cat.sets[3].collected = 8
RunTimers()
check("nothing shown in combat", #printed == 0 and not panel.shown)
combat = false
fire("PLAYER_REGEN_ENABLED")
check("shown when combat ends", panel.shown and printed[1] == "Set complete: Cutthroat's")

-- WHAT: The panel animates its bars and then stays until closed with its X (owner, 2026-12-21: it went too fast).
local ok, err = pcall(panel.scripts.OnUpdate, panel, 0.5)
check("animation step runs", ok, err)
pcall(panel.scripts.OnUpdate, panel, 10)
pcall(panel.scripts.OnUpdate, panel, 60)
check("stays open after a minute", panel.shown)
check("the hint says a click opens the set", panel.hint.text == "Click to open the set")

-- WHAT: More looks while the panel is open are added to it, not put in its place.
fire("TRANSMOG_COLLECTION_SOURCE_ADDED")
cat.sets[1].collected = 6
RunTimers()
check("a second batch joins the open panel", panel.shown and #panel.changes == 2 and panel.changes[1].set.key == "c"
	and panel.changes[2].set.key == "a" and panel.height == 30 + 2 * 24 + 4)
panel.close.scripts.OnClick(panel.close)
-- WHAT: rawget, because a stand-in frame answers any missing field with a do-nothing function.
check("the X closes the panel and forgets its sets", not panel.shown and rawget(panel, "changes") == nil)
fire("TRANSMOG_COLLECTION_SOURCE_ADDED")
cat.sets[1].collected = 7
RunTimers()
check("after closing, the next batch starts a fresh panel", panel.shown and #panel.changes == 1 and panel.changes[1].set.key == "a"
	and panel.changes[1].from == 0.6)

-- WHAT: The sample popup from "/codex testpopup": shows real sets, counts nothing.
printed = {}
cat.sets = { set("a", "Archer's", 10, 7), set("b", "Brigand's", 4, 1), set("d", "Done", 4, 4) }
ok, err = pcall(T.Preview)
check("preview shows a panel and prints nothing", ok and panel.shown and #printed == 0, err)
check("preview leaves the counts alone", cat.sets[1].collected == 7 and cat.sets[2].collected == 1)
check("preview: two unfinished sets fit without a more line", panel.height == 30 + 2 * 24 + 4, panel.height)

-- WHAT: The card a finished set gives (#56). `big` makes a set with items enough for a card.
T.Close()
local on = true
ns.Cards = { MessagesOn = function() return on end, Title = function(c) return c.person and c.person.role or c.set.name end }
ns.People = { MIN_ITEMS = 5, Of = function(s) if s.key == "pig" then return { role = "The Pig Herder" } end end }
local function big(key, name, have) local s = set(key, name, 5, have); s.pieces = { 1, 2, 3, 4, 5 }; return s end
local pig, odd, small = big("pig", "Dirty Leather", 4), big("odd", "Oddments", 4), set("small", "Small", 4, 3)
small.pieces = { 1, 2, 3, 4 }
cat.sets = { pig, odd, small, big("old", "Long Done", 5) }
T._Prime()
-- WHAT: The card window's side (#74): which sets it was given, and whether the panel was open by then.
local revealed, placed = {}, 0
ns.CardDrop = { Place = function() placed = placed + 1 end,
	FromSet = function(s, mode) revealed[#revealed + 1] = s.key .. (T.Shown() == panel and mode == cat.mode and "" or " too early") end }
-- WHAT: Collects what a check prints, as one text.
local function Checked() printed = {}; T._Check(); return table.concat(printed, "|") end
check("sets finished before: no message", Checked() == "" and not panel.shown)
small.collected = 4
check("a set too small for a card: complete, but no card", Checked() == "Set complete: Small" and not panel.card.shown, printed[2])
T.Close()
pig.collected = 5
check("a finished set says which card it gave, in the chat and on the panel", Checked() == "Set complete: Dirty Leather|New card: The Pig Herder. It's on the Cards tab."
	and panel.card.shown and panel.card.text == "New card: The Pig Herder" and panel.height == 30 + 24 + 4 + 18, table.concat(printed, "|"))
check("and says it once", Checked() == "")
check("the card window gets that card, once, with the panel open; the small set's isn't sent", table.concat(revealed, ",") == "pig", table.concat(revealed, ","))
check("the panel makes an open card window move aside", placed == 2, placed)
odd.collected = 5
check("a set without a person gives its own name; two cards share the panel's line", Checked():match("New card: Oddments%.") and panel.card.text == "2 new cards on the Cards tab", panel.card.text)
pig.collected = 4; T._Check(); pig.collected = 5
check("a count that dips and returns doesn't announce the card again", not Checked():match("New card"), table.concat(printed, "|"))
check("nor show it again; the second set's card was shown", table.concat(revealed, ",") == "pig,odd", table.concat(revealed, ","))
T.Close()
check("a closed panel isn't in the way", T.Shown() == nil)
on = false
odd.collected = 4; T._Check(); odd.collected = 5; odd.key = "other"
T._Prime(); odd.collected = 4; T._Prime(); odd.collected = 5
check("messages off: complete, without a word about the card", Checked() == "Set complete: Oddments" and panel.shown and not panel.card.shown, table.concat(printed, "|"))
check("messages off: no card window", #revealed == 2, #revealed)
T.Close()
on, ns.Cards, ns.CardDrop = true, nil, nil
odd.key = "retail"; odd.collected = 4; T._Prime(); odd.collected = 5
check("without the card game (Retail): only the set", Checked() == "Set complete: Oddments" and not panel.card.shown)
T.Close()
cat.sets = { set("a", "Archer's", 10, 7) }

-- WHAT: The popup during a set build (#45): a check waits for the sets, then shows what changed.
T.Close()
-- WHAT: The Album while its sets are being built: no sets, and the waiting work kept as in the real one.
local waiting
local function Building(on)
	waiting = {}
	ns.Album.Data = function() if on then return nil, "Building sets" end return cat end
	ns.Album.WhenReady = function(_, fn) if on then waiting[#waiting + 1] = fn end return on end
end
T._Prime()
Building(true)
printed = {}
cat.sets[1].collected = 8
T._Check()
check("a check during a build waits", #waiting == 1 and not panel.shown)
T.Preview()
check("the sample popup says the sets are being built", printed[1] == "Building sets", printed[1])
local go = waiting[1]
Building(false)
go()
check("the progress shows once the sets are ready", panel.shown and panel.changes[1].set.key == "a")
Building(true)
T._Prime()
check("the first snapshot waits too", #waiting == 1)
Building(false)

Test.Done()
