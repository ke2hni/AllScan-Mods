#!/usr/bin/env python3
# v10 | 2027-01-01T13:26:00-05:00 | Created by KE2HNI
# Use the multi-node stats path for AllScan v1.21 and retain upstream polling.
# v9 | 2026-12-29T10:42:00-05:00 | Created by KE2HNI
# v8 | 2026-12-29T10:07:00-05:00 | Created by KE2HNI
# v7 | 2026-12-29T00:20:00-05:00 | Created by KE2HNI
# v6 | 2026-12-28T23:40:00-05:00 | Created by KE2HNI
# v5 | 2026-12-28T23:07:00-05:00 | Created by KE2HNI
# v4 | 2026-12-28T13:45:23-05:00 | Created by KE2HNI
# v3 | 2026-12-27T22:53:00-05:00 | Created by KE2HNI
# v2 | 2026-12-21T21:57:00-05:00 | Created by KE2HNI
# v1 | 2026-12-20T11:58:00-05:00 | Created by KE2HNI
"""Validate and stage the shared v1.15, v1.16, v1.18-v1.19, v1.2 and v1.21 renderers without disturbing polling or sorting."""
import hashlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

root = Path(sys.argv[1]) / 'js'
config = (root.parent / 'include/common.php').read_text()
multi = any(f'$AllScanVersion = "{v}";' in config for v in ("v1.2", "v1.21"))
api19 = multi or '$AllScanVersion = "v1.19";' in config
api18 = api19 or '$AllScanVersion = "v1.18";' in config
timestamps = api18 or '$AllScanVersion = "v1.16";' in config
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
    if api18:
        # Validate the complete tracker for each API release. Preserve the native gap interface where available.
        marker = "// AllScan Mods hybrid Keyed " + ("v2.14" if multi else "v2.13" if api19 else "v2.12")
        tracker = tracker.replace('if(Number(s.keytime) > 0)',
            'if(Number(s.lastkeyup) > 0)\n\t\t\tt = Number(s.lastkeyup);\n\t\telse if(Number(s.keytime) > 0)')
        if api19:
            # Both views call markGap on wake or reconnect. Keep that interface and
            # ignore counter changes spanning the gap, even after a cached poll.
            tracker = tracker[:tracker.index('// was seen.')] + """// was seen. A change in those totals seen in a sample that follows a gap in the stats scan (see markGap(), eg. the
// PC was asleep) could have happened at any time in the gap, so it is ignored rather than dated as recent.
class TxTracker {
	constructor() {
		this.cnt = {};  // Last Tx Cnt (keyups)
		this.tt = {};   // Last total Tx time
		this.tim = {};  // Time of last sample
		this.last = {}; // Time the node was last keyed
		this.gapTime = 0; // Time of the last gap in the stats scan
	}
	// Call when the stats scan was interrupted at time, eg. the PC was asleep or offline
	markGap(time) {
		this.gapTime = time;
	}""" + tracker[tracker.index('\n\t// Returns Tx count'):]
            tracker = tracker.replace('txd > dt / 3)', 'txd > dt / 3 || prev < this.gapTime)').replace(
                '(time - prev > KEYED_GAP_MAX) ? prev : ', '')
            # Retain the native constructor and wake handler. The ten-minute
            # threshold only labels long intervals without a reported outage.
            constructor = tracker[tracker.index('class TxTracker'):tracker.index('\n\t// Returns Tx count')]
            replacement = ('const KEYED_GAP_MAX = 600;\n' + constructor.replace(
                'Time the node was last keyed', 'Last observation and uptime') +
                replacement[replacement.index('\n\tupdate(node, s)'):])
            helper = helper.replace('if (!reset && dt > 0)', 'if (!reset && dt > 0 && previous >= tracker.gapTime)')
        # Absolute event times stay fixed across cached reports. A newer observed
        # transmission can supersede an older server timestamp.
        fallback = 'if (stamp !== previous && raw > 0 && raw < stamp && s.keyed != 1)'
        if helper.count(fallback) != 1:
            sys.exit('ERROR: Incompatible timestamp helper.')
        helper = helper.replace(fallback, r"""const last = Number(s.lastkeyup);
    if (/^\d+$/.test(String(s.lastkeyup)) && Number.isSafeInteger(last) && last > 0 && last <= stamp + lag)
        observe(last, 'AllStarLink lastkeyup', false);
    else if (stamp !== previous && Number.isFinite(raw) && raw > 0 && raw < stamp && s.keyed != 1)""")
    if multi:
        # Batch updates have no highlighted scan cursor. Use the actual row.
        main16 = main16.replace('c0.style', 'cells[0].style')
        dashboard = dashboard.replace('c0.style', 'cells[0].style')
    if api19:
        # Keep the same five-minute threshold for the summary and both views.
        helper = helper.replace('age <= 300;', 'age <= AM_RECENT;')
        helper = helper.replace('tracker.last[node].up = up;', """tracker.last[node].up = up;
    Object.assign(tracker.last[node], {stamp, raw, txd:result.txd, ttd:result.ttd});""")
        helper += r"""
const AM_RECENT = 300;
// Recompute from the absolute event time without creating a new observation.
function amRefresh(node, event, time, wt) {
    const age = Math.max(0, time - event.at);
    const timeAgo = Math.max(0, time - event.stamp);
    return amHybridActivity({node, wt, timeAgo, keytime:event.raw}, {...event, age, stale:event.gap, live:false}, false, true);
}
"""
    def adapt(view):
        return view.replace('v2.07', marker.split()[-1]).replace(', tx)', ', tx, parrot)')
    changes = {
        'common.js': [(tracker, marker + '\n' + replacement + '\n' + helper.rstrip())],
        'main.js': [(main16, adapt(dashboard))],
        'simple.js': [(before, adapt(pair[1])) for before, pair in zip(touch16, simple)]
    }
if multi:
    # The native summary and resume handlers expect numeric timestamps.
    changes['main.js'].append(('if(last && time - last < KEYED_RECENT &&',
        'if(last && last.at && time - last.at <= AM_RECENT &&'))
if api19:
    # Both wake handlers use the same hybrid formatter.
    changes['main.js'].extend([
        ("""		const last = txTracker.last[node];
		const info = favInfo[node];
		if(!last || !info || isParrot(cells[2].textContent, cells[3].textContent, cells[4].textContent))
			continue;
		const keytime = Math.max(time - last, 0);
		const ktf = secsToTimeUnits(keytime);
		cells[0].style.backgroundColor = indexColor(ktf, keytime, info.active, info.wt);
		setStatCell(cells[5], ktf, keyedColor(ktf, keytime));""", """		const last = txTracker.last[node];
		const info = favInfo[node];
		if(!last || !last.at || !info || isParrot(cells[2].textContent, cells[3].textContent, cells[4].textContent))
			continue;
		const kt = amRefresh(node, last, time, info.wt);
		cells[0].style.backgroundColor = kt.indexColor;
		setStatCell(cells[5], kt.ktf, kt.color);
		cells[5].title = kt.title;""")
    ])
    changes['simple.js'].append(("""		activity.keytime = Math.max(time - last, 0);
		activity.ktf = secsToTimeUnits(activity.keytime);""", """		if(!last.at) return;
		activity.kt = amRefresh(node, last, time, activity.wt);"""))
if api19 and not multi:
    wake_hooks = {name: [changes[name].pop()] for name in ('main.js','simple.js')}
if api18:
    # Missing API properties otherwise emit PHP warnings before the JSON payload.
    # Retain upstream registration fallback, HTTPS endpoint and retry timing.
    stats = root.parent / 'stats/stats.php'
    if not stats.is_file() or 'https://api.allstarlink.org/v1/stats/$n' not in stats.read_text():
        sys.exit('ERROR: Unrecognized AllStarLink stats endpoint.')
    changes['../stats/stats.php'] = [
        ('$s->lastkeyup = $stats->lastkeyup ?? 0;' if api19 else '$s->lastkeyup = $stats->lastkeyup;', marker + '\n\t\t$s->lastkeyup = $stats->lastkeyup ?? 0;'),
        ('$s->keyed = $data->keyed ?', '$s->keyed = !empty($data->keyed) ?'),
        ('max($node->regseconds, $node->reg6seconds)', 'max($node->regseconds ?? 0, $node->reg6seconds ?? 0)'),
        ('$s->status = $node->Status;', '$s->status = $node->Status ?? null;'),
        ('$s->wt = $node->access_webtransceiver;', '$s->wt = $node->access_webtransceiver ?? 0;'),
        ('$kt = $s->lastkeyup ? max($time - $s->lastkeyup, 0) : $s->keytime;',
         '$last = $s->lastkeyup ?? 0;\n\t$kt = ctype_digit((string)$last) && $last > 0 && $last <= $time ? $time - $last : ($s->keytime ?? null);')
    ]
    if multi:
        # v1.2 already defaults missing keyed values in the shared parser.
        if '/v1/stats/multi-nodes' not in stats.read_text():
            sys.exit('ERROR: Missing multi-node stats endpoint.')
        changes['../stats/stats.php'][1] = (
            '$s->keyed = ($data->keyed ?? false) ?', '$s->keyed = !empty($data->keyed) ?')
# Only migrate byte-verified, unmodified timestamp blocks from previous releases.
legacy_blocks = {
    'v2.09': [
        (11872, 'f1cf379a8e30f85fc579629cfe66f5030193618389ee1f730bc3e28e4145a5a9'),
        (6920, '570d2dbd933f3015f1a2f589437ea3959ebf184581ddbc0560b51d97c0e67f66'),
        (4260, '3b69c2e082b494be3f6a166a2cfe21be12596ba1470018883390f2fe05e6d1a6'),
        (5205, '19bffb056134063cca9d8925aecc0694c2be91b349111aa7ade2d2c9beae65fe'),
    ],
    'v2.12': [
        (12102, '3b31efc380eeaf2ab5f0033a698dceff5c99f9f2d35897669cc46acf5c280510'),
        (7150, '0621bead175b2317c8784bea05ffe4dbbbedfce4f16eb4c021b2aa4958b943e0'),
        (4469, '3e8e586d577a4029aa910e148ebb5af0d8e1ad0fce23a156260b900b36f8e8ef'),
        (5414, '1502ac85efcefbb9ecd3f0bc1a8f72a9b1b03395de71004ada593368e22dc196'),
    ],
    'v2.13': [
        (12772, '407f7031a7a3a41b3d7f79dfc756cad8557232e1ae82bd34da6a36a43d72b6be'),
        (7354, '85298d8892a9ac0ab9b07aa16481710f9ea43902cc752007cf5c42eca68763a5'),
        (4673, '517a470f25a171ea43db347d9b5192621a494c7c28c0e3cb686da670909ac1bd'),
        (5618, 'd2ca45d55f9e136723e9ce37e034606604d4bff7fd5d776ca52a303d9d1823b5'),
    ],
    'v2.14': [
        (12772, 'd0959d9d6787d5230a6ecc42b14bda73456054def67eb8cce1471a56a9157f98'),
        (7814, '69aa5e1d36a58d5bf80821416c4657333e89d29b3595c26a424ceeefc3cd9536'),
        (5116, '6b0e4c8a7b456883e62faba91486befd5462b5439de5039ec4f4950682a5efa8'),
        (6078, 'be80b6fdc90b8aeb44d60448cb4e343df14845fa42c050372b6f52552b88da38'),
    ],
}
# Apply the RX listeners independently so v2.16 views upgrade in place.
rx_hooks = {}
if timestamps:
    main_hook = "source.addEventListener('nodes', handleNodesEvent, false);"
    simple_hook = "simple." + main_hook
    main_rx = """// AllScan Mods Local RX v2.17
	amBindRx(source, localNode, id => {
		if(!ftbl) return;
		for(let r=1; r<ftbl.rows.length; r++) {
			const cells = ftbl.rows[r].cells;
			if(cells[1].textContent.trim() !== id) continue;
			const kt = amLocalDisplay(id, isParrot(cells[2].textContent, cells[3].textContent, cells[4].textContent));
			if(!kt) continue;
			const changed = cells[5].textContent !== kt.ktf;
			cells[0].style.backgroundColor = kt.indexColor;
			setStatCell(cells[5], kt.ktf, kt.color);
			cells[5].title = kt.title;
			if(changed && favSortCol === 5) SORT_RX();
		}
	});
	""".replace('SORT_RX', 'scheduleFavSort' if multi else 'applyFavSort')
    simple_rx = """// AllScan Mods Local RX v2.17
	amBindRx(simple.source, simple.localNode, id => {
		const ch = simple.channelByNode[id];
		if(!ch) return;
		const kt = amLocalDisplay(id, isParrot(ch.label, ch.name, ch.desc, ch.loc));
		if(!kt) return;
		ch.activity = {...ch.activity, kt};
		const button = el.channelsGrid.querySelector('[data-node="' + id + '"]');
		if(button) applyChannelActivity(button, ch.activity);
	});
	"""
    rx_hooks['main.js'] = [(main_hook, main_rx + main_hook),
        ("setHtml('lkey' + row, remoteNodes[row].last_keyed);",
         "setHtml('lkey' + row, (amTimes.get(event) || remoteNodes)[row].last_keyed);")]
    rx_hooks['simple.js'] = [(simple_hook, simple_rx + simple_hook)]
    if api19 and not multi:
        for name in wake_hooks:
            rx_hooks[name].extend(wake_hooks[name])
    if multi:
        rx_hooks['main.js'].append(('const last = txTracker.last[cells[1].innerHTML];',
            """const id = cells[1].innerHTML;
		const last = {at: Math.max(txTracker.last[id]?.at || 0, amLocal.get(id) || 0)};"""))
# Migrate only complete, recognized render blocks. Keep the original anchors
# for stock releases, older hybrid installs and partially restored sites.
def snapshot_view(block):
    if 'cells[5].title = kt.title;' in block:
        import re
        return re.sub(r'setStatCell\(cells\[5\], kt\.ktf, kt\.color\);\s+cells\[5\]\.title = kt\.title;',
                      'amKeyedCell(cells[5], kt);', block)
    return block.replace("""setBadge(badge, activity.kt.ktf, activity.kt.color);
	if(badge) badge.title = activity.kt.title;""", 'if(badge) amKeyedCell(badge, activity.kt);')

pending = {}
for name, pairs in changes.items():
    path = stats if name == '../stats/stats.php' else root / name
    original = path.read_bytes()
    text = original.decode().replace('\r\n', '\n')
    # The view and PHP patches retain their original component versions.
    upgrading = False
    if timestamps and name == 'common.js' and text.count(marker) == 1:
        start = text.index(marker)
        # Recognize exact blocks from previous timestamp releases.
        for size, digest in legacy_blocks[marker.split()[-1]]:
            if hashlib.sha256(text[start:start + size].encode()).hexdigest() == digest:
                text = text[:start] + pairs[0][1] + text[start + size:]
                upgrading = True
                break
    installed = marker in text
    if text.count(marker) > 1 or ('amHybridActivity' in text and not installed):
        sys.exit(f'ERROR: Unexpected hybrid Keyed markers in {name}.')
    # Include both the stats renderer and the local RX / resume callbacks.
    if name in rx_hooks:
        for _, block in pairs + rx_hooks[name]:
            updated = snapshot_view(block)
            if updated != block and text.count(block) == 1:
                text = text.replace(block, updated, 1)
                upgrading = True
    for before, after in pairs:
        if name in rx_hooks:
            after = snapshot_view(after)
        if text.count(after if installed else before) != 1:
            sys.exit(f'ERROR: Unexpected or modified hybrid Keyed patch in {name}. Check backups.')
        if not installed:
            text = text.replace(before, after, 1)
    if name in rx_hooks:
        hooked = 'AllScan Mods Local RX v2.17' in text
        for before, after in rx_hooks[name]:
            after = snapshot_view(after)
            if text.count(after if hooked else before) != 1:
                sys.exit(f'ERROR: Unexpected or modified hybrid Keyed patch in {name}. Check RX hooks.')
            if not hooked:
                text = text.replace(before, after, 1)
                upgrading = True
    if not installed or upgrading:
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
        if path.suffix == '.php' and shutil.which('php'):
            subprocess.run(['php', '-l', stage], check=True, stdout=subprocess.DEVNULL)
        elif path.suffix == '.js' and shutil.which('node'):
            subprocess.run(['node', '--check', stage], check=True)
        component = 'v2.18' if timestamps and path.suffix == '.js' else marker.split()[-1]
        backup = path.with_name(path.name + '.before-hybrid-keyed-' + component + '-' + stamp)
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
