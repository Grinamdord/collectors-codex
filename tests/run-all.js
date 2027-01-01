// WHAT: Runs every test: the addon's Lua tests (tests/lua/test-*.lua, each against its addon file) and the
//       accidental-globals check on every file the .toc loads. Prints one line per test and a summary; exits 1 if
//       anything failed.
// Usage: node tests/run-all.js            fixtures only (works anywhere)
//        node tests/run-all.js --real     also the real-data pass on this computer's saved GlobalAltHelper.lua
// WHY:  One command before every commit and release (same shape as Global Alt Helper's runner). --real finds the
//       saved file by looking through the account folders, so no account folder name is written in the repo (public).
const { spawn } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const ADDON = path.join(ROOT, 'addon', 'CollectorsCodex');

// WHAT: The addon file each Lua test loads (run.js sets it as ADDON_FILE).
// WHY:  Explicit, so a new test without a mapping fails loudly instead of being skipped.
const LUA_TESTS = {
	'test-core.lua': 'Core.lua', 'test-gahbridge.lua': 'GahBridge.lua', 'test-roster.lua': 'Roster.lua',
	'test-window.lua': 'Window.lua', 'test-minimap.lua': 'Minimap.lua', 'test-setcatalogue.lua': 'SetCatalogue.lua',
	'test-album.lua': 'Album.lua', 'test-attbridge.lua': 'AttBridge.lua', 'test-zones.lua': 'Zones.lua',
	'test-toast.lua': 'Toast.lua', 'test-setpage.lua': 'SetPage.lua', 'test-grades.lua': 'Grades.lua',
	'test-tracker.lua': 'Tracker.lua', 'test-card.lua': 'Card.lua', 'test-here.lua': 'Here.lua',
	'test-wardrobe.lua': 'Wardrobe.lua', 'test-luck.lua': 'Luck.lua',
	'test-comms.lua': 'Comms.lua', 'test-cardview.lua': 'CardView.lua',
	'test-records.lua': 'Records.lua', 'test-calendar.lua': 'Calendar.lua', 'test-community.lua': 'Community.lua', 'test-season.lua': 'Season.lua',
	'test-settings.lua': 'Settings.lua', 'test-transmogsets.lua': 'TransmogSets.lua', 'test-retail.lua': 'Community.lua',
	'test-setbuild.lua': 'Album.lua', 'test-cards.lua': 'Cards.lua', 'test-cardrules.lua': 'CardRules.lua', 'test-cardmatch.lua': 'CardMatch.lua', 'test-cardtable.lua': 'CardTable.lua', 'test-cardhand.lua': 'CardHand.lua', 'test-cardhelp.lua': 'CardHelp.lua', 'test-cardnpcs.lua': 'CardNpcs.lua', 'test-carddrop.lua': 'CardDrop.lua', 'test-realmdata.lua': 'Core.lua', 'test-twoplayers.lua': 'Comms.lua', 'test-cardgame.lua': 'Cards.lua',
};
// WHAT: Globals each addon file is meant to create, besides those check-globals.lua always allows.
// WHY:  Anything else a file writes is an accidental global, which taints Blizzard's UI ("blocked from an action").
const ALLOWED_GLOBALS = {
	// WHAT: The AddOns-list (addon compartment) hooks the .toc names in its AddonCompartmentFunc* lines.
	'Core.lua': ['CollectorsCodex_OnCompartmentClick', 'CollectorsCodex_OnCompartmentEnter', 'CollectorsCodex_OnCompartmentLeave'],
};

const results = [];
// WHAT: Every picture the Cards tab can ask for exists, as a JPEG or PNG whose sides are powers of two, and none is spare.
// WHY:  The game shows a missing or odd-sized picture as a green square and says nothing (PRD-004 #53).
{
	const dir = path.join(ADDON, 'media', 'cards'), have = fs.readdirSync(dir), want = [];
	const people = ['People.lua', 'CardNpcs.lua'].map(f => fs.readFileSync(path.join(ADDON, f), 'utf8')).join('\n');
	for (const m of people.matchAll(/art = "([^"]+)"/g)) want.push(m[1] + '.jpg');
	for (const a of ['cloth', 'leather', 'mail', 'plate', 'any']) want.push(`body-${a}.jpg`, `badge-${a}.png`);
	want.push('body-character.jpg', 'badge-character.png', 'stone-character.png');
	for (const e of ['bronze', 'silver', 'gold', 'masterwork', 'character']) want.push(`frame-${e}.png`, `tile-${e}.png`, `coin-${e}.png`);
	// WHAT: No stone-masterwork: that edition raises every side, so its stones are all green.
	want.push('stone-bronze.png', 'stone-silver.png', 'stone-gold.png', 'stone-raised.png');
	// WHAT: Width and height from the file's own header (PNG: fixed place; JPEG: its frame segment).
	const size = b => {
		if (b.readUInt32BE(0) === 0x89504e47) return [b.readUInt32BE(16), b.readUInt32BE(20)];
		for (let i = 2; b[0] === 0xff && b[1] === 0xd8 && i < b.length; i += 2 + b.readUInt16BE(i + 2)) if (b[i + 1] >= 0xc0 && b[i + 1] <= 0xc2) return [b.readUInt16BE(i + 7), b.readUInt16BE(i + 5)];
		return [0, 0];
	};
	const bad = want.filter(f => !have.includes(f)).map(f => 'missing ' + f).concat(have.filter(f => !want.includes(f)).map(f => 'spare ' + f));
	for (const f of have) if (size(fs.readFileSync(path.join(dir, f))).some(n => n < 1 || n & (n - 1))) bad.push('size ' + f);
	results.push({ label: 'card pictures', failed: bad.length > 0, summary: bad.length ? bad.join(', ') : `${have.length} pictures`, out: '' });
}
// WHAT: Plans one process. Its result gets its place in the list now and is filled in by judge(status, out) at its end;
//       until then it counts as failed.
// WHY:  Several run at once and end in any order, but the list reads the same every time.
const jobs = [];
function plan(label, args, judge) {
	const result = { label, failed: true, summary: 'did not finish', out: '' };
	results.push(result);
	jobs.push({ args, done: (status, out) => Object.assign(result, { out }, judge(status, out)) });
	return result;
}
// WHAT: Runs one job; `status` is the exit code, or null when it couldn't start or was stopped.
function start(job) {
	return new Promise(resolve => {
		const p = spawn(process.execPath, job.args, { cwd: ROOT });
		let out = '', err = '';
		p.stdout.setEncoding('utf8').on('data', d => out += d);
		p.stderr.setEncoding('utf8').on('data', d => err += d);
		const end = (status, more) => { job.done(status, out + err + more); resolve(); };
		p.on('error', e => end(null, 'ERROR ' + e.message));
		p.on('close', status => end(status, ''));
	});
}
// WHAT: Plans one test and judges it: a non-zero exit, a "FAIL" line, an ERROR line, or "N failed" with N > 0 fails it.
function run(label, args) {
	return plan(label, args, (status, out) => {
		const m = out.match(/(\d+) passed, (\d+) failed/);
		const failed = status !== 0 || /^FAIL/m.test(out) || /^ERROR/m.test(out) || !m || Number(m[2]) > 0;
		return { failed, summary: m ? m[0] : 'no summary' };
	});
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
	plan('globals ' + file, [runner, 'check-globals.lua', path.join(ADDON, file)], (_, out) => {
		const load = (out.match(/^load: (.*)$/m) || [])[1];
		const written = ((out.match(/^globals written: (.*)$/m) || [])[1] || '').trim();
		const extra = written === 'none' ? [] : written.split(', ').filter(g => !(ALLOWED_GLOBALS[file] || []).includes(g));
		const failed = load !== 'ok' || extra.length > 0;
		return { failed, summary: load !== 'ok' ? 'load: ' + load : extra.length ? 'unexpected: ' + extra.join(', ') : 'none' };
	});
}

// WHAT: Core.lua's version must equal the .toc's. WHY: The release zip is named after the .toc, but the window title and
//       the saved data use Core's copy; a release was once built with only one of them raised (incident-007).
const tocVersion = (toc.match(/^## Version:\s*(\S+)/m) || [])[1];
const coreVersion = (fs.readFileSync(path.join(ADDON, 'Core.lua'), 'utf8').match(/^ns\.VERSION = "([^"]+)"/m) || [])[1];
results.push({ label: 'version', failed: !tocVersion || tocVersion !== coreVersion,
	summary: `.toc ${tocVersion}, Core.lua ${coreVersion}`, out: '' });

// WHAT: The real saved file for --real: the first GlobalAltHelper.lua under a WoW install's account folders.
// WHY:  Same search as Global Alt Helper's runner; the account folder is found, never written down.
function findSaved() {
	const roots = ['C:\\Program Files (x86)\\World of Warcraft', 'C:\\Program Files\\World of Warcraft'];
	for (const root of roots) {
		const acc = path.join(root, '_forever_', 'WTF', 'Account');
		if (!fs.existsSync(acc)) continue;
		for (const a of fs.readdirSync(acc)) {
			const f = path.join(acc, a, 'SavedVariables', 'GlobalAltHelper.lua');
			if (fs.existsSync(f)) return f;
		}
	}
	return null;
}

// WHAT: --real: the set catalogue on the real saved file, compared with GAH's own sets.js (GAH_WEB, else a
//       GlobalAltHelper checkout beside this repository; without it only the set count is reported).
// WHY:  Optional: the saved file is private and exists only on the owner's computer.
let real;
if (process.argv.includes('--real')) {
	const saved = findSaved();
	if (!saved) console.log('--real: no saved GlobalAltHelper.lua found; real-data pass skipped');
	else {
		const web = process.env.GAH_WEB || path.join(ROOT, '..', 'GlobalAltHelper', 'web');
		const args = [path.join(__dirname, 'real-sets.js'), saved];
		if (fs.existsSync(path.join(web, 'sets.js'))) args.push(web); else console.log('--real: GAH\'s web/sets.js not found; comparison skipped');
		real = run('real sets', args);
		// WHAT: The real pass starts first. WHY: It takes longest; started last, everything would wait for it at the end.
		jobs.unshift(jobs.pop());
	}
}

// WHAT: Runs the planned jobs, several at once, on at most half the processors and never more than eight.
// WHY:  They don't depend on each other, and one after another took over three minutes. The computer must stay usable.
async function main() {
	const work = async () => { for (let job; (job = jobs.shift());) await start(job); };
	await Promise.all(Array.from({ length: Math.max(1, Math.min(8, os.cpus().length >> 1)) }, work));
	// WHAT: Prints the real pass's summary lines. WHY: The set count, free roll and card numbers are what the owner
	//       compares with the game; the rest of the output stays in the failure report.
	if (real) console.log(real.out.split('\n').filter(l => /sets at the default|free roll:|card:|listed:|here:|luck:|card people:/.test(l)).join('\n'));
	for (const r of results) console.log((r.failed ? 'FAIL ' : 'ok   ') + r.label.padEnd(28) + r.summary);
	const bad = results.filter(r => r.failed);
	for (const r of bad) console.log('\n---- ' + r.label + '\n' + r.out.trim());
	console.log(`\n${results.length - bad.length} of ${results.length} passed`);
	// WHAT: The exit code is set, not forced. WHY: process.exit can cut off output still on its way into a pipe.
	process.exitCode = bad.length ? 1 : 0;
}
main().catch(e => { console.error('ERROR ' + e.message); process.exit(1); });
