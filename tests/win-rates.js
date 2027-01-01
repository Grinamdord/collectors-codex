// WHAT: Reports how often each opponent of the card game is beaten, by seven kinds of player. Run by hand; it isn't part
//       of run-all.js and not in the release. The matches are played by tests/lua/win-rates.lua.
// Usage: node tests/win-rates.js [matches] [name ...]    matches per pair, default 48, rounded up to whole dozens; then
//        parts of opponents' names, such as Shaw Lydon, to measure only those. Everybody takes some minutes, as two
//        players who both think ahead need seconds for a match.
// WHY:   PRD-004 #59: the difficulty is measured, not guessed. More matches give a surer figure: 48 are good to about
//        14 percentage points either way, 400 to about 5.
const { spawn } = require('child_process');
const os = require('os');
const path = require('path');

const RUN = [path.join(__dirname, 'lua', 'run.js'), 'win-rates.lua', path.join(__dirname, '..', 'addon', 'CollectorsCodex', 'CardOpponent.lua')];
// WHAT: Matches per process. WHY: An even number, so both sides start equally often; small jobs share the work evenly.
const DOZEN = 12;
const matches = Math.ceil(Number(process.argv[2] || 48) / DOZEN) * DOZEN;
if (!(matches > 0)) { console.log('Usage: node tests/win-rates.js [matches] [name ...]'); process.exit(1); }

// WHAT: Runs win-rates.lua and gives its output; anything but a clean end is an error.
function lua(...args) {
	return new Promise((resolve, reject) => {
		const p = spawn(process.execPath, [...RUN, ...args.map(String)]);
		let out = '';
		p.stdout.on('data', d => out += d);
		p.stderr.on('data', d => out += d);
		p.on('error', reject);
		p.on('close', code => code === 0 ? resolve(out) : reject(new Error(out)));
	});
}

async function main() {
	const names = (await lua()).split(/\r?\n/);
	const list = kind => names.filter(l => l.startsWith(kind + ' ')).map(l => l.slice(kind.length + 1));
	const foes = list('foe'), players = list('player');
	// WHAT: The opponents to measure, by their place in the whole list. WHY: win-rates.lua knows them by that number.
	const wanted = process.argv.slice(3).map(n => n.toLowerCase());
	const chosen = foes.map((_, f) => f).filter(f => !wanted.length || wanted.some(n => foes[f].toLowerCase().includes(n)));
	if (!chosen.length) { console.log('No opponent has that name. There are:\n' + foes.join('\n')); process.exit(1); }
	const jobs = [], won = foes.map(() => players.map(() => 0));
	for (let n = 0; n < matches; n += DOZEN) chosen.forEach(f => players.forEach((_, p) => jobs.push([f, p, n])));
	// WHAT: Several matches at once, on at most half the processors and never more than eight.
	// WHY:  One after another takes many minutes, and the computer must stay usable for the game.
	const work = async () => {
		for (let job; (job = jobs.shift());) {
			const [f, p, before] = job, out = await lua(f + 1, p + 1, DOZEN, before);
			const m = out.match(/^result (\d+) (\d+) (\d+)/m);
			if (!m) throw new Error('no result: ' + out);
			// WHAT: Stops when one side started more often. WHY: The rates would be wrong and nothing else would show it (incident-010).
			const s = out.match(/^started (\d+) (\d+)/m);
			if (!s || s[1] !== s[2]) throw new Error('the sides must start equally often: ' + out);
			won[f][p] += Number(m[1]);
		}
	};
	await Promise.all(Array.from({ length: Math.max(1, Math.min(8, os.cpus().length >> 1)) }, work));
	console.log(`How often the player wins, ${matches} matches each:\n`);
	console.log('Opponent'.padEnd(34) + players.map(p => p.padStart(14)).join(''));
	chosen.forEach(f => console.log(foes[f].padEnd(34) + won[f].map(w => (Math.round(100 * w / matches) + '%').padStart(14)).join('')));
}
main().catch(e => { console.error('ERROR ' + e.message); process.exit(1); });
