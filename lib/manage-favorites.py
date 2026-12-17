#!/usr/bin/env python3
"""AllScan Mods v2.02 (v1.14 compatibility)
Original v2.01 | 2026-12-13T20:46:00-05:00 | Created by KE2HNI
Stage the authenticated handler and controls together in the main controller.
"""
from pathlib import Path
import sys

root = Path(__file__).resolve().parent
index = Path(sys.argv[1])
source = index.read_bytes().decode()
marker = "// AllScan Mods: Manage Favorites v2.01"
if marker in source:
    if not all(key in source for key in ("function amDeleteFavorites(", 'id="amPanel"', "manage.onclick =", "// End Manage Favorites v2.01")):
        sys.exit("ERROR: Incomplete Manage Favorites installation. Restore the previous index.php backup.")
    sys.exit(0)

# Match the controller after authentication and before any page output.
start = "// Load node and host definitions"
table = "h2('Favorites');"
end = "showFavsSelect($favsFiles, $favsFile);"
if not all(source.count(k) == 1 for k in (start, table, end)) or not (
        0 <= source.find('if(!readOk())') < source.index(start) < source.index(table) < source.index(end)):
    # Fail closed on unexpected layouts in the reviewed Keyed releases.
    if sys.argv[2] not in ("v1.08", "v1.09", "v1.14"):
        print("Older controller layout. Keeping native Favorites deletion.")
        sys.exit(0)
    sys.exit("ERROR: Unexpected Favorites controller. No Manage Favorites changes made.")

backend = (root / "manage-favorites.php").read_text(encoding="utf-8")
script = (root / "manage-favorites.js").read_text(encoding="utf-8")
if not backend.startswith("<?php\n") or "manage.onclick =" not in script:
    sys.exit("ERROR: Missing Manage Favorites source.")
source = source.replace(start, marker + "\n" + backend[6:] + "\n" + start)
# Bind the rendered list to a file revision before AllScan reads the entries.
source = source.replace(table, """$amRevision = modifyOk() && !empty($favsFile) ? @hash_file('sha256', $favsFile) : false;
""" + table)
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
source = source.replace(anchor, panel + anchor)
source = source.replace(end, end + """
if ($amRevision && !empty($favList)) {
    echo <<<'AM_SCRIPT'
<script>
""" + script + """
</script>
AM_SCRIPT;
}
// End Manage Favorites v2.01
""")
index.write_bytes(source.encode())
