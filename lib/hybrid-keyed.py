#!/usr/bin/env python3
# v2 | 2026-12-21T21:57:00-05:00 | Created by KE2HNI
# v1 | 2026-12-20T11:58:00-05:00 | Created by KE2HNI
"""Validate and stage the shared v1.15 and v1.16 renderers without disturbing polling or sorting."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

root = Path(sys.argv[1]) / 'js'
timestamps = '$AllScanVersion = "v1.16";' in (root.parent / 'include/common.php').read_text()
helper = Path(__file__).with_name('timestamp-keyed.js' if timestamps else 'hybrid-keyed.js').read_text()
marker = '// AllScan Mods hybrid Keyed v2.07'
if helper.count('const amHybridActivity =') != 1:
    sys.exit('ERROR: Missing hybrid Keyed helper.')

# Match complete original regions. A re-run checks the exact replacement in each file.
main = """		// Highlight # column red, {6-100%} -> 15%-30% lum
		const kt = adjustKeytime(s, tx);
		const keytime = (kt.ktf !== '-') ? kt.keytime : undefined;
		c0.style.backgroundColor = indexColor(txAvg, s.active == 1, s.wt == 1, keytime);
		// Highlight Keyed column red, {3-50+%} -> 5%-30% lum
		setStatCell(cells[5], kt.ktf, keyedColor(kt.ktf, kt.keytime, txAvg));"""
dashboard = """		// AllScan Mods hybrid Keyed v2.07
		const kt = amHybridActivity(s, tx);
		c0.style.backgroundColor = kt.indexColor;
		setStatCell(cells[5], kt.ktf, kt.color);
		cells[5].title = kt.title;"""
simple = [
    ("""	const kt = adjustKeytime(stats, tx);
	channel.activity = {active: stats.active == 1, wt: stats.wt == 1, txAverage: tx.avg,
		rxPct: stats.busyPct, linkCnt: stats.linkCnt, ktf: kt.ktf, keytime: kt.keytime};""",
     """	// AllScan Mods hybrid Keyed v2.07
	channel.activity = {active: stats.active == 1, wt: stats.wt == 1,
		rxPct: stats.busyPct, linkCnt: stats.linkCnt, kt: amHybridActivity(stats, tx)};"""),
    ("""	const keyed = activity.txAverage > 5;
	const hasKeytime = activity.ktf !== undefined && activity.ktf !== null && activity.ktf !== '-';""",
     """	const keyed = activity.kt.live;"""),
    ('index.style.backgroundColor = indexColor(activity.txAverage, activity.active, activity.wt);',
     'index.style.backgroundColor = activity.kt.indexColor;'),
    ("""	setBadge(button.querySelector('.channel-keyed'), hasKeytime ? String(activity.ktf) : '-',
		keyedColor(activity.ktf, activity.keytime, activity.txAverage));""",
     """	const badge = button.querySelector('.channel-keyed');
	setBadge(badge, activity.kt.ktf, activity.kt.color);
	if(badge) badge.title = activity.kt.title;""")
]
anchor = 'function adjustKeytime(s, tx) {'
changes = {'common.js': [(anchor, marker + '\n' + helper + '\n' + anchor)],
           'main.js': [(main, dashboard)], 'simple.js': simple}
# v1.16 replaces the rolling average. Match the entire tracker before changing it.
if timestamps:
    marker = '// AllScan Mods hybrid Keyed v2.09'
    tracker = """// Tracks the time (unix secs) each node was last keyed, from successive ASL stats samples. The time is the latest of:
// the stats keytime (if the node reports a valid one), the stats timestamp if keyed=1 (or now if that is over
// KEYED_STALE_SECS old, as the node is probably still keyed), and the time that a change in total keyups or Tx time
// was seen. If more than KEYED_GAP_MAX has passed since the node's previous sample (eg. the PC was asleep) a
// change in those totals could have happened at any time in the gap, so it's dated at the previous sample.
class TxTracker {
	constructor() {
		this.cnt = {};  // Last Tx Cnt (keyups)
		this.tt = {};   // Last total Tx time
		this.tim = {};  // Time of last sample
		this.last = {}; // Time the node was last keyed
	}
	// Returns Tx count and time deltas since the last sample, the time the node was last keyed (null if
	// unknown), and its age in secs as of this sample (null if unknown)
	update(node, s, time) {
		const prev = this.tim[node];
		const reset = prev === undefined || s.keyups < this.cnt[node] || s.txtime < this.tt[node];
		let txd = 0;
		let ttd = 0;
		if(!reset) {
			txd = s.keyups - this.cnt[node];
			ttd = s.txtime - this.tt[node];
			const dt = time - prev;
			if(ttd > 2 * dt || txd > dt / 3)
				txd = ttd = 0;
		}
		const timeAgo = isNum(s.timeAgo) ? Number(s.timeAgo) : 0;
		let t = this.last[node] || 0;
		// A keytime of 0 (even as the string "0"), false, '-', '' or null means the node doesn't report it
		if(Number(s.keytime) > 0)
			t = Math.max(t, time - Number(s.keytime));
		if(s.keyed == 1)
			t = Math.max(t, (timeAgo > KEYED_STALE_SECS) ? time : time - timeAgo);
		else if(txd > 0 || ttd > 0)
			t = Math.max(t, (time - prev > KEYED_GAP_MAX) ? prev : time - timeAgo);
		this.cnt[node] = s.keyups;
		this.tt[node] = s.txtime;
		this.tim[node] = time;
		if(t)
			this.last[node] = t;
		return {txd: txd, ttd: ttd, last: t || null, age: t ? time - t : null};
	}
}"""
    replacement = """// Track ASL report timestamps once per node.
class TxTracker {
	constructor() {
		this.cnt = {};  // Last Tx Cnt (keyups)
		this.tt = {};   // Last total Tx time
		this.tim = {};  // Time of last sample
		this.last = {}; // Last observation and uptime
	}
	update(node, s) {
		return amTimestamp(this, node, s);
	}
}"""
    main16 = """		const kt = parrot ? {keytime: null, ktf: '-'} : adjustKeytime(s, tx);
		c0.style.backgroundColor = indexColor(kt.ktf, kt.keytime, s.active == 1, s.wt == 1);
		// Highlight Keyed column red, {3-50+%} -> 5%-30% lum
		setStatCell(cells[5], kt.ktf, keyedColor(kt.ktf, kt.keytime));"""
    touch16 = ["""	const kt = parrot ? {keytime: null, ktf: '-'} : adjustKeytime(stats, tx);
	channel.activity = {active: stats.active == 1, wt: stats.wt == 1,
		rxPct: stats.busyPct, linkCnt: stats.linkCnt, ktf: kt.ktf, keytime: kt.keytime};""", """	const keyed = isNum(activity.keytime) && activity.keytime < KEYED_RECENT;
	const hasKeytime = activity.ktf !== undefined && activity.ktf !== null && activity.ktf !== '-';""", "index.style.backgroundColor = indexColor(activity.ktf, activity.keytime, activity.active, activity.wt);", """	setBadge(button.querySelector('.channel-keyed'), hasKeytime ? String(activity.ktf) : '-',
		keyedColor(activity.ktf, activity.keytime));"""]
    def adapt(view):
        return view.replace('v2.07', 'v2.09').replace(', tx)', ', tx, parrot)')
    changes = {
        'common.js': [(tracker, marker + '\n' + replacement + '\n' + helper.rstrip())],
        'main.js': [(main16, adapt(dashboard))],
        'simple.js': [(before, adapt(pair[1])) for before, pair in zip(touch16, simple)]
    }
pending = {}
for name, pairs in changes.items():
    path = root / name
    original = path.read_bytes()
    text = original.decode().replace('\r\n', '\n')
    installed = marker in text
    if text.count(marker) > 1 or ('amHybridActivity' in text and not installed):
        sys.exit(f'ERROR: Unexpected hybrid Keyed markers in {name}.')
    for before, after in pairs:
        if text.count(after if installed else before) != 1:
            sys.exit(f'ERROR: Unexpected or modified hybrid Keyed patch in {name}. Check backups.')
        if not installed:
            text = text.replace(before, after, 1)
    if not installed:
        pending[path] = text.replace('\n', '\r\n' if b'\r\n' in original else '\n').encode()

if '--check' in sys.argv:
    sys.exit(0)
if not pending:
    print('Hybrid Keyed already installed. No changes made.')
    sys.exit(0)
# Validate all staged scripts and finish all backups before the first live write.
with tempfile.TemporaryDirectory() as work:
    stamp = time.strftime('%Y%m%d-%H%M%S') + '-' + str(time.time_ns() % 1000000000)
    backups = {}
    for path, data in pending.items():
        stage = Path(work) / path.name
        stage.write_bytes(data)
        if shutil.which('node'):
            subprocess.run(['node', '--check', stage], check=True)
        backup = path.with_name(path.name + '.before-hybrid-keyed-' + marker.split()[-1] + '-' + stamp)
        if backup.exists():
            sys.exit('ERROR: Hybrid Keyed backup exists.')
        backups[path] = backup
    for path, backup in backups.items():
        subprocess.run(['cp', '-a', '--', path, backup], check=True)
        print('Hybrid Keyed backup:', backup, flush=True)
    written = []
    try:
        for path, data in pending.items():
            written.append(path)
            path.write_bytes(data)
            if path.read_bytes() != data:
                raise OSError(f'Failed verification for {path}')
    except BaseException:
        for path in reversed(written):
            subprocess.run(['cp', '-a', '--', backups[path], path], check=False)
        raise
print('Hybrid Keyed installed for Favorites and TouchGUI.')
