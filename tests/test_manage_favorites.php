<?php
// AllScan Mods v2.01 | 2026-12-13T20:46:00-05:00 | Created by KE2HNI
// Run with PHP CLI only against disposable Favorites and private backup files.
if (PHP_SAPI !== 'cli') exit;
require __DIR__ . '/../lib/manage-favorites.php';
function asDir($local=false) { global $dir; return $dir . '/'; }
function findFavsFiles(&$active) { global $file; return [$file]; }
function checkResult($ok) { if (!$ok) throw new Exception('Favorites check failed'); }
function rejected($callback) {
    try { $callback(); } catch (RuntimeException $e) { return; }
    throw new Exception('Expected deletion to stop');
}
function entry($id) { return "label[] = \"Test $id\"\r\ncmd[] = \"rpt cmd %node% ilink 3 $id\"\r\n"; }
$dir = sys_get_temp_dir() . '/am-' . bin2hex(random_bytes(8));
if (!mkdir($dir, 0700)) exit(1);
$file = "$dir/favorites.ini";
try {
    $header = "[general]\r\n; Keep this comment\r\n";
    $section = "[446900]\r\n";
    $meta = "; AllScan Mods Favorite Description v1.93 ";
    $source = $header . entry('2000') . entry('20001') . $section . entry('3000') .
        $meta . "2000 QQ==\r\n" . $meta . "20001 Qg==\r\n";
    file_put_contents($file, $source);
    $rev = hash('sha256', $source);
    foreach ([[], ['2000','2000'], ['2000','9999'], ['20XX'], [2000]] as $nodes)
        rejected(fn()=>amDeleteFavorites($file, $rev, $nodes));
    rejected(fn()=>amDeleteFavorites($file, 'stale', ['2000']));
    rejected(fn()=>amDeleteFavorites("$dir/other.ini", $rev, ['2000']));
    rejected(fn()=>amDeleteRows($source . entry('2000'), ['2000']));
    rejected(fn()=>amDeleteRows($source . 'label[] = "orphan"', ['2000']));
    $fp = fopen($file,'r');
    flock($fp, LOCK_EX);
    rejected(fn()=>amDeleteFavorites($file, $rev, ['2000']));
    fclose($fp);
    checkResult(file_get_contents($file) === $source && !glob("$dir/*.bak"));
    $result = amDeleteFavorites($file, $rev, ['2000','3000']);
    checkResult(file_get_contents($result['backup']) === $source);
    checkResult((fileperms($result['backup']) & 0777) === 0600);
    checkResult(file_get_contents($file) === $header . entry('20001') . $section . $meta . "20001 Qg==\r\n");
    rejected(fn()=>amDeleteFavorites($file, $rev, ['20001']));
    amDeleteFavorites($file, $result['revision'], ['20001']);
    checkResult(file_get_contents($file) === $header . $section && count(glob("$dir/*.bak")) === 2);
    echo "PASS: bulk, single, backup, stale, duplicate, missing, locked and malformed Favorites\n";
} finally {
    foreach (glob("$dir/*") as $path) unlink($path);
    rmdir($dir);
}
