// WHAT: Runs every test: the addon's Lua tests (tests/lua/test-*.lua, each against its addon file) and the
//       accidental-globals check on every file the .toc loads. Prints one line per test and a summary; exits 1 if
//       anything failed.
// Usage: node tests/run-all.js
// WHY:  One command before every commit and release (same shape as Global Alt Helper's runner).
const { spawnSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const ADDON = path.join(ROOT, 'addon', 'CollectorsCodex');

// WHAT: The addon file each Lua test loads (run.js sets it as ADDON_FILE).
// WHY:  Explicit, so a new test without a mapping fails loudly instead of being skipped.
const LUA_TESTS = {
	'test-core.lua': 'Core.lua', 'test-gahbridge.lua': 'GahBridge.lua', 'test-roster.lua': 'Roster.lua',
	'test-window.lua': 'Window.lua', 'test-minimap.lua': 'Minimap.lua',
};
// WHAT: Globals each addon file is meant to create, besides those check-globals.lua always allows.
// WHY:  Anything else a file writes is an accidental global, which taints Blizzard's UI ("blocked from an action").
const ALLOWED_GLOBALS = {
	// WHAT: The AddOns-list (addon compartment) hooks the .toc names in its AddonCompartmentFunc* lines.
	'Core.lua': ['CollectorsCodex_OnCompartmentClick', 'CollectorsCodex_OnCompartmentEnter', 'CollectorsCodex_OnCompartmentLeave'],
};

const results = [];
// WHAT: Runs one test and judges it: a non-zero exit, a "FAIL" line, an ERROR line, or "N failed" with N > 0 fails it.
function run(label, args) {
	const r = spawnSync(process.execPath, args, { cwd: ROOT, encoding: 'utf8' });
	const out = (r.stdout || '') + (r.stderr || '');
	const m = out.match(/(\d+) passed, (\d+) failed/);
	const failed = r.status !== 0 || /^FAIL/m.test(out) || /^ERROR/m.test(out) || !m || Number(m[2]) > 0;
	results.push({ label, failed, summary: m ? m[0] : 'no summary', out });
}

const runner = path.join(__dirname, 'lua', 'run.js');
for (const f of fs.readdirSync(path.join(__dirname, 'lua')).filter(f => /^test-.*\.lua$/.test(f)).sort()) {
	const target = LUA_TESTS[f];
	if (!target) { results.push({ label: 'lua/' + f, failed: true, summary: 'no addon file mapped in run-all.js', out: '' }); continue; }
	run('lua/' + f, [runner, f, path.join(ADDON, target)]);
}

// WHAT: Accidental-globals check on every Lua file the .toc loads.
// WHY:  Reading the .toc means a new file is checked without editing this script.
const toc = fs.readFileSync(path.join(ADDON, 'CollectorsCodex.toc'), 'utf8');
for (const file of toc.split(/\r?\n/).map(l => l.trim()).filter(l => /^[^#].*\.lua$/.test(l))) {
	const r = spawnSync(process.execPath, [runner, 'check-globals.lua', path.join(ADDON, file)], { cwd: ROOT, encoding: 'utf8' });
	const out = (r.stdout || '') + (r.stderr || '');
	const load = (out.match(/^load: (.*)$/m) || [])[1];
	const written = ((out.match(/^globals written: (.*)$/m) || [])[1] || '').trim();
	const extra = written === 'none' ? [] : written.split(', ').filter(g => !(ALLOWED_GLOBALS[file] || []).includes(g));
	const failed = load !== 'ok' || extra.length > 0;
	results.push({ label: 'globals ' + file, failed, summary: load !== 'ok' ? 'load: ' + load : extra.length ? 'unexpected: ' + extra.join(', ') : 'none', out });
}

for (const r of results) console.log((r.failed ? 'FAIL ' : 'ok   ') + r.label.padEnd(28) + r.summary);
const bad = results.filter(r => r.failed);
for (const r of bad) console.log('\n---- ' + r.label + '\n' + r.out.trim());
console.log(`\n${results.length - bad.length} of ${results.length} passed`);
process.exit(bad.length ? 1 : 0);
