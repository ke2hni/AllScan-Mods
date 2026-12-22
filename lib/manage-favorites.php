<?php
// AllScan Mods v2.11 | 2026-12-21T23:54:00-05:00 | Created by KE2HNI
// AllScan Mods v2.01 | 2026-12-13T20:46:00-05:00 | Created by KE2HNI
// Embedded in index.php after AllScan authenticates the user. No standalone endpoint.
function amDeleteRows($bytes, $nodes) {
    if (!is_array($nodes) || !$nodes || array_values($nodes) !== $nodes)
        throw new RuntimeException('Select one or more favorites.');
    $wanted = [];
    foreach ($nodes as $id) {
        if (!is_string($id) || !preg_match('/^[0-9]{4,8}$/D', $id) || isset($wanted[$id]))
            throw new RuntimeException('Invalid or repeated node number.');
        $wanted[$id] = true;
    }

    // Retain sections, comments, blank lines, line endings and unrelated commands.
    // Reject unpaired or ambiguous entries rather than guessing which label belongs to a node.
    $lines = preg_split('/(?<=\n)/', $bytes);
    $found = [];
    $drop = [];
    $label = null;
    foreach ($lines as $i => $raw) {
        $line = trim($raw);
        if (preg_match('/^; AllScan Mods (?:Favorite Description v1\.93|Card v2\.11) ([0-9]{4,8}) (?:[A-Za-z0-9+\/=]+|-)$/D', $line, $m)
            && isset($wanted[$m[1]]))
            $drop[$i] = true;
        if ($line === '' || $line[0] === ';' || $line[0] === '#') continue;
        if (preg_match('/^label\[\]\s*=/i', $line) && $label === null) {
            $label = $i;
            continue;
        }
        if (preg_match('/^cmd\[\]\s*=/i', $line) && $label !== null) {
            if (preg_match('/^cmd\[\]\s*=\s*"rpt cmd %node% ilink 3 ([0-9]{4,8})"$/D', $line, $m)
                && isset($wanted[$m[1]])) {
                $id = $m[1];
                if (isset($found[$id])) throw new RuntimeException("Duplicate node $id. Nothing deleted.");
                $found[$id] = true;
                $drop[$label] = $drop[$i] = true;
            } elseif (preg_match('/[0-9]{4,8}/', $line, $m) && isset($wanted[$m[0]])) {
                throw new RuntimeException('Selected node has a nonstandard command. Nothing deleted.');
            }
            $label = null;
            continue;
        }
        if ($label !== null || preg_match('/^(label|cmd)\s*\[/i', $line))
            throw new RuntimeException('Unrecognized Favorites layout. Nothing deleted.');
    }
    if ($label !== null || count($found) !== count($wanted))
        throw new RuntimeException('Missing or unpaired favorite. Nothing deleted.');
    $after = implode('', array_diff_key($lines, $drop));
    if (@parse_ini_string($after, true, INI_SCANNER_RAW) === false)
        throw new RuntimeException('Invalid resulting Favorites file. Nothing deleted.');
    return $after;
}

// Preserve owner, permissions, symlink targets and shared files. Verify the write under lock.
function amWriteVerified($fp, $bytes) {
    return rewind($fp) && fwrite($fp, $bytes) === strlen($bytes) &&
        ftruncate($fp, strlen($bytes)) && fflush($fp) && rewind($fp) && stream_get_contents($fp) === $bytes;
}

function amDeleteFavorites($file, $revision, $nodes) {
    $active = '';
    if (!is_string($file) || !in_array($file, findFavsFiles($active), true) || !is_file($file))
        throw new RuntimeException('Invalid Favorites file.');
    $fp = @fopen($file, 'r+b');
    if (!$fp) throw new RuntimeException('Cannot open Favorites for writing.');
    try {
        if (!flock($fp, LOCK_EX | LOCK_NB)) throw new RuntimeException('Favorites are busy. Try again.');
        $before = stream_get_contents($fp);
        if ($before === false || !is_string($revision) || !hash_equals(hash('sha256', $before), $revision))
            throw new RuntimeException('Favorites changed since loading. Refresh before deleting.');
        $after = amDeleteRows($before, $nodes);
        // Store an exclusive, private backup outside the web root before changing any bytes.
        $backup = asDir(false) . basename($file) . '.before-delete-' . date('Ymd-His') . '-' . bin2hex(random_bytes(5)) . '.bak';
        $mask = umask(0077);
        try { $copy = @fopen($backup, 'x+b'); } finally { umask($mask); }
        if (!$copy) throw new RuntimeException('Backup failed. Nothing deleted.');
        try { $saved = @amWriteVerified($copy, $before); } finally { fclose($copy); }
        if (!$saved) {
            @unlink($backup);
            throw new RuntimeException('Backup verification failed. Nothing deleted.');
        }
        if (!rewind($fp) || stream_get_contents($fp) !== $before)
            throw new RuntimeException('Favorites changed. Refresh before deleting.');
        if (!@amWriteVerified($fp, $after)) {
            $restored = @amWriteVerified($fp, $before);
            throw new RuntimeException($restored ? 'Save failed. Original restored.' : "Save failed. Restore $backup");
        }
        return ['ok'=>true, 'revision'=>hash('sha256', $after), 'backup'=>$backup];
    } finally { fclose($fp); }
}

// Only the authenticated, same-origin background request can enter this handler.
if (isset($_POST['amDelete'])) {
    header('Content-Type: application/json');
    header('Cache-Control: no-store');
    try {
        if (!modifyOk() || ($_SERVER['HTTP_X_ALLSCAN_FAVORITES'] ?? '') !== 'delete'
            || ($_SERVER['HTTP_SEC_FETCH_SITE'] ?? 'same-origin') !== 'same-origin')
            throw new RuntimeException('Favorites modification denied.');
        $result = amDeleteFavorites($_POST['favsfile'] ?? null, $_POST['revision'] ?? null,
            json_decode(is_string($_POST['amDelete']) ? $_POST['amDelete'] : '', true));
    } catch (RuntimeException $e) {
        $result = ['ok'=>false, 'message'=>$e->getMessage()];
    } catch (Throwable $e) {
        $result = ['ok'=>false, 'message'=>'Could not verify deletion. Refresh before retrying.'];
    }
    echo json_encode($result);
    exit;
}
