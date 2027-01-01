#!/usr/bin/env python3
# v2.20 | 2027-01-01T13:26:00-05:00 | Created by KE2HNI
# Use the multi-node stats path for AllScan v1.21 and retain upstream polling.
# v2.14 | 2026-12-28T23:07:00-05:00 | Created by KE2HNI
# v2.13 | 2026-12-28T13:45:23-05:00 | Created by KE2HNI
"""AllScan Mods v2.12 | 2026-12-27T22:53:00-05:00 | Created by KE2HNI
Previous v2.11 | 2026-12-21T23:54:00-05:00 | Created by KE2HNI
Previous v2.09 | 2026-12-21T21:57:00-05:00 | Created by KE2HNI
Previous v2.07 | 2026-12-20T11:58:00-05:00 | Created by KE2HNI
Previous v2.03 | 2026-12-17T11:27:00-05:00 | Created by KE2HNI
Original v2.01 | 2026-12-13T20:46:00-05:00 | Created by KE2HNI
Stage the authenticated handler and controls together in the main controller.
"""
from pathlib import Path
import hashlib
import sys

root = Path(__file__).resolve().parent
index = Path(sys.argv[1])
source = index.read_bytes().decode()
marker = "// AllScan Mods: Manage Favorites v2.03"
legacy = marker.replace("v2.03", "v2.01")
start = "// Load node and host definitions"
table = "h2('Favorites');"
end = "showFavsSelect($favsFiles, $favsFile);"
if not all(source.count(k) == 1 for k in (start, table, end)) or not (
        0 <= source.find('if(!readOk())') < source.index(start) < source.index(table) < source.index(end)):
    # Fail closed on unexpected layouts in the reviewed Keyed releases.
    # v1.18, v1.19, v1.2 and v1.21 retain the authenticated Favorites controller.
    if sys.argv[2] not in ("v1.08", "v1.09", "v1.14", "v1.15", "v1.16", "v1.18", "v1.19", "v1.2", "v1.21"):
        print("Older controller layout. Keeping native Favorites deletion.")
        sys.exit(0)
    sys.exit("ERROR: Unexpected Favorites controller. No Manage Favorites changes made.")

backend = (root / "manage-favorites.php").read_text(encoding="utf-8")
script = (root / "manage-favorites.js").read_text(encoding="utf-8")
if not backend.startswith("<?php\n") or "manage.onclick =" not in script:
    sys.exit("ERROR: Missing Manage Favorites source.")
revision = """$amRevision = modifyOk() && !empty($favsFile) ? @hash_file('sha256', $favsFile) : false;
"""
panel = """
if ($amRevision && !empty($favList)) {
    echo '<section id="amPanel" data-revision="' . $amRevision . '">';
    echo <<<'AM_FAVORITES'
<style>
#amPanel {text-align:center; position:sticky; top:0; z-index:4}
#amPanel div {background:#172330; border:1px solid #668199; padding:5px; border-radius:5px}
#amPanel [hidden] {display:none}
#amPanel input {margin:2px; cursor:pointer}
#amPanel .amDelete {background:#ae2331; color:white; font-weight:bold; border:1px solid #fc9393}
#amPanel input:disabled {opacity:.52; cursor:default}
#amPanel output:not(:empty) {display:block; padding:4px; background:#172330; color:#fff}
#favs.amManaging td[role=checkbox] {cursor:pointer; font-size:0; text-align:center; min-width:24px}
#favs.amManaging td[role=checkbox]::before {content:"☐"; font:19px/1.1 sans-serif; color:#eee}
#favs.amManaging td[aria-checked=true]::before {content:"☑"; color:#ffdc87}
#favs.amManaging td[role=checkbox]:focus-visible {outline:2px solid #ffdc87}
#favs tr.amSelected td {box-shadow:inset 0 0 0 100px rgba(240,169,40,.23)}
</style>
<div hidden>
<input type="button" class="small" value="Select All">
<input type="button" class="small" value="Deselect All">
<input type="button" class="small amDelete" disabled value="Delete Selected (0)">
<input type="button" class="small" value="Cancel">
</div>
<output aria-live="polite"></output></section>
AM_FAVORITES;
}
"""
# Render the controls above the table once the list exists.
anchor = "// Sort favList by specified column"
if anchor not in source:
    anchor = "if(empty($favList))"
if source.count(anchor) != 1:
    sys.exit("ERROR: Missing Favorites display anchor.")
# Match complete installed blocks before upgrading. Preserve unrelated controller edits.
prefix = """
if ($amRevision && !empty($favList)) {
    echo <<<'AM_SCRIPT'
<script>
"""
suffix = """
</script>
AM_SCRIPT;
}
// End Manage Favorites v2.03
"""
handler = marker + "\n" + backend[6:] + "\n"
if any(token in source for token in ("// AllScan Mods: Manage Favorites", "function amDeleteFavorites(", 'id="amPanel"', "AM_SCRIPT", "$amRevision", "// End Manage Favorites")):
    old = legacy in source
    prior = handler.replace(marker, legacy) if old else handler
    # Migrate only the exact prior handler, preserving local edits on mismatch.
    previous = prior.replace(backend.splitlines()[1] + "\n", "", 1).replace(
        r"(?:Favorite Description v1\.93|Card v2\.11)", r"Favorite Description v1\.93")
    upgrade = source.count(previous + start) == 1
    if upgrade:
        source = source.replace(previous + start, prior + start, 1)
    tail = suffix.replace("v2.03", "v2.01") if old else suffix
    blocks = (prior + start, revision + table, panel + anchor, end + prefix, tail)
    if not all(source.count(part) == 1 for part in blocks) or source.count("function amDeleteFavorites(") != 1:
        sys.exit("ERROR: Incomplete or modified Manage Favorites blocks. Review index.php and its backups.")
    installed = source.split(end + prefix, 1)[1].split(tail, 1)[0]
    if old:
        # Both v2.01 and v2.02 shipped this exact JavaScript.
        if hashlib.sha256(installed.encode()).hexdigest() != "dcb911473a76872ea92c0665ede2cca1d0cc2b3ce4f464058580a978ea25863f":
            sys.exit("ERROR: Modified Manage Favorites script. Review index.php before upgrading.")
        source = source.replace(prior, handler, 1).replace(prefix + installed + tail, prefix + script + suffix, 1)
    elif installed != script:
        sys.exit("ERROR: Installed Manage Favorites JavaScript differs from the current release.")
    elif not upgrade:
        sys.exit(0)
else:
    source = source.replace(start, handler + start)
    source = source.replace(table, revision + table)
    source = source.replace(anchor, panel + anchor)
    source = source.replace(end, end + prefix + script + suffix)
index.write_bytes(source.encode())
