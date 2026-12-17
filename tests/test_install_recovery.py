#!/usr/bin/env python3
# v1 | 2026-12-17T11:29:00-05:00 | Created by KE2HNI
"""Run with a clean AllScan tree and optionally the v2.02 Mods repository."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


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
        assert 'Manage Favorites v2.01' in (target / 'index.php').read_text()
    install(repo, name, target)
    index = target / 'index.php'
    assert index.read_text().count('// AllScan Mods: Manage Favorites v2.03') == 1
    assert 'positions.filter(' not in index.read_text()
    assert 'Remove any existing override for this favorite before appending' not in index.read_text()
    assert 'parse_ini_string($favoriteIniText, true)' in (target / 'include/favsUtils.php').read_text()
    before = snapshot(target)
    install(repo, name, target)
    assert before == snapshot(target)

    # Simulate restoring just the pre-Description JavaScript on a patched site.
    js = target / 'js/main.js'
    expected = js.read_bytes()
    backup = next(js.parent.glob('main.js.before-favorite-description-*'))
    restored = backup.read_bytes()
    assert b'function toggleFavoriteDescriptionSource()' not in restored
    js.write_bytes(restored)
    install(repo, name, target)
    assert js.read_bytes() == expected
    assert backup.read_bytes() == restored
    assert any(p != backup and p.read_bytes() == restored for p in js.parent.glob('main.js.before-favorite-description-*'))

    # An unknown local edit must survive a failed validation.
    index.write_text(index.read_text().replace('manage.onclick =', 'manage.onchange ='))
    before = snapshot(target)
    assert 'Manage Favorites' in install(repo, name, target, False)
    assert before == snapshot(target)
    print(name, 'upgrade' if previous else 'fresh', 'repeat, JS recovery and modified controller PASS')


if __name__ == '__main__':
    if len(sys.argv) not in (2, 3):
        sys.exit('Usage: test_install_recovery.py CLEAN_ALLSCAN [MODS_V2_02]')
    for entry in ('allscan-mods.sh', 'install-allscan-n-mods.sh'):
        with tempfile.TemporaryDirectory() as tmp:
            check(Path(tmp), Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) == 3 else None, entry)
