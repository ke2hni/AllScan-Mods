#!/usr/bin/env python3
# v18 | 2027-01-01T13:26:00-05:00 | Created by KE2HNI
# Use the multi-node stats path for AllScan v1.21 and retain upstream polling.
# v17 | 2026-12-29T20:16:00-05:00 | Created by KE2HNI
# v16 | 2026-12-29T10:42:00-05:00 | Created by KE2HNI
# v15 | 2026-12-29T10:07:00-05:00 | Created by KE2HNI
# v14 | 2026-12-29T00:20:00-05:00 | Created by KE2HNI
# v13 | 2026-12-28T23:40:00-05:00 | Created by KE2HNI
# v12 | 2026-12-28T23:07:00-05:00 | Created by KE2HNI
# v11 | 2026-12-28T13:45:23-05:00 | Created by KE2HNI
# v10 | 2026-12-27T22:53:00-05:00 | Created by KE2HNI
# v9 | 2026-12-21T23:54:00-05:00 | Created by KE2HNI
# v8 | 2026-12-21T22:23:00-05:00 | Created by KE2HNI
# v7 | 2026-12-21T21:57:00-05:00 | Created by KE2HNI
# v6 | 2026-12-20T14:57:00-05:00 | Created by KE2HNI
# v5 | 2026-12-20T11:58:00-05:00 | Created by KE2HNI
# v4 | 2026-12-17T22:22:00-05:00 | Created by KE2HNI
# v3 | 2026-12-17T19:17:00-05:00 | Created by KE2HNI
# v2 | 2026-12-17T18:53:00-05:00 | Created by KE2HNI
# v1 | 2026-12-17T11:29:00-05:00 | Created by KE2HNI
"""Run with a clean AllScan tree and optionally the v2.02 through v2.11 Mods repository."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def verify_stats(target):
    """Exercise the installed parser without contacting AllStarLink."""
    path = target / 'stats/stats.php'
    code = path.read_text()
    parser = code[code.index('function parseStats('):code.index('function doWebRequest(')]
    fixture = """<?php
set_error_handler(function($level, $message) { throw new Exception($message); });
function _count($a) { return count($a); }
""" + parser + """
$data = (object)['time'=>9995, 'totalkeyups'=>4, 'totaltxtime'=>30, 'links'=>[],
                 'apprptuptime'=>100, 'totalkerchunks'=>0];
$stats = (object)['node'=>12345, 'data'=>$data, 'updated_at'=>'2026-12-27'];
$node = (object)['reg6seconds'=>9400];
$reply = (object)['node'=>$node, 'stats'=>$stats];
$a = parseStats($reply, 10000);
if (!$a->active || $a->keyed || $a->lastkeyup || $a->keytime !== null) exit(1);
$node->reg6seconds = 9399;
if (parseStats($reply, 10000)->active) exit(2);
$node->regseconds = 9999;
$stats->lastkeyup = 9980;
$data->keytime = 300;
$b = parseStats($reply, 10000);
if (!$b->active || $b->lastkeyup !== 9980 || $b->keytime !== 300 || $b->timeAgo !== 5) exit(3);
$node->Status = 'Inactive';
if (parseStats($reply, 10000)->active) exit(4);
"""
    if 'function parseMultiStats(' in parser:
        # Exercise the shared parser for active, expired and missing batch rows.
        fixture += """
define('STATS_ACTIVE_SECS', 600);
$data->updated_at = '@9995';
$data->link_count = 12;
$data->lastkeyup = 9970;
$row = (object)['node'=>12345, 'stats'=>$data, 'webtransceiver'=>true];
$c = parseMultiStats($row, 10000);
if (!$c->active || !$c->wt || $c->linkCnt !== 12 || $c->lastkeyup !== 9970 || $c->timeAgo !== 5) exit(5);
if (parseMultiStats($row, 10596)->active) exit(6);
$row->stats = null;
if (parseMultiStats($row, 10000)->active) exit(7);
"""
    subprocess.run(['php'], input=fixture, text=True, check=True)


def snapshot(tree):
    return {p.relative_to(tree): p.read_bytes() for p in tree.rglob('*') if p.is_file()}


def install(repo, name, target, success=True):
    # Run only the local patch path in a disposable copy, without system packages.
    script = (repo / name).read_text()
    if name.startswith("install-"):
        assert '\nensure_apache_sqlite\n' in script
        script = script.replace('\nensure_apache_sqlite\n', '\n:\n')
    script = script.replace('if ((EUID != 0)); then', 'if false; then')
    runner = repo / ('test-' + name)
    runner.write_text(script)
    result = subprocess.run(['bash', runner, '--allscan-dir', target],
                            capture_output=True, text=True)
    assert (result.returncode == 0) == success, result.stdout + result.stderr
    return result.stderr


def check(base, source, previous, name):
    repo = base / 'mods'
    repo.mkdir()
    shutil.copytree(ROOT / 'lib', repo / 'lib')
    shutil.copy(ROOT / name, repo)
    target = base / 'allscan'
    shutil.copytree(source, target)
    if previous:
        old = base / 'old'
        old.mkdir()
        shutil.copytree(previous / 'lib', old / 'lib')
        shutil.copy(previous / name, old)
        install(old, name, target)
        # All previous releases must upgrade without duplicating the Keyed renderer.
        prior = (target / 'index.php').read_text()
        assert any('Manage Favorites ' + version in prior for version in ('v2.01', 'v2.03'))
        previous_js = (target / 'js/main.js').read_bytes()
        # v2.11 already has compact cards. A v2.12 rerun on older AllScan must be a no-op.
        current_cards = 'data-fav-card=' in prior
        if current_cards:
            prior_tree = snapshot(target)
        before_layout = snapshot(target) if b'amHybridActivity' in previous_js else None
    install(repo, name, target)
    # Monitor and Local Mon must share the first row with distinct connection modes.
    view = target / 'include/viewUtils.php'
    content = view.read_text()
    assert content.count('value="Local Mon"') == 1
    controls = content.split('value="Monitor"', 1)[1].split('<br>', 1)[0]
    assert 'value="Local Mon"' in controls and 'localmonitor' in controls
    assert 'value="DTMF"' not in controls and 'value="Add Favorite"' not in controls
    # A v2.10 upgrade changes the editor and card files, with recoverable originals.
    assert 'id="favoriteEditDescription" maxlength="50"' in content
    if previous and current_cards:
        # Undo each new backup in reverse installation order and compare every byte.
        after = snapshot(target)
        for component, parts in (
            ('hybrid-keyed-v2.18', ('js/common.js', 'js/main.js', 'js/simple.js')),
            ('favorite-description-v2.19', ('index.php', 'js/main.js')),
        ):
            for filename in parts:
                prefix = filename + '.before-' + component + '-'
                backups = [k for k in after.keys() - prior_tree.keys() if str(k).startswith(prefix)]
                if backups:
                    backup, = backups
                    after[Path(filename)] = after.pop(backup)
        assert after == prior_tree
    elif previous and before_layout is not None:
        after = snapshot(target)
        changed = {k for k in before_layout if after[k] != before_layout[k]}
        expected_files = {Path(f) for f in ('index.php', 'include/viewUtils.php', 'js/main.js', 'include/favsUtils.php', 'css/main.css', 'simple/index.php', 'js/simple.js', 'css/simple.css')}
        assert changed == expected_files
        backups = after.keys() - before_layout.keys()
        for path in expected_files:
            assert any(str(k).startswith(str(path) + '.before-favorite-description-v2.19-')
                       and after[k] == before_layout[path] for k in backups)
    js = target / 'js/main.js'
    # v1.15 installs three shared-view scripts. Older versions retain v2.06.
    hybrid = '$AllScanVersion = "v1.15";' in (source / 'include/common.php').read_text()
    # v1.18 stages the API parser in the same transaction as the three views.
    config = (source / "include/common.php").read_text()
    multi = any(f'$AllScanVersion = "{v}";' in config for v in ("v1.2", "v1.21"))
    api19 = multi or '$AllScanVersion = "v1.19";' in (source / "include/common.php").read_text()
    api18 = api19 or '$AllScanVersion = "v1.18";' in (source / 'include/common.php').read_text()
    timestamps = '$AllScanVersion = "v1.16";' in (source / 'include/common.php').read_text()
    version = 'v2.14' if multi else 'v2.13' if api19 else 'v2.12' if api18 else 'v2.09' if timestamps else 'v2.07'
    hybrid = hybrid or timestamps or api18
    if api18:
        backup, = (target / 'stats').glob(f'stats.php.before-hybrid-keyed-{version}-*')
        assert backup.read_bytes() == (source / 'stats/stats.php').read_bytes()
        assert 's.lastkeyup' in (target / 'js/common.js').read_text()
        if shutil.which('php'):
            verify_stats(target)
        # A restored parser alone should be repaired without rewriting the three scripts.
        parser = target / 'stats/stats.php'
        saved = parser.read_bytes()
        shutil.copyfile(backup, parser)
        install(repo, name, target)
        assert parser.read_bytes() == saved
        parser.write_bytes(saved.replace(b'$stats->lastkeyup ?? 0', b'$stats->lastkeyup ?? 1'))
        before = snapshot(target)
        assert 'modified hybrid Keyed patch' in install(repo, name, target, False)
        assert snapshot(target) == before
        parser.write_bytes(saved)
    if hybrid:
        for filename in ('common.js', 'main.js', 'simple.js'):
            script = target / 'js' / filename
            assert script.read_text().count('// AllScan Mods hybrid Keyed ' + version) == 1
            component = 'v2.18' if (timestamps or api18) else version
            assert len(list(script.parent.glob(filename + '.before-hybrid-keyed-' + component + '-*'))) == 1
        assert 'amKeyedActivity(' not in js.read_text()
        assert 'applyFavSort();' in js.read_text()
    else:
        assert js.read_bytes().count(b'amKeyedActivity(cells[5], s,') == 1
        # Verify the old embedded helper is completely replaced.
        # The new hook passes the favorite index cell, replacing both previous hooks.
        assert b'amKeyedActivity(cells[5], s, cells[0]);' in js.read_bytes()
        assert b'AllScan Mods Keyed v2.05' not in js.read_bytes()
        assert b'AllScan Mods Keyed v2.04' not in js.read_bytes()
        assert js.read_bytes().count(b'AllScan Mods Keyed v2.06') == 1
        backups = list(js.parent.glob('main.js.before-keyed-v2.06-*'))
        assert len(backups) == 1
        # Preserve the existing activity calculation when extending the editor.
        if previous and not current_cards and b'AllScan Mods Keyed v2.06' in previous_js:
            assert any(p.read_bytes() == previous_js for p in js.parent.glob('main.js.before-favorite-description-v2.19-*'))
    index = target / 'index.php'
    assert index.read_text().count('// AllScan Mods: Manage Favorites v2.03') == 1
    assert 'positions.filter(' not in index.read_text()
    assert 'Remove any existing override for this favorite before appending' not in index.read_text()
    assert 'parse_ini_string($favoriteIniText, true)' in (target / 'include/favsUtils.php').read_text()
    # All three TouchGUI files must be patched once, including after v2.10.
    assert (target / 'simple/index.php').read_text().count("'amCard' =>") == 1
    assert (target / 'js/simple.js').read_text().count('escapeHtml(amCardText(channel))') == 1
    assert (target / 'css/simple.css').read_text().count('one-line card v2.11') == 1
    assert 'id="favoriteEditCard" maxlength="20"' in content
    before = snapshot(target)
    install(repo, name, target)
    assert before == snapshot(target)

    # Simulate restoring just the pre-Description JavaScript on a patched site.
    expected = js.read_bytes()
    backup = next(p for p in js.parent.glob('main.js.before-favorite-description-*') if b'function toggleFavoriteDescriptionSource()' not in p.read_bytes())
    restored = backup.read_bytes()
    assert b'function toggleFavoriteDescriptionSource()' not in restored
    js.write_bytes(restored)
    install(repo, name, target)
    assert js.read_bytes() == expected
    assert backup.read_bytes() == restored
    assert any(p != backup and p.read_bytes() == restored for p in js.parent.glob('main.js.before-favorite-description-*'))

    # A partial helper must fail closed without appending a second copy.
    if hybrid:
        # Restoring one stock view must repair just that view.
        for filename in ('simple.js', 'common.js'):
            part = target / 'js' / filename
            saved = part.read_bytes()
            shutil.copyfile(source / 'js' / filename, part)
            install(repo, name, target)
            assert part.read_bytes() == saved and js.read_bytes() == expected
    hook = b'amHybridActivity(s, tx' if hybrid else b'amKeyedActivity(cells[5], s,'
    assert hook in expected
    js.write_bytes(expected.replace(hook, b''))
    before = snapshot(target)
    failure = install(repo, name, target, False)
    assert ('modified hybrid Keyed patch' if hybrid else 'modified Keyed patch') in failure
    assert before == snapshot(target)
    js.write_bytes(expected)

    # An unknown local edit must survive a failed validation.
    index.write_text(index.read_text().replace('manage.onclick =', 'manage.onchange ='))
    before = snapshot(target)
    assert 'Manage Favorites' in install(repo, name, target, False)
    assert before == snapshot(target)
    print(name, 'upgrade' if previous else 'fresh', 'repeat, JS recovery and modified controller PASS')


if __name__ == '__main__':
    if len(sys.argv) not in (2, 3):
        sys.exit('Usage: test_install_recovery.py CLEAN_ALLSCAN [PREVIOUS_MODS]')
    for entry in ('allscan-mods.sh', 'install-allscan-n-mods.sh'):
        with tempfile.TemporaryDirectory() as tmp:
            check(Path(tmp), Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) == 3 else None, entry)
