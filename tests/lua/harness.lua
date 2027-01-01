-- Shared test harness for the Lua tests (#26): checks and the summary line, a namespace with Core.lua's shared
-- helpers, stand-in frames, the chat and timer stubs Comms needs, and the two item sets several pages use.
-- Usage (in a test): local Test = dofile(TEST_DIR .. "harness.lua"); local check = Test.check ... Test.Done()
-- WHAT: A module table returned to the test. WHY: No harness global; each test keeps its own local copy.
local H = {}
local fails, passes = 0, 0

-- WHAT: Counts one check, printing "FAIL name: detail" when it fails.
-- WHY:  run-all.js reads the FAIL lines and the "N passed, M failed" summary; every test prints them the same way.
function H.check(name, cond, detail)
	if cond then passes = passes + 1 else fails = fails + 1; print("FAIL " .. name .. (detail ~= nil and (": " .. tostring(detail)) or "")) end
end

-- WHAT: Prints the summary line; returns the counts. WHY: The last line run-all.js reads; counts for a test's own use.
function H.Done()
	print(passes .. " passed, " .. fails .. " failed")
	return passes, fails
end

-- WHAT: A do-anything object: any field is a function returning the object. WHY: Core.lua makes an event frame and a
--       slash command when it loads; the test's own CreateFrame (if any) is kept for the file under test.
local function Anything()
	local o
	o = setmetatable({}, { __index = function() return function() return o end end })
	return o
end

-- WHAT: A namespace with Core.lua loaded into it, then `fields` copied over (the test's stand-ins win).
-- WHY:  Every addon file now uses Core's shared helpers (ns.C, ns.SafeText, ns.UI.Border ...), as in the game, where
--       Core.lua always loads first. The game globals Core touches are swapped in only while it loads.
function H.Namespace(fields)
	local ns = {}
	local saved = { CreateFrame = CreateFrame, SlashCmdList = SlashCmdList }
	CreateFrame = function() return Anything() end
	SlashCmdList = SlashCmdList or {}
	assert(loadfile(ADDON_DIR .. "Core.lua"))("CollectorsCodex", ns)
	CreateFrame, SlashCmdList = saved.CreateFrame, saved.SlashCmdList
	for k, v in pairs(fields or {}) do ns[k] = v end
	return ns
end

-- WHAT: A stand-in frame that keeps text, shown and checked state, scripts and scroll; a model records what it was
--       dressed in. Capitalised methods it doesn't know do nothing; other missing fields are nil, as on real frames.
-- WHY:  The set page and the Wardrobe (and their model) are checked by what the frames end up holding.
function H.Frame()
	local f = { shown = true, scripts = {}, tried = {}, scroll = 0 }
	return setmetatable(f, { __index = function(_, k)
		if k == "SetText" then return function(self, s) self.text = s end end
		if k == "GetText" then return function(self) return self.text end end
		if k == "Show" then return function(self) self.shown = true end end
		if k == "Hide" then return function(self) self.shown = false end end
		if k == "SetShown" then return function(self, v) self.shown = v and true or false end end
		if k == "IsShown" then return function(self) return self.shown end end
		-- WHAT: Enabled state, true until set. WHY: The Settings page's - and + buttons are disabled at their limits.
		if k == "SetEnabled" then return function(self, v) self.disabled = not v end end
		if k == "IsEnabled" then return function(self) return not self.disabled end end
		if k == "SetChecked" then return function(self, v) self.checked = v and true or false end end
		if k == "GetChecked" then return function(self) return self.checked end end
		if k == "SetScript" or k == "HookScript" then return function(self, n, fn) self.scripts[n] = fn end end
		if k == "GetVerticalScroll" then return function(self) return self.scroll end end
		if k == "SetVerticalScroll" then return function(self, v) self.scroll = v end end
		if k == "TryOn" then return function(self, link) self.tried[#self.tried + 1] = link end end
		if k == "Undress" then return function(self) self.tried = {} end end
		if k == "SetPortraitZoom" then return function(self, z) self.portraitZoom = z end end
		if k == "CreateFontString" or k == "CreateTexture" then return function() return H.Frame() end end
		if type(k) == "string" and k:match("^%u") then return function() end end
		return nil
	end })
end

-- WHAT: A stand-in frame that also keeps its picture, colour, paleness and height, as do the ones made on it.
--       `each`, if given, is called with every frame made.
-- WHY:  The card pages show by those who owns a card and what can be chosen. Real pages make frames on frames, so a test
--       that listens to events or counts frames needs to see each one.
function H.CardFrame(each)
	local f = H.Frame()
	rawset(f, "SetTexture", function(self, t) self.texture = t end)
	rawset(f, "SetColorTexture", function(self, r, g, b) self.colour = r .. "," .. g .. "," .. b end)
	rawset(f, "SetTextColor", function(self, r, g, b) self.colour = r .. "," .. g .. "," .. b end)
	rawset(f, "SetAlpha", function(self, a) self.alpha = a end)
	rawset(f, "SetHeight", function(self, h) self.height = h end)
	rawset(f, "CreateTexture", function() return H.CardFrame(each) end)
	rawset(f, "CreateFontString", function() return H.CardFrame(each) end)
	if each then each(f) end
	return f
end

-- WHAT: A value the game hides (12.x): comparing, reading, joining or printing it is an error. issecretvalue must be
--       stubbed by the test. WHY: A hidden value may only be given to the game's own check, and the test must notice more.
function H.Hidden()
	local function No(what) return function() error(what .. " a hidden value") end end
	return setmetatable({}, { __eq = No("compared"), __index = No("read"), __concat = No("joined"), __tostring = No("printed") })
end

-- WHAT: A set as the catalogue makes it, with `n` items (5 when nil), `have` of them collected, all of one level.
-- WHY:  The card tests need many, and only these fields matter to a card.
function H.CardSet(key, name, armor, level, have, n)
	n = n or 5
	local s = { key = key, name = name, total = n, collected = have, armor = armor, minLevel = level, maxLevel = level, pieces = {} }
	for i = 1, n do s.pieces[i] = { id = level * 100 + i, e = "CHEST", ap = i, rl = level, c = 4, sc = armor } end
	return s
end

-- WHAT: A looser stand-in frame: keeps text, scripts, enabled and shown state; any other method returns a new one.
-- WHY:  The Community and Season pages build many nested widgets; only their texts and states are checked.
function H.Fake()
	local o = { scripts = {} }
	return setmetatable(o, { __index = function(_, k)
		if k == "SetText" then return function(self, t) self.text = t end end
		if k == "GetText" then return function(self) return self.text or "" end end
		if k == "SetScript" then return function(self, n, fn) self.scripts[n] = fn end end
		if k == "SetEnabled" then return function(self, on) self.enabled = on end end
		if k == "SetShown" then return function(self, on) self.shown = on end end
		return function() return H.Fake() end
	end })
end

-- WHAT: The chat functions Comms.lua calls: addon messages, the player's name, and the channel calls.
--       `name` is the player's name, or a function giving it (so a test can change who it is).
-- WHY:  Four tests load the real Comms.lua; the stubs are the same in each.
function H.StubChat(name)
	C_ChatInfo = { SendAddonMessage = function() return 0 end }
	GetUnitName = type(name) == "function" and name or function() return name end
	JoinTemporaryChannel = function() end
	GetChannelName = function() return 0 end
	LeaveChannelByName = function() end
end

-- WHAT: C_Timer whose After keeps each callback; returns the list and a function running (and clearing) them.
-- WHY:  Tests fire delayed sends and redraws when they choose; the list is cleared in place so `#timers` stays live.
function H.StubTimers()
	local timers = {}
	C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end, NewTicker = function() end }
	local function Run()
		local t = {}
		for i, fn in ipairs(timers) do t[i] = fn; timers[i] = nil end
		for _, fn in ipairs(t) do fn() end
	end
	return timers, Run
end

-- WHAT: The four Archer's pieces (leather, levels 30-33; jerkin and boots owned) at item IDs `id`..`id`+3 with
--       appearances `ap`..`ap`+3, added to `into` (a new table when nil).
-- WHY:  The set page, the Wardrobe and the Album tests use the same small sets.
function H.Archer(into, id, ap)
	into = into or {}
	into[id] = { n = "Archer's Jerkin", e = "CHEST", c = 4, sc = 2, il = 38, rl = 33, ap = ap, k = 2, from = { "World Drop > Leather" } }
	into[id + 1] = { n = "Archer's Gloves", e = "HAND", c = 4, sc = 2, il = 35, rl = 30, ap = ap + 1, k = 0 }
	into[id + 2] = { n = "Archer's Belt", e = "WAIST", c = 4, sc = 2, il = 35, rl = 30, ap = ap + 2, k = 0 }
	into[id + 3] = { n = "Archer's Boots", e = "FEET", c = 4, sc = 2, il = 36, rl = 31, ap = ap + 3, k = 2 }
	return into
end

-- WHAT: The four Disciple's pieces (cloth, level 10; gloves owned), laid out like H.Archer.
function H.Disciple(into, id, ap)
	into = into or {}
	into[id] = { n = "Disciple's Gloves", e = "HAND", c = 4, sc = 1, il = 10, rl = 10, ap = ap, k = 2 }
	into[id + 1] = { n = "Disciple's Boots", e = "FEET", c = 4, sc = 1, il = 10, rl = 10, ap = ap + 1, k = 0 }
	into[id + 2] = { n = "Disciple's Robe", e = "ROBE", c = 4, sc = 1, il = 10, rl = 10, ap = ap + 2, k = 0 }
	into[id + 3] = { n = "Disciple's Belt", e = "WAIST", c = 4, sc = 1, il = 10, rl = 10, ap = ap + 3, k = 0 }
	return into
end

return H
