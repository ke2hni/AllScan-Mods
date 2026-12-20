#!/usr/bin/env python3
# v1 | 2026-12-20T11:58:00-05:00 | Created by KE2HNI
"""Validate and stage the shared v1.15 renderer without disturbing polling or sorting."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

root = Path(sys.argv[1]) / 'js'
helper = Path(__file__).with_suffix('.js').read_text()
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
        backup = path.with_name(path.name + '.before-hybrid-keyed-v2.07-' + stamp)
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
