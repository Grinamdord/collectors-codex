-- WHAT: Loads one addon file with every WoW API stubbed by a do-anything object and reports every global it writes.
-- WHY:  "Blocked from an action" errors usually come from taint, and the common cause is an accidental global.
--       (Copied from Global Alt Helper's tests; the shared namespace also falls back to the stand-in here, because
--       each file is loaded alone and some call helpers an earlier file defines, e.g. ns.RegisterPage.)
local stub
local function newStub()
	return setmetatable({}, {
		__index = function() return stub end,
		-- WHAT: Calling the stand-in returns the stand-in. WHY: CreateFrame() must give something to call methods on.
		__call = function() return stub end,
		__concat = function() return "" end,
	})
end
stub = newStub()
local real = {}
for k, v in pairs(_G) do real[k] = v end
local writes = {}
-- WHAT: The saved data global and the /codex command's global are meant to be written.
local allowed = { CollectorsCodexDB = true, SLASH_COLLECTORSCODEX1 = true }
setmetatable(_G, {
	__index = function(_, k) return stub end,
	__newindex = function(t, k, v)
		if not allowed[k] and not real[k] then writes[#writes + 1] = tostring(k) end
		rawset(t, k, v)
	end,
})
local chunk = assert(loadfile(ADDON_FILE))
local ns = setmetatable({}, { __index = function() return stub end })
local ok, err = pcall(chunk, "CollectorsCodex", ns)
print("load: " .. (ok and "ok" or tostring(err)))
print("globals written: " .. (#writes > 0 and table.concat(writes, ", ") or "none"))
