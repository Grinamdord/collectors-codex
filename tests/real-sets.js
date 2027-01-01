// WHAT: Real-data pass for the set catalogue: builds the sets from this computer's saved GlobalAltHelper.lua with the
//       Codex's SetCatalogue.lua (run in fengari) and with Global Alt Helper's own web/sets.js, in both counting modes,
//       and checks they agree set by set (key, pieces, total, collected). Prints the set count at the default minimum.
// Usage: node tests/real-sets.js <path to GlobalAltHelper.lua> [path to GAH's web folder]
//        (tests/run-all.js --real finds both itself, so no account folder name is written in the repo.)
// WHY:  "Grouping follows GAH's Sets page rules so both addons agree" (PRD-001). The Lua copy can drift from sets.js
//       when either changes; this is what notices. The saved file is private and only on the owner's computer, so the
//       pass is optional.
const fs = require('fs');
const path = require('path');
const { lua, lauxlib, lualib, to_luastring } = require('fengari');

const [savedFile, gahWeb] = process.argv.slice(2);
if (!savedFile || !fs.existsSync(savedFile)) { console.log('ERROR no saved file given'); process.exit(1); }
const ADDON = path.join(__dirname, '..', 'addon', 'CollectorsCodex');
let fails = 0, passes = 0;
// WHAT: Same check/summary shape as the Lua tests. WHY: run-all.js reads the "N passed, M failed" line.
function check(name, cond, detail) {
	if (cond) passes++; else { fails++; console.log('FAIL ' + name + (detail !== undefined ? ': ' + detail : '')); }
}

// WHAT: Runs one Lua chunk in a fresh fengari state after a prelude, and returns the string it returns.
// WHY:  Every block below needs the same state, the saved file and a namespace with Core.lua's shared helpers (the
//       pages use ns.C, ns.SafeText ... as in the game, where Core.lua loads first); one copy (#34).
const fwd = p => p.replace(/\\/g, '/');
function runLua(script) {
	const L = lauxlib.luaL_newstate();
	lualib.luaL_openlibs(L);
	const prelude = `
		dofile("${fwd(savedFile)}")
		-- WHAT: A namespace with Core.lua loaded, then the given fields. WHY: Core makes a frame and a slash command.
		function NS(fields)
			local ns, cf = {}, CreateFrame
			CreateFrame = function() return setmetatable({}, { __index = function() return function() end end }) end
			SlashCmdList = SlashCmdList or {}
			assert(loadfile("${fwd(ADDON)}/Core.lua"))("CollectorsCodex", ns)
			CreateFrame = cf
			for k, v in pairs(fields or {}) do ns[k] = v end
			return ns
		end
	`;
	if (lauxlib.luaL_dostring(L, to_luastring(prelude + script)) !== lua.LUA_OK) throw new Error(lua.lua_tojsstring(L, -1));
	return lua.lua_tojsstring(L, -1);
}

// WHAT: Runs SetCatalogue.lua on the saved file in fengari and returns one "key|pieces|total|collected" line per set.
// WHY:  The addon file runs exactly as written (no JS rewrite of it), on the same data sets.js sees.
function luaSets(mode, minPieces) {
	const script = `
		local ns = NS()
		assert(loadfile("${fwd(path.join(ADDON, 'SetCatalogue.lua'))}"))("CollectorsCodex", ns)
		local cat = ns.SetCatalogue.Build(GlobalAltHelper.itemDB.items, { mode = "${mode}", minPieces = ${minPieces} })
		local out = {}
		for _, s in ipairs(cat.sets) do out[#out + 1] = s.key .. "|" .. #s.pieces .. "|" .. s.total .. "|" .. s.collected end
		return table.concat(out, "\\n")`;
	return runLua(script).split('\n').filter(Boolean);
}

// WHAT: The same lines from GAH's sets.js, with the same minimum size applied to its named sets.
function jsSets(mode, minPieces) {
	const P = require(path.join(gahWeb, 'lua-parse.js'));
	const S = require(path.join(gahWeb, 'sets.js'));
	const db = P.parseSavedVariables(fs.readFileSync(savedFile, 'utf8')).GlobalAltHelper;
	S.setMode(mode);
	return S.buildSets(db.itemDB.items).filter(s => s.bonus || s.pieces.length >= minPieces)
		.map(s => `${s.key}|${s.pieces.length}|${s.total}|${s.collected}`);
}

// WHAT: Compared at the default minimum (3, since #16) and at the old 4. WHY: Both sizes are a /codex setsize away,
//       and GAH's Sets page must agree at either.
const counts = {}; // WHAT: How many sets each of them gave. WHY: The last check compares two; building them again takes seconds.
for (const mode of ['looks', 'items']) {
	for (const min of [3, 4]) {
		const mine = luaSets(mode, min);
		counts[`${mode} ${min}`] = mine.length;
		console.log(min === 3 ? `${mode}: ${mine.length} sets at the default minimum (3)` : `${mode}: ${mine.length} sets at size 4`);
		check(`${mode} at ${min}: some sets built`, mine.length > 0);
		if (!gahWeb) continue;
		const theirs = jsSets(mode, min);
		const a = new Set(mine), b = new Set(theirs);
		const onlyMine = mine.filter(x => !b.has(x)), onlyTheirs = theirs.filter(x => !a.has(x));
		check(`${mode} at ${min}: same sets as GAH's Sets page`, onlyMine.length === 0 && onlyTheirs.length === 0,
			`only Codex: ${onlyMine.slice(0, 5).join(', ')} / only GAH: ${onlyTheirs.slice(0, 5).join(', ')}`);
	}
}
// WHAT: The Album's level groups on the real sets: each set in exactly one group (incident-004). Prints the sizes.
// WHY:  A set spanning two ranges once showed in both; the groups' sizes must add up to the whole Album.
{
	const script = `
		local ns = NS({ RegisterPage = function() end })
		for _, f in ipairs({ "SetCatalogue.lua", "Zones.lua", "Album.lua" }) do
			assert(loadfile("${fwd(ADDON)}/" .. f))("CollectorsCodex", ns)
		end
		local cat = ns.SetCatalogue.Build(GlobalAltHelper.itemDB.items, { mode = "looks", minPieces = 3 })
		local sizes, sum = {}, 0
		for i = 1, #ns.Zones.Ranges() do
			local n = #ns.Album.Filter(cat.sets, { armor = "all", level = i, show = "all" })
			sizes[i] = n; sum = sum + n
		end
		return #cat.sets .. "|" .. sum .. "|" .. table.concat(sizes, ",")`;
	const [all, sum, sizes] = runLua(script).split('|');
	console.log(`level groups (1-10 ... 51-60): ${sizes} sets`);
	check('every set in exactly one level group', all === sum, `${sum} placed of ${all}`);
}
// WHAT: The Here page's lists (issue #7) on the real sets for a levelling zone and a dungeon. Prints the counts.
// WHY:  Shows the zone matching works on GAH's real source paths: Westfall should list world-drop sets of its levels,
//       and Scholomance (a dungeon, no level range) the sets with a piece from it.
{
	const script = `
		-- WHAT: Do-nothing frames. WHY: Here.lua makes its zone-event frame when it loads.
		local function Stub() return setmetatable({}, { __index = function() return function() end end }) end
		CreateFrame = Stub
		local ns = NS({ RegisterPage = function() end, InitDB = function() return { sets = { minPieces = 3 } } end })
		for _, f in ipairs({ "SetCatalogue.lua", "Zones.lua", "Album.lua", "SetPage.lua", "Here.lua" }) do
			assert(loadfile("${fwd(ADDON)}/" .. f))("CollectorsCodex", ns)
		end
		local cat = ns.SetCatalogue.Build(GlobalAltHelper.itemDB.items, { mode = "looks", minPieces = 3 })
		local out = {}
		for _, z in ipairs({ "Westfall", "Scholomance" }) do
			local lo, hi = ns.Zones.Range(z)
			local r = ns.Here.Lookup(cat.sets, z, "", "looks", lo, hi)
			local missing = 0
			for _, e in ipairs(r.named) do missing = missing + #e.missing end
			out[#out + 1] = z .. "," .. #r.named .. "," .. #r.level .. "," .. missing
		end
		return table.concat(out, "|")`;
	const zones = runLua(script).split('|').map(z => z.split(','));
	console.log('here: ' + zones.map(([z, n, l]) => `${z} ${n} from here, ${l} world-drop`).join('; '));
	const [, , westLevel] = zones[0], [, scholoNamed, scholoLevel, scholoMissing] = zones[1];
	check('here: Westfall lists world-drop sets of its levels', Number(westLevel) > 0, westLevel);
	check('here: Scholomance lists its own sets, with no level list', Number(scholoNamed) > 0 && scholoLevel === '0'
		&& Number(scholoMissing) >= 0, `${scholoNamed} ${scholoLevel}`);
}
// WHAT: The luck score's reach (issue #9) on the real data: how many set pieces ATT lists under a named rare or boss,
//       and the biggest loot list (the most expected kills). Prints the counts.
// WHY:  Shows the path rules find real rares and bosses in GAH's saved ATT paths, and that the expected numbers look sane.
{
	const script = `
		-- WHAT: Do-nothing frames. WHY: Luck.lua makes its loot-window frame when it loads.
		CreateFrame = function() return setmetatable({}, { __index = function() return function() end end }) end
		local ns = NS({ RegisterPage = function() end, InitDB = function() return { sets = { minPieces = 3 } } end })
		for _, f in ipairs({ "SetCatalogue.lua", "Luck.lua" }) do assert(loadfile("${fwd(ADDON)}/" .. f))("CollectorsCodex", ns) end
		local items = GlobalAltHelper.itemDB.items
		local sizes = ns.Luck.ListSizes(items)
		local cat = ns.SetCatalogue.Build(items, { mode = "looks", minPieces = 3 })
		local pieces, biggest = 0, 0
		for _, s in ipairs(cat.sets) do
			for _, p in ipairs(s.pieces) do
				local it, mob = items[p.id], false
				for _, line in ipairs(it and it.from or {}) do
					if ns.Luck.MobOf(line) then mob = true; biggest = math.max(biggest, ns.Luck.Expected(line, sizes)) end
				end
				if mob then pieces = pieces + 1 end
			end
		end
		return pieces .. "," .. biggest`;
	const [pieces, biggest] = runLua(script).split(',').map(Number);
	console.log(`luck: ${pieces} set pieces from a named rare or boss; biggest loot list ${biggest} items`);
	check('luck: some set pieces come from a named rare or boss', pieces > 0, pieces);
}
// WHAT: The free roll on the real sets (issue #4): every collected set piece with a look gets exactly one grade, and
//       nothing else does. Prints how many were graded and the finished sets' editions.
// WHY:  PRD-001 testing decisions: "an optional pass on the owner's real saved data checks ... that every collected set
//       piece gets a free roll". Grades go into a throwaway table here; the real saved data is never written.
{
	const script = `
		local db = { created = 1796608304 }
		time = os.time
		local ns = NS({ InitDB = function() return db end, RegisterPage = function() end })
		for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "Card.lua" }) do
			assert(loadfile("${fwd(ADDON)}/" .. f))("CollectorsCodex", ns)
		end
		local cat = ns.SetCatalogue.Build(GlobalAltHelper.itemDB.items, { mode = "looks", minPieces = 3 })
		local want, nWant = {}, 0
		for _, s in ipairs(cat.sets) do
			for _, p in ipairs(s.pieces) do
				if p.ap ~= nil and (p.k == 1 or p.k == 2) and not want[p.id] then want[p.id] = true; nWant = nWant + 1 end
			end
		end
		-- WHAT: Any scan time will do. WHY: It only says the scan finished (#46).
		local n = ns.Grades.FreeRoll(cat, 1)
		local missing, extra = 0, 0
		for id in pairs(want) do if not db.grades.pieces[id] then missing = missing + 1 end end
		for id in pairs(db.grades.pieces) do if not want[id] then extra = extra + 1 end end
		local ed = { Bronze = 0, Silver = 0, Gold = 0, Masterwork = 0 }
		local finished = 0
		for _, s in ipairs(cat.sets) do
			local g = ns.Grades.SetGrade(s, db.grades.pieces, "looks")
			if g.edition then ed[g.edition] = ed[g.edition] + 1; finished = finished + 1 end
		end
		-- WHAT: The Collector's Card (issue #6) on the same grades. WHY: Checks the card counts the same finished sets as
		--       the editions above, and that its chat line fits the chat box and stays plain text on real set names.
		local m = ns.Card.Model(cat.sets, function(s) return ns.Grades.SetGrade(s, db.grades.pieces, "looks") end, db.grades.pieces)
		local line = ns.Card.ChatLine(m.rank, m.score, m.summary, m.best)
		local card = m.score .. "," .. m.rank.rank .. "," .. m.rank.title .. "," .. m.summary.finished .. "," .. #m.best
			.. "," .. #line .. "," .. (line:find("|", 1, true) and "pipe" or "plain")
		return n .. "|" .. nWant .. "|" .. missing .. "|" .. extra .. "|" .. finished .. "|"
			.. ed.Bronze .. "," .. ed.Silver .. "," .. ed.Gold .. "," .. ed.Masterwork .. "|" .. tostring(ns.Grades.FreeRoll(cat, 1))
			.. "|" .. card .. "|" .. #cat.sets .. "|" .. #ns.SetCatalogue.DropEmpty(cat).sets .. "|" .. (function()
				-- WHAT: Listed sets that count nothing. WHY: The Album must have none (#46, incident-008).
				local n = 0
				for _, s in ipairs(cat.sets) do if s.total == 0 then n = n + 1 end end
				return n
			end)()`;
	const [n, want, missing, extra, finished, eds, again, card, scanSets, listed, empty] = runLua(script).split('|');
	console.log(`listed: ${listed} of ${scanSets} scan sets have something to collect`);
	check('every listed set has something to collect', empty === '0', `${empty} listed with nothing to collect`);
	console.log(`free roll: ${n} collected set pieces graded; finished sets ${finished} (Bronze, Silver, Gold, Masterwork: ${eds})`);
	// WHAT: The card's numbers on the real data. WHY: Shows the score and rank the owner should see in game.
	const [score, rank, title, cardFinished, best, lineLen, plain] = card.split(',');
	console.log(`card: ${score} points, rank ${rank} ${title}, ${best} best sets, chat line ${lineLen} characters`);
	check('card counts the finished sets', cardFinished === finished, `${cardFinished} vs ${finished}`);
	check('card chat line fits and is plain text', Number(lineLen) <= 255 && plain === 'plain', `${lineLen} ${plain}`);
	check('free roll grades every collected set piece once', n === want && missing === '0' && extra === '0',
		`${n} graded, ${want} collected, ${missing} missing, ${extra} extra`);
	check('free roll runs only once', again === 'nil');
}
// WHAT: The cards (#53) on the real sets: how many finished sets give one, that every set of five or more items has a
//       person, how many sets each shared person stands for (#55), and that every person of a single set belongs to a set of this game that is big enough. Prints the counts.
// WHY:  A mistyped set key would never show its painting, and nothing in the game would say so.
{
	const script = `
		local ns = NS()
		ns.RegisterPage = function() end -- WHAT: No window here. WHY: Album.lua registers its page when it loads.
		for _, f in ipairs({ "SetCatalogue.lua", "Grades.lua", "Zones.lua", "Album.lua", "People.lua", "CardRules.lua" }) do assert(loadfile("${fwd(ADDON)}/" .. f))("CollectorsCodex", ns) end
		local cat = ns.SetCatalogue.Build(GlobalAltHelper.itemDB.items, { mode = "looks", minPieces = 3 })
		local size, cards, bare, bad, uses = {}, 0, 0, {}, {}
		for _, s in ipairs(cat.sets) do
			size[s.key] = #s.pieces
			if ns.People.GivesCard(s) then cards = cards + 1 end
			if ns.People.BigEnough(s) then
				local p = ns.People.Of(s)
				if not p then bare = bare + 1 elseif p.shared then uses[p] = (uses[p] or 0) + 1 end
			end
		end
		for key in pairs(ns.People.LIST) do if (size[key] or 0) < ns.People.MIN_ITEMS then bad[#bad + 1] = key end end
		-- WHAT: Every real set's numbers: the right total for its cost, each side 1 to 10, and a hash of all of them.
		local wrong, all = {}, {}
		for _, s in ipairs(cat.sets) do
			local c, sum, ok = ns.CardRules.Of(s.key, ns.Album.SetLevel(s), s.armor), 0, true
			for i = 1, 4 do sum = sum + c.sides[i]; ok = ok and c.sides[i] >= 1 and c.sides[i] <= 10 end
			if not ok or sum ~= ns.CardRules.TOTALS[c.cost] then wrong[#wrong + 1] = s.key end
			all[table.concat(c.sides, "-")] = true
		end
		local kinds = 0; for _ in pairs(all) do kinds = kinds + 1 end
		local least, most = math.huge, 0
		for _, p in ipairs(ns.People.SHARED) do least, most = math.min(least, uses[p] or 0), math.max(most, uses[p] or 0) end
		return least .. "|" .. most .. "|" .. cards .. "|" .. bare .. "|" .. table.concat(bad, ", ") .. "|" .. table.concat(wrong, ", ") .. "|" .. kinds`;
	const [least, most, cards, bare, bad, wrong, kinds] = runLua(script).split('|');
	console.log(`card people: ${cards} cards from finished sets; each shared person stands for ${least} to ${most} sets`);
	check('every set of five or more items has a person', bare === '0', bare);
	check('every shared person is used', Number(least) > 0, least);
	console.log(`card numbers: ${kinds} different sets of four numbers`);
	check('every real set has the numbers its cost allows', wrong === '', wrong);
	check('every person on a card belongs to a real set of five or more items', bad === '', bad);
}
// WHAT: The build paused at every 50th step (#45) against the one-frame build, on the real items: every field of every
//       set and piece. WHY: Players get the split build, and the comparison with sets.js above only covers the other one.
//       Every 50th gives well over 1,000 stops; stopping at all 90,000 steps takes fengari minutes and shows no more.
{
	const script = `
		local ns = NS()
		for _, f in ipairs({ "GahBridge.lua", "SetCatalogue.lua" }) do assert(loadfile("${fwd(ADDON)}/" .. f))("CollectorsCodex", ns) end
		local function Dump(v)
			if type(v) ~= "table" then return tostring(v) end
			local keys, out = {}, {}
			for k in pairs(v) do keys[#keys + 1] = k end
			table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
			for i, k in ipairs(keys) do out[i] = tostring(k) .. "=" .. Dump(v[k]) end
			return "{" .. table.concat(out, ",") .. "}"
		end
		local function Build(pause)
			return ns.SetCatalogue.Build(ns.GahBridge.Items(nil, pause), { mode = "looks", minPieces = 3, pause = pause })
		end
		local calls, stops, split = 0, 0, nil
		local co = coroutine.create(function()
			return Build(function() calls = calls + 1; if calls % 50 == 0 then coroutine.yield() end end)
		end)
		repeat
			local ok, res = coroutine.resume(co)
			assert(ok, res)
			if coroutine.status(co) == "dead" then split = res else stops = stops + 1 end
		until split
		return stops .. "|" .. #split.sets .. "|" .. tostring(Dump(split) == Dump(Build()))`;
	const [stops, count, same] = runLua(script).split('|');
	console.log(`split build: ${count} sets, paused ${stops} times`);
	check('the split build gives the same sets as the one-frame build', same === 'true');
}
// WHAT: The minimum size moves the count. WHY: Proves the setting is applied (3 keeps more sets than 4).
check('minimum 3 keeps more sets than 4', counts['looks 3'] > counts['looks 4']);
console.log(`${passes} passed, ${fails} failed`);
