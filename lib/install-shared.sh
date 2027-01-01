# v2.20 | 2027-01-01T13:26:00-05:00 | Created by KE2HNI
# Use the multi-node stats path for AllScan v1.21 and retain upstream polling.
# v2.19 | 2026-12-29T20:16:00-05:00 | Created by KE2HNI
# v2.14 | 2026-12-28T23:07:00-05:00 | Created by KE2HNI
# v2.13 | 2026-12-28T13:45:23-05:00 | Created by KE2HNI
# v2.12 | 2026-12-27T22:53:00-05:00 | Created by KE2HNI
# v2.11 | 2026-12-21T23:54:00-05:00 | Created by KE2HNI
# v2.10 | 2026-12-21T22:23:00-05:00 | Created by KE2HNI
# v2.09 | 2026-12-21T21:57:00-05:00 | Created by KE2HNI
# These releases share live sorting and the hybrid renderer installer.
live_sort=false
case "$allscan_version" in v1.15|v1.16|v1.18|v1.19|v1.2|v1.21) live_sort=true ;; esac
# v2.08 | 2026-12-20T14:56:00-05:00 | Created by KE2HNI
# Move only the existing control. Keep the optional Schedule expression with DTMF.
stage_local_mon() {
    python3 - "$1" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_bytes()
monitor = rb"""<input type=button value="Monitor" onClick="connectNode(\'monitor\');">"""
local = rb"""<input type=button value="Local Mon" onClick="connectNode(\'localmonitor\');">"""
if source.count(monitor) != 1 or source.count(local) != 1:
    sys.exit("ERROR: Unexpected Monitor controls. Review viewUtils.php before moving Local Mon.")
nl = b'\r\n' if monitor + b'\r\n' in source else b'\n'
if monitor + nl + local + nl + b'<br>' in source:
    sys.exit(0)
if monitor + nl + b'<br>' not in source or local + nl + b'<input type=button value="DTMF"' not in source:
    sys.exit("ERROR: Unrecognized Local Mon layout. Review viewUtils.php.")
source = source.replace(local + nl, b'', 1)
path.write_bytes(source.replace(monitor + nl, monitor + nl + local + nl, 1))
PY
}

# Integrated releases need only the view file for this layout upgrade.
apply_local_mon_live() (
    set -e
    local tmp backup
    tmp=$(mktemp -d /tmp/allscan-local-mon.XXXXXX)
    trap 'rm -rf -- "$tmp"' EXIT
    cp -- "$VIEW_FILE" "$tmp/viewUtils.php"
    stage_local_mon "$tmp/viewUtils.php"
    if cmp -s "$VIEW_FILE" "$tmp/viewUtils.php"; then
        echo "Local Mon already follows Monitor. No changes made."
        return 0
    fi
    if command -v php >/dev/null 2>&1; then php -l "$tmp/viewUtils.php" >/dev/null; fi
    backup=$VIEW_FILE.before-local-mon-v2.08-$(date +%Y%m%d-%H%M%S-%N)
    [[ ! -e $backup ]] || { echo "ERROR: Local Mon backup already exists." >&2; return 1; }
    cp -a -- "$VIEW_FILE" "$backup"
    if ! cp -- "$tmp/viewUtils.php" "$VIEW_FILE" || ! cmp -s "$tmp/viewUtils.php" "$VIEW_FILE"; then
        echo "ERROR: Local Mon update failed. Restoring $backup" >&2
        cp -a -- "$backup" "$VIEW_FILE"
        return 1
    fi
    echo "Local Mon moved beside Monitor. Backup: $backup"
)

# v2.07 | 2026-12-20T11:58:00-05:00 | Created by KE2HNI
# v2.06 | 2026-12-17T22:22:00-05:00 | Created by KE2HNI
# v2.05 | 2026-12-17T19:17:00-05:00 | Created by KE2HNI
# v2.04 | 2026-12-17T18:52:00-05:00 | Created by KE2HNI
# Inject only after the native Keyed renderer, synchronizing the two activity cells.
apply_keyed_activity_live() (
    set -e
    local tmp backup
    tmp=$(mktemp -d /tmp/allscan-keyed.XXXXXX)
    trap 'rm -rf -- "$tmp"' EXIT
    python3 - "$JS_FILE" "$MODS_DIR/lib/keyed-activity.js" "$tmp/main.js" <<'PY'
from pathlib import Path
import hashlib
import sys

live, helper, staged = map(Path, sys.argv[1:])
source = live.read_bytes()
script = helper.read_text(encoding="utf-8").encode()
anchor = b"\t\t// Highlight Rx% column green,"
old_hook = b"\t\tamKeyedActivity(cells[5], s);\n"
# v1.14 passes the scalar average. Older dashboards track averages by node.
average = b"txAvg" if b"setStatCell(cells[5], s.ktf," in source else b"txAvg[node]"
hook205 = b"\t\tamKeyedActivity(cells[5], s, " + average + b", convertRange);\n"
hook = b"\t\tamKeyedActivity(cells[5], s, cells[0]);\n"
block = b"\n// AllScan Mods Keyed v2.06\n" + script + b"// End AllScan Mods Keyed\n"
if source.count(anchor) != 1 or script.count(b"function amKeyedActivity(") != 1:
    sys.exit("ERROR: Unexpected Keyed layout or missing helper. main.js was not patched.")
# Migrate only the exact shipped hook and helper for each prior version.
end = b"// End AllScan Mods Keyed\n"
for version, prior, expected in (
    (b"v2.04", old_hook, "239edf76708c3da80a54c609d558c61c0f55614a9de5171afa70c21ef288e0be"),
    (b"v2.05", hook205, "e67c60ea14e3e6ee48a2103ccb63392173f6f06c47d7fd9279a0cc8e22839e63"),
):
    start = b"\n// AllScan Mods Keyed " + version + b"\n"
    if start not in source:
        continue
    before, _, remainder = source.partition(start)
    body, _, after = remainder.partition(end)
    if (hashlib.sha256(start + body + end).hexdigest() != expected
            or source.count(end) != 1 or before.count(prior + anchor) != 1):
        sys.exit("ERROR: Modified Keyed patch. Review main.js and its matching backup.")
    source = before.replace(prior + anchor, hook + anchor) + block + after
    break
if b"amKeyedActivity" in source or b"AllScan Mods Keyed" in source or b"amKeyedSamples" in source:
    if source.count(hook + anchor) != 1 or source.count(block) != 1 or source.count(end) != 1 or source.count(b"amKeyedActivity") != 2:
        sys.exit("ERROR: Incomplete or modified Keyed patch. Review main.js and its matching backup.")
else:
    source = source.replace(anchor, hook + anchor) + block
staged.write_bytes(source)
PY
    if cmp -s "$JS_FILE" "$tmp/main.js"; then
        echo "Keyed activity is already installed. No changes made."
        return 0
    fi
    if command -v node >/dev/null 2>&1; then node --check "$tmp/main.js"; fi
    backup=$JS_FILE.before-keyed-v2.06-$(date +%Y%m%d-%H%M%S-%N)
    [[ ! -e $backup ]] || { echo "ERROR: Keyed backup already exists." >&2; return 1; }
    cp -a -- "$JS_FILE" "$backup"
    if ! cp -- "$tmp/main.js" "$JS_FILE" || ! cmp -s "$tmp/main.js" "$JS_FILE"; then
        echo "ERROR: Keyed installation failed. Restoring $backup." >&2
        cp -a -- "$backup" "$JS_FILE"
        return 1
    fi
    echo "Keyed activity installed. Backup: $backup"
)

# v2.03 | 2026-12-17T11:27:00-05:00 | Created by KE2HNI
# Sourced after version and path validation by both installers.
# Keep the bulk and single delete handlers in one staged, recoverable controller.
apply_manage_favorites_live() (
    set -e
    local tmp backup
    tmp=$(mktemp -d /tmp/allscan-manage.XXXXXX)
    trap 'rm -rf -- "$tmp"' EXIT
    cp -- "$INDEX_FILE" "$tmp/index.php"
    python3 "$MODS_DIR/lib/manage-favorites.py" "$tmp/index.php" "$allscan_version"
    if cmp -s "$INDEX_FILE" "$tmp/index.php"; then
        echo "Manage Favorites check complete. No changes made."
        return 0
    fi
    if command -v php >/dev/null 2>&1; then php -l "$tmp/index.php" >/dev/null; fi
    if command -v node >/dev/null 2>&1; then node --check "$MODS_DIR/lib/manage-favorites.js"; fi
    backup=$INDEX_FILE.before-manage-favorites-v2.11-$(date +%Y%m%d-%H%M%S-%N)
    [[ ! -e $backup ]] || { echo "ERROR: Backup already exists: $backup" >&2; return 1; }
    cp -a -- "$INDEX_FILE" "$backup"
    if ! cp -- "$tmp/index.php" "$INDEX_FILE" || ! cmp -s "$tmp/index.php" "$INDEX_FILE"; then
        cp -a -- "$backup" "$INDEX_FILE"
        echo "ERROR: Manage Favorites failed. Restored $backup." >&2
        return 1
    fi
    echo "Manage Favorites installed. Backup: $backup"
)

previous_favorite_label_mod_present() {
    local file
    for file in "$INDEX_FILE" "$VIEW_FILE" "$JS_FILE" "$FAVS_UTILS_FILE" "$SIMPLE_INDEX_FILE" "$SIMPLE_JS_FILE" "$CSS_FILE"; do
        [[ -f $file ]] || continue
        if grep -Eq 'TouchGUI favorite labels v1\.22|favoriteEditTouchguiLabel|data-fav-touchgui-label|TouchGUI favorite card label|TouchGUI card label override|Read TouchGUI favorite labels|TouchGUI favorite card label JSON|Use complete favorite name in editor|Preserve full favorite name for editor|Use original favorite label in editor|Favorites editor helper text v1\.25|Favorites editor field labels v1\.29|TouchGUI favorite-label help order' "$file"; then
            return 0
        fi
    done
    return 1
}

if previous_favorite_label_mod_present; then
    echo "ERROR: This installation contains the earlier Mods-only Favorites label edits. Reinstall the matching unmodified official AllScan files, then rerun AllScan Mods. No files changed." >&2
    exit 1
fi


favorite_editor_label_present() {
    grep -Fq '<!-- AllScan Mods: 50-character call-sign-free Favorites editor label v1.94. -->' "$VIEW_FILE" &&
    grep -Fq 'favoriteEditDescription' "$VIEW_FILE" &&
    grep -Fq 'favoriteEditDescriptionHint' "$VIEW_FILE" &&
    grep -Eq 'id="favoriteEditDescription" maxlength="(20|50|120)"' "$VIEW_FILE" &&
    grep -Fq 'Favorites Description editor v1.93.' "$INDEX_FILE" &&
    grep -Fq 'favoriteEditDescriptionHint' "$CSS_FILE" &&
    grep -Fq 'Call-sign-free Favorites editor value v1.43.' "$FAVS_UTILS_FILE" &&
    grep -Fq '<div class="favoriteEditHint">The callsign is added automatically. 50 characters max.</div>' "$VIEW_FILE" &&
    grep -Fq 'Favorites editor call-sign hint v1.43.' "$CSS_FILE" &&
    grep -Fq '.favEditPanel label {display:block;margin-top:7px;color:#edc;font-size:12px;}' "$CSS_FILE" &&
    grep -Fq 'font-size:10px;font-weight:normal;' "$CSS_FILE" &&
    grep -Fq 'maxlength="50"' "$VIEW_FILE" &&
    grep -Fq 'no more than 50 plain-text characters' "$INDEX_FILE" &&
    grep -Fq 'newLabel.length > 50' "$JS_FILE" &&
    grep -Fq 'strlen($newLabel) > 50' "$INDEX_FILE" &&
    grep -Fq '$editName = substr($name, 0, 50);' "$FAVS_UTILS_FILE"
}

# Patch the upstream Favorites builder and table CSS without changing other columns.
favorites_name_auto_width_present() {
    grep -Fq 'AllScan Mods: Keep the complete callsign-prefixed Favorites Name visible v1.90.' "$FAVS_UTILS_FILE" &&
    grep -Fq 'AllScan Mods: Let the complete Favorites Name determine its column width v1.90.' "$CSS_FILE" &&
    grep -Fq 'AllScan Mods: Keep custom Favorites Names in the Name column v1.92.' "$FAVS_UTILS_FILE"
}

apply_favorites_name_auto_width_live() {
    if favorites_name_auto_width_present; then
        echo "Favorites Name auto-width is already installed. No changes made."
        return 0
    fi
    local work_dir timestamp favs_backup css_backup
    work_dir=$(mktemp -d /tmp/allscan-favorites-name.XXXXXX)
    cp -- "$FAVS_UTILS_FILE" "$work_dir/favsUtils.php"
    cp -- "$CSS_FILE" "$work_dir/main.css"
    python3 - "$work_dir/favsUtils.php" "$work_dir/main.css" <<'PY'
from pathlib import Path
import sys

favs_path, css_path = map(Path, sys.argv[1:3])
favs = favs_path.read_text(encoding="utf-8")
css = css_path.read_text(encoding="utf-8")
old = "\t\t// Shorten long names\n\t\tif(strlen($name) > 33)\n\t\t\t$name = substr($name, 0, 33) . '&hellip;';"
new = "\t\t// AllScan Mods: Keep the complete callsign-prefixed Favorites Name visible v1.90."
old_marker = "\t\t// AllScan Mods: Keep the complete callsign-prefixed Favorites Name visible v1.89."
# Preserve v1.14 location cleanup and remove only the Name length limit.
if "// Shorten long names, remove other redundant info" in favs:
    old = old.split("\n", 1)[1]
if old in favs:
    favs = favs.replace(old, new, 1)
elif old_marker in favs:
    favs = favs.replace(old_marker, new, 1)
elif new not in favs:
    raise SystemExit("ERROR: Expected upstream truncation or a supported v1.89/v1.90 Favorites Name marker.")

# Keep favorite labels in Name; upstream moves them into Description when ASTDB Description is empty.
old_name_to_description = '// Many nodes in astdb have descriptive text in the name field but then a blank description. In this\n\t\t// case, to make the table look more consistent and clean move any text from the name (except for the\n\t\t// call sign) to the description column\n\t\tif(empty($desc) && strlen($name) > strlen($call) && strlen($call) > 2) {\n\t\t\tif(strpos($name, $call) === 0) {\n\t\t\t\t$desc = trim(substr($name, strlen($call)), $trimchars);\n\t\t\t\t$name = $call;\n\t\t\t}\n\t\t}'
new_name_column = '// AllScan Mods: Keep custom Favorites Names in the Name column v1.92.\n\t\t// Description remains sourced from AllStarLink database data.'
if old_name_to_description in favs:
    favs = favs.replace(old_name_to_description, new_name_column, 1)
elif new_name_column not in favs:
    raise SystemExit("ERROR: Expected upstream Name-to-Description fallback or v1.92 marker.")

marker = "td {\nmax-width:32em;\n}"
old_css_marker = "/* AllScan Mods: Let the complete Favorites Name determine its column width v1.89. */"
new_css_marker = "/* AllScan Mods: Let the complete Favorites Name determine its column width v1.90. */"
addition = f"""td {{
max-width:32em;
}}
{new_css_marker}
table.favs th:nth-child(3), table.favs td:nth-child(3) {{
width:max-content;
max-width:none;
white-space:nowrap;
}}"""
if addition not in css:
    if old_css_marker in css:
        css = css.replace(old_css_marker, new_css_marker, 1)
    else:
        if css.count(marker) != 1:
            raise SystemExit("ERROR: Expected the shared table-cell width rule exactly once.")
        css = css.replace(marker, addition, 1)

favs_path.write_text(favs, encoding="utf-8")
css_path.write_text(css, encoding="utf-8")
PY
    if command -v php >/dev/null 2>&1; then php -l "$work_dir/favsUtils.php" >/dev/null; fi
    timestamp=$(date +%Y%m%d-%H%M%S)
    favs_backup=$FAVS_UTILS_FILE.before-favorites-name-v1.92-$timestamp
    css_backup=$CSS_FILE.before-favorites-name-v1.92-$timestamp
    if ! cp -a -- "$FAVS_UTILS_FILE" "$favs_backup" || ! cp -a -- "$CSS_FILE" "$css_backup"; then
        rm -rf -- "$work_dir"
        echo "ERROR: Could not create Favorites Name recovery copies; no files changed." >&2
        return 1
    fi
    if ! cp -- "$work_dir/favsUtils.php" "$FAVS_UTILS_FILE" || ! cp -- "$work_dir/main.css" "$CSS_FILE"; then
        cp -a -- "$favs_backup" "$FAVS_UTILS_FILE"
        cp -a -- "$css_backup" "$CSS_FILE"
        rm -rf -- "$work_dir"
        echo "ERROR: Favorites Name update failed; original files were restored." >&2
        return 1
    fi
    rm -rf -- "$work_dir"
    echo "Favorites Name auto-width installed. Backups: $favs_backup and $css_backup"
}

apply_favorite_description_live() (
    # Check every layer so restoring a single file repairs its card support.
    # A restored pre-Description main.js needs repair even when PHP and CSS match.
    if grep -Fq 'amSavedOrder' "$JS_FILE" &&
       grep -Fq '$amKeepOrder' "$INDEX_FILE" &&
       grep -Fq 'data-fav-card=' "$INDEX_FILE" &&
       grep -Fq 'id="favoriteEditCard" maxlength="20"' "$VIEW_FILE" &&
       grep -Fq 'rnode.dataset.amCard' "$JS_FILE" &&
       grep -Fq 'amCardOverrides' "$FAVS_UTILS_FILE" &&
       grep -Fq '.amOrderNode' "$CSS_FILE" &&
       grep -Fq "'amCard' =>" "$SIMPLE_INDEX_FILE" &&
       grep -Fq 'escapeHtml(amCardText(channel))' "$SIMPLE_JS_FILE" &&
       grep -Fq 'one-line card v2.11' "$SIMPLE_CSS_FILE" &&
       grep -Fq 'function toggleFavoriteDescriptionSource()' "$JS_FILE" &&
       grep -Fq "getElementById('editdescdb').value = useDatabaseDescription" "$JS_FILE" &&
       grep -Fq 'id="editdescdb"' "$VIEW_FILE" &&
       ! grep -Fq '$favoriteDescriptionLines = @file($favsFile, FILE_IGNORE_NEW_LINES);' "$FAVS_UTILS_FILE" &&
       ! grep -Fq 'Remove any existing override for this favorite before appending' "$INDEX_FILE" &&
       grep -Fq 'Favorites Description editor v1.93.' "$INDEX_FILE" &&
       grep -Fq 'favoriteEditDescriptionHint' "$VIEW_FILE" &&
       grep -Fq 'favoriteEditDescriptionHint">50 characters max.' "$VIEW_FILE" &&
       grep -Fq 'id="favoriteEditDescription" maxlength="50"' "$VIEW_FILE" &&
       grep -Fq 'strlen($newDescription) > 50 ' "$INDEX_FILE" &&
       grep -Fq 'newDescription.length > 50 ' "$JS_FILE" &&
       grep -Fq 'Description must be 50 plain-text characters' "$INDEX_FILE" &&
       grep -Fq 'Description must be 50 plain-text characters' "$JS_FILE" &&
       ! grep -Fq '<textarea id="favoriteEditDescription"' "$VIEW_FILE" &&
       grep -Fq 'favoriteEditDescriptionHint' "$CSS_FILE" &&
       grep -Fq 'Favorites Order field outline v1.95.' "$CSS_FILE" &&
       grep -Fq 'favoriteEditDescription' "$VIEW_FILE" &&
       grep -Fq 'databaseDescription' "$FAVS_UTILS_FILE"; then
        echo "Favorites Description editor is already installed. No changes made."
        return 0
    fi
    local work_dir timestamp i
    local -a originals staged backups
    work_dir=$(mktemp -d /tmp/allscan-favorite-description.XXXXXX)
    trap 'rm -rf -- "$work_dir"' EXIT
    staged=("$work_dir/index.php" "$work_dir/viewUtils.php" "$work_dir/main.js" "$work_dir/favsUtils.php" "$work_dir/main.css")
    originals=("$INDEX_FILE" "$VIEW_FILE" "$JS_FILE" "$FAVS_UTILS_FILE" "$CSS_FILE")
    staged+=("$work_dir/simple-index.php" "$work_dir/simple.js" "$work_dir/simple.css")
    originals+=("$SIMPLE_INDEX_FILE" "$SIMPLE_JS_FILE" "$SIMPLE_CSS_FILE")
    for i in "${!originals[@]}"; do cp -- "${originals[$i]}" "${staged[$i]}"; done
    python3 "$FAVORITE_DESCRIPTION_PATCH" "${staged[@]}"
    if command -v node >/dev/null 2>&1; then node --check "${staged[6]}"; fi
    if command -v php >/dev/null 2>&1; then php -l "${staged[5]}" >/dev/null; fi
    if command -v node >/dev/null 2>&1; then node --check "${staged[2]}"; fi
    if command -v php >/dev/null 2>&1; then
        php -l "${staged[0]}" >/dev/null
        php -l "${staged[1]}" >/dev/null
        php -l "${staged[3]}" >/dev/null
    fi
    for i in "${!originals[@]}"; do
        if cmp -s "${originals[$i]}" "${staged[$i]}"; then continue; fi
        # A rapid upgrade or repair may share a second with an existing backup.
        timestamp=$(date +%Y%m%d-%H%M%S-%N)
        backups[$i]=${originals[$i]}.before-favorite-description-v2.19-$timestamp
        [[ ! -e ${backups[$i]} ]] || { rm -rf -- "$work_dir"; echo "ERROR: Description backup path already exists; no files changed." >&2; return 1; }
    done
    for i in "${!originals[@]}"; do
        [[ -n ${backups[$i]:-} ]] || continue
        # Finish all backups before publishing any of the staged files.
        cp -a -- "${originals[$i]}" "${backups[$i]}"
    done
    for i in "${!backups[@]}"; do
        if ! cp -- "${staged[$i]}" "${originals[$i]}" || ! cmp -s "${staged[$i]}" "${originals[$i]}"; then
            echo "ERROR: Description write failed. Restoring from ${backups[*]}" >&2
            for i in "${!backups[@]}"; do
                cp -a -- "${backups[$i]}" "${originals[$i]}" || echo "ERROR: Restore ${backups[$i]} manually." >&2
            done
            return 1
        fi
    done
    echo "Favorites Description editor installed. Backups: ${backups[*]}"
)

apply_favorite_editor_label_live() {
    if favorite_editor_label_present; then
        echo "Favorites editor already uses the shared call-sign-free 50-character label. No changes made."
        return 0
    fi
    local work_dir timestamp i
    local -a originals staged backups
    work_dir=$(mktemp -d /tmp/allscan-favorite-editor.XXXXXX)
    staged=("$work_dir/index.php" "$work_dir/viewUtils.php" "$work_dir/main.js" "$work_dir/favsUtils.php" "$work_dir/main.css")
    originals=("$INDEX_FILE" "$VIEW_FILE" "$JS_FILE" "$FAVS_UTILS_FILE" "$CSS_FILE")
    for i in "${!originals[@]}"; do cp -- "${originals[$i]}" "${staged[$i]}"; done
    python3 "$FAVORITE_EDITOR_PATCH" "${staged[0]}" "${staged[1]}" "${staged[2]}" "${staged[3]}" "${staged[4]}"
    if command -v node >/dev/null 2>&1; then node --check "${staged[2]}"; fi
    if command -v php >/dev/null 2>&1; then
        php -l "${staged[0]}" >/dev/null
        php -l "${staged[1]}" >/dev/null
        php -l "${staged[3]}" >/dev/null
    fi
    local unchanged=true
    for i in "${!originals[@]}"; do
        if ! cmp -s "${originals[$i]}" "${staged[$i]}"; then unchanged=false; fi
    done
    if [[ $unchanged == true ]]; then
        rm -rf -- "$work_dir"
        echo "Favorites editor label changes already installed. No changes made."
        return 0
    fi
    timestamp=$(date +%Y%m%d-%H%M%S)
    for i in "${!originals[@]}"; do
        backups[$i]=${originals[$i]}.before-favorite-editor-label-$timestamp
        [[ ! -e ${backups[$i]} ]] || { rm -rf -- "$work_dir"; echo "ERROR: Favorites editor backup path already exists; no files changed." >&2; return 1; }
    done
    for i in "${!originals[@]}"; do cp -a -- "${originals[$i]}" "${backups[$i]}"; done
    for i in "${!originals[@]}"; do
        if ! cp -- "${staged[$i]}" "${originals[$i]}"; then
            for i in "${!originals[@]}"; do cp -a -- "${backups[$i]}" "${originals[$i]}"; done
            rm -rf -- "$work_dir"
            echo "ERROR: Favorites editor patch failed; original files were restored." >&2
            return 1
        fi
    done
    rm -rf -- "$work_dir"
    echo "Favorites editor label installed. Backups: ${backups[*]}"
}

# AllScan Mods v1.98: add the side-by-side schedule layout through the shared helper.
schedule_actions_present() {
    grep -Fq 'AllScan Mods: Editable grouped schedule actions v1.97.' "$SCHEDULE_API_FILE" &&
    grep -Fq 'AllScan Mods: Group schedule actions by node v1.98.' "$VIEW_FILE" &&
    grep -Fq 'AllScan Mods: Edit and group scheduled actions by node v1.97.' "$JS_FILE" &&
    grep -Fq 'AllScan Mods: Schedule form/list side-by-side layout v1.98.' "$CSS_FILE"
}

schedule_actions_v197_present() {
    grep -Fq 'AllScan Mods: Editable grouped schedule actions v1.97.' "$SCHEDULE_API_FILE" &&
    grep -Fq 'AllScan Mods: Group schedule actions by node v1.97.' "$VIEW_FILE" &&
    grep -Fq 'AllScan Mods: Edit and group scheduled actions by node v1.97.' "$JS_FILE" &&
    grep -Fq 'AllScan Mods: Grouped schedule action rows v1.97.' "$CSS_FILE"
}

schedule_actions_legacy_present() {
    grep -Fq "case 'edit':" "$SCHEDULE_API_FILE" &&
    grep -Fq 'var schedEditingId' "$JS_FILE" &&
    grep -Fq 'id="schedSubmit"' "$VIEW_FILE" &&
    grep -Fq '.schedRule' "$CSS_FILE"
}

apply_scheduled_actions_live() {
    # The reviewed schedule releases use the same API.
    [[ $allscan_version == v1.06 || $allscan_version == v1.08 || $allscan_version == v1.09 || $allscan_version == v1.14 || $live_sort == true ]] || return 0
    [[ -f $SCHEDULE_API_FILE ]] || { echo "ERROR: Required AllScan schedule API not found: $SCHEDULE_API_FILE" >&2; return 1; }
    [[ -f $SCHEDULE_ACTIONS_PATCH ]] || { echo "ERROR: Schedule-actions mod helper is missing: $SCHEDULE_ACTIONS_PATCH" >&2; return 1; }
    if schedule_actions_present; then
        echo "Grouped, editable schedule actions are already installed. No changes made."
        return 0
    fi
    if schedule_actions_legacy_present && ! schedule_actions_v197_present; then
        echo "A compatible earlier grouped schedule editor is already installed. No changes made."
        return 0
    fi
    local work_dir timestamp i
    local -a originals staged backups
    work_dir=$(mktemp -d /tmp/allscan-scheduled-actions.XXXXXX)
    originals=("$SCHEDULE_API_FILE" "$VIEW_FILE" "$JS_FILE" "$CSS_FILE")
    staged=("$work_dir/schedule.php" "$work_dir/viewUtils.php" "$work_dir/main.js" "$work_dir/main.css")
    for i in "${!originals[@]}"; do cp -- "${originals[$i]}" "${staged[$i]}"; done
    python3 "$SCHEDULE_ACTIONS_PATCH" "${staged[@]}"
    if command -v node >/dev/null 2>&1; then node --check "${staged[2]}"; fi
    if command -v php >/dev/null 2>&1; then php -l "${staged[0]}" >/dev/null && php -l "${staged[1]}" >/dev/null; fi
    timestamp=$(date +%Y%m%d-%H%M%S)
    for i in "${!originals[@]}"; do
        backups[$i]=${originals[$i]}.before-scheduled-actions-v1.98-$timestamp
        [[ ! -e ${backups[$i]} ]] || { rm -rf -- "$work_dir"; echo "ERROR: Schedule backup already exists; no schedule files changed." >&2; return 1; }
    done
    for i in "${!originals[@]}"; do
        if ! cp -a -- "${originals[$i]}" "${backups[$i]}"; then
            rm -rf -- "$work_dir"
            echo "ERROR: Could not create schedule recovery copies; no schedule files changed." >&2
            return 1
        fi
    done
    for i in "${!originals[@]}"; do
        if ! cp -- "${staged[$i]}" "${originals[$i]}"; then
            for i in "${!originals[@]}"; do cp -a -- "${backups[$i]}" "${originals[$i]}"; done
            rm -rf -- "$work_dir"
            echo "ERROR: Schedule update failed; original schedule files were restored." >&2
            return 1
        fi
    done
    rm -rf -- "$work_dir"
    echo "Grouped, editable schedule actions installed. Backups: ${backups[*]}"
}

touchgui_activity_present() {
    grep -Fq 'AllScan Mods: TouchGUI activity colors, Rx%/LCnt, main-table color mapping and rounded value badges v1.18.' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI matching callsign removal v1.18' "$SIMPLE_JS_FILE" &&
    grep -Fq 'AllScan Mods: TouchGUI activity colors, Rx%/LCnt, main-table color mapping and rounded value badges v1.17.' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'function formatTouchguiStatusMessage(msg)' "$SIMPLE_JS_FILE" &&
    grep -Fq 'function getChannelStats()' "$SIMPLE_JS_FILE" &&
    grep -Fq 'function updateChannelActivity(stats)' "$SIMPLE_JS_FILE" &&
    grep -Fq 'function convertActivityRange(value, min, max)' "$SIMPLE_JS_FILE" &&
    grep -Fq 'function getChannelStatsNodes()' "$SIMPLE_JS_FILE" &&
    grep -Fq 'nodes.indexOf(node) < 0' "$SIMPLE_JS_FILE" &&
    grep -Fq 'activity.rxPct' "$SIMPLE_JS_FILE" &&
    grep -Fq 'activity.linkCnt' "$SIMPLE_JS_FILE" &&
    grep -Fq "rx.textContent = hasRx ? String(activity.rxPct) + '%' : '—';" "$SIMPLE_JS_FILE" &&
    grep -Fq 'links.textContent = activity.linkCnt === undefined' "$SIMPLE_JS_FILE" &&
    grep -Fq 'border-radius:8px;' "$SIMPLE_CSS_FILE" &&
    grep -A7 -F '.channel-stats {' "$SIMPLE_CSS_FILE" | grep -Fq 'font-size:12px;' &&
    [[ $(grep -Fc 'border-radius:8px;' "$SIMPLE_CSS_FILE") -ge 2 ]] &&
    grep -Fq 'channel-side' "$SIMPLE_JS_FILE" &&
    grep -Fq 'channel-content' "$SIMPLE_JS_FILE" &&
    grep -Fq 'function fitChannelMeta(button)' "$SIMPLE_JS_FILE" &&
    grep -Fq 'function fitChannelLabel(button)' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI adaptive title fit v1.45' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI callsign-first card content v1.46' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI top-aligned callsign with description gap v1.47' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI bold node/callsign line v1.48' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI landscape callsign fit v1.50' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI connected banner callsign v1.51' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI three-row card data v1.52' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI three-row card styling v1.52' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI row text width fit v1.53' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI aqua row spacing v1.53' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI aqua description font size v1.54' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI responsive description sizing v1.55' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI centered node line v1.55' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI measured aqua row fit v1.57' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI note separation v1.56' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI aqua near-fit migration v1.59' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI near-fit overflow visibility v1.60' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI bottom-aligned note row v1.58' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI raised white note row v1.60' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI aqua row alignment and note clearance v1.61' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI white note glyph clearance v1.62' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI name and location card rows v1.63' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI name/description similarity v1.64' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI description/location duplicate cleanup v1.68' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI adjacent card-row overlap cleanup v1.68' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI US/USA note-location collapse v1.69' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI aqua descender clearance v1.70' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI card text descender clearance v1.71' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI card-edge descender visibility v1.73' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI white name/location spacing v1.76' "$SIMPLE_CSS_FILE" &&
    grep -Fq '.channel-note-name + .channel-location { position:relative; top:2px; }' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI card row spacing balance v1.82' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI white row breathing room v1.83' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI original white text font restored v1.86' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI balanced white text line spacing v1.87' "$SIMPLE_CSS_FILE" &&
    ! grep -Fq 'TouchGUI white card Arial font test v1.84' "$SIMPLE_CSS_FILE" &&
    ! grep -Fq 'TouchGUI white card Tahoma font test v1.85' "$SIMPLE_CSS_FILE" &&
    ! grep -Fq 'TouchGUI aqua description 14.3px test v1.74' "$SIMPLE_CSS_FILE" &&
    ! grep -Fq 'TouchGUI card text 14.3px test v1.75' "$SIMPLE_CSS_FILE" &&
    grep -Fq "fitChannelText(button.querySelector('.channel-description'), 18, 13);" "$SIMPLE_JS_FILE" &&
    grep -Fq '.channel-btn { overflow:visible; }' "$SIMPLE_CSS_FILE" &&
    grep -Fq '.channel-note { line-height:1.05; margin-bottom:0; }' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI row centering and descender clearance v1.65' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI name/location row fit v1.63' "$SIMPLE_JS_FILE" &&
    grep -Fq 'TouchGUI name/location card row styling v1.63' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'font-size:13px;' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'function fitTouchguiCardText()' "$SIMPLE_JS_FILE" &&
    grep -Fq 'number < 3000000' "$SIMPLE_JS_FILE" &&
    grep -Fq 'simple.txTim[node] = now' "$SIMPLE_JS_FILE" &&
    grep -Fq 'responseData.retcode == 429' "$SIMPLE_JS_FILE" &&
    grep -Fq 'convertActivityRange(2 * rxPct, 10, 30)' "$SIMPLE_JS_FILE" &&
    grep -Fq 'convertActivityRange(3 * linkCount, 15, 30)' "$SIMPLE_JS_FILE" &&
    grep -Fq "button.style.backgroundColor = '';" "$SIMPLE_JS_FILE" &&
    grep -Fq '.channel-side' "$SIMPLE_CSS_FILE" &&
    grep -Fq '.channel-content' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI centered card text v1.17' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'Responsive TouchGUI label auto-fit v1.37' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'TouchGUI single-line label fit v1.37' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'display:block; width:calc(100% + 1.5ch); max-width:none; min-width:0;' "$SIMPLE_CSS_FILE" &&
    grep -Fq '@media (orientation: portrait)' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'width:calc(100% + 1.5ch);' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'max-width:none;' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'overflow:visible;' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'left:-1.5ch;' "$SIMPLE_CSS_FILE" &&
    grep -Fq "window.matchMedia && window.matchMedia('(orientation: portrait)').matches" "$SIMPLE_JS_FILE" &&
    grep -Fq 'var scaleFactor = isPortrait ? 0.90 : 0.96;' "$SIMPLE_JS_FILE" &&
    ! grep -Fq '.channel-btn[data-activity="active"]' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'height:100dvh' "$SIMPLE_CSS_FILE" &&
    grep -Fq '.simple-footer { display:grid; }' "$SIMPLE_CSS_FILE" &&
    grep -Fq '.simple-footer { height:auto; min-height:30px; flex:0 0 auto; overflow:visible; }' "$SIMPLE_CSS_FILE" &&
    grep -Fq '@media (max-width:430px)' "$SIMPLE_CSS_FILE" &&
    grep -Fq '@media (max-width:380px)' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'font-size:9px; line-height:1.15;' "$SIMPLE_CSS_FILE" &&
    grep -Fq '.simple-footer #statmsg { grid-column:1 / -1; text-align:center; }' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'white-space:normal; overflow:visible; overflow-wrap:anywhere; min-width:0;' "$SIMPLE_CSS_FILE"
}

apply_touchgui_activity_live() {
    if touchgui_activity_present; then
        echo "Existing TouchGUI features detected; checking for incremental updates."
    fi
    local work_dir stage_js stage_css timestamp js_backup css_backup
    work_dir=$(mktemp -d /tmp/allscan-touchgui-activity.XXXXXX)
    stage_js=$work_dir/simple.js
    stage_css=$work_dir/simple.css
    cp -- "$SIMPLE_JS_FILE" "$stage_js"
    cp -- "$SIMPLE_CSS_FILE" "$stage_css"
    python3 "$TOUCHGUI_ACTIVITY_PATCH" "$stage_js" "$stage_css"
    if command -v node >/dev/null 2>&1; then node --check "$stage_js"; fi
    if cmp -s "$SIMPLE_JS_FILE" "$stage_js" && cmp -s "$SIMPLE_CSS_FILE" "$stage_css"; then
        rm -rf -- "$work_dir"
        echo "TouchGUI activity, statistics, and card layout already installed. No changes made."
        return 0
    fi
    timestamp=$(date +%Y%m%d-%H%M%S)
    js_backup=$SIMPLE_JS_FILE.before-touchgui-activity-$timestamp
    css_backup=$SIMPLE_CSS_FILE.before-touchgui-activity-$timestamp
    [[ ! -e $js_backup && ! -e $css_backup ]] || {
        rm -rf -- "$work_dir"
        echo "ERROR: TouchGUI backup path already exists; no files changed." >&2
        return 1
    }
    cp -a -- "$SIMPLE_JS_FILE" "$js_backup"
    cp -a -- "$SIMPLE_CSS_FILE" "$css_backup"
    if ! cp -- "$stage_js" "$SIMPLE_JS_FILE" || ! cp -- "$stage_css" "$SIMPLE_CSS_FILE"; then
        cp -a -- "$js_backup" "$SIMPLE_JS_FILE"
        cp -a -- "$css_backup" "$SIMPLE_CSS_FILE"
        rm -rf -- "$work_dir"
        echo "ERROR: TouchGUI activity installation failed; original files were restored." >&2
        return 1
    fi
    rm -rf -- "$work_dir"
    echo "TouchGUI activity, statistics, and card layout installed. Backups: $js_backup and $css_backup"
}

# v1.08 removed CSS history comments and added Keyed before Rx% and LCnt.
# Validate the current styles, data positions and stock or modified editor row.
upstream_v108_features_present() {
    # The v1.09 closure exports inline handlers and fits each TouchGUI card separately.
    # v1.14 shares the stats poller and colors between the dashboard and TouchGUI.
    if [[ $allscan_version == v1.14 || $live_sort == true ]]; then
        local shared=$ALLSCAN_DIR/js/common.js
        grep -Fq 'class StatsPoller' "$shared" &&
        grep -Fq 'class TxTracker' "$shared" &&
        grep -Fq 'js/common.js?v=' "$COMMON_FILE" &&
        grep -Fq 'js/common.js?v=' "$SIMPLE_INDEX_FILE" &&
        grep -Fq 'function fitChannelCard(button)' "$SIMPLE_JS_FILE" &&
        grep -Fq 'channel-keyed' "$SIMPLE_JS_FILE" &&
        grep -Fq '.channel-side span {' "$SIMPLE_CSS_FILE" &&
        grep -Fq 'setStatCell(cells[6], s.busyPct,' "$JS_FILE" &&
        grep -Fq 'setStatCell(cells[7], s.linkCnt,' "$JS_FILE" || return 1
    elif [[ $allscan_version == v1.09 ]]; then
        grep -Fq 'function fitChannelCard(button)' "$SIMPLE_JS_FILE" &&
        grep -Fq 'Object.assign(window, {' "$JS_FILE" &&
        grep -Fq 'function schedPost(data, cb)' "$JS_FILE" || return 1
    else
        grep -Fq 'function fitTouchguiCardText()' "$SIMPLE_JS_FILE" || return 1
    fi
    # Retain the original cell and layout checks for v1.08 and v1.09.
    if [[ $allscan_version != v1.14 && $live_sort != true ]]; then
        grep -Fq 'var rxkeyed = cells[5];' "$JS_FILE" &&
        grep -Fq 'var busy = cells[6];' "$JS_FILE" &&
        grep -Fq 'var lcnt = cells[7];' "$JS_FILE" &&
        grep -Fq '.channel-stats {' "$SIMPLE_CSS_FILE" || return 1
    fi
    # v1.15 generates all headers in a loop and re-sorts live stats in JavaScript.
    if [[ $live_sort == true ]]; then
        grep -Fq 'sortFavStats($key)' "$INDEX_FILE" &&
        grep -Fq "'<small>Keyed</small>', '<small>Rx%</small>', '<small>LCnt</small>'" "$INDEX_FILE" &&
        grep -Fq "const FAV_SORT_KEYS = ['num', 'node', 'name', 'desc', 'loc', 'keyed', 'rx', 'lcnt'];" "$JS_FILE" &&
        grep -Fq 'function applyFavSort()' "$JS_FILE" &&
        grep -Fq 'function adjustKeytime(s, tx)' "$shared" || return 1
    else
        if [[ $allscan_version == v1.14 ]]; then
            grep -Fq 'setStatCell(cells[5], s.ktf,' "$JS_FILE" || return 1
        fi
        grep -Fq 'sortFavStats(5); return false;">Keyed' "$INDEX_FILE" &&
        grep -Fq 'sortFavStats(6); return false;">Rx%' "$INDEX_FILE" &&
        grep -Fq 'sortFavStats(7); return false;">LCnt' "$INDEX_FILE" || return 1
    fi
    grep -Fq 'function sortFavStats(' "$JS_FILE" &&
    grep -Fq 'case "Edit Favorite":' "$INDEX_FILE" &&
    grep -Fq 'function openFavoriteEditor(' "$JS_FILE" &&
    grep -Fq 'Save &amp; Close</button>' "$VIEW_FILE" &&
    grep -Fq 'id="automondisc"' "$VIEW_FILE" &&
    grep -Fq 'if($automondisc)' "$CONNECT_FILE" &&
    grep -Fq '.favEditPanel {' "$CSS_FILE" &&
    grep -Fq 'function toggleAutodiscPreference()' "$SIMPLE_JS_FILE" &&
    grep -Fq 'id="autodiscBtn"' "$SIMPLE_INDEX_FILE" &&
    grep -Fq 'grid-template-columns:auto 1fr auto;' "$SIMPLE_CSS_FILE" &&
    grep -Fq 'function updateChannelActivity(stats)' "$SIMPLE_JS_FILE" &&
    grep -Fq 'activity.rxPct' "$SIMPLE_JS_FILE" &&
    grep -Fq 'activity.linkCnt' "$SIMPLE_JS_FILE" &&
    grep -Fq '.channel-content {' "$SIMPLE_CSS_FILE" &&
    grep -Fq '.simple-footer {' "$SIMPLE_CSS_FILE" &&
    grep -Fq -e '$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP, NBSP, $name];' \
              -e '$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP, NBSP, $editName];' "$FAVS_UTILS_FILE"
}

upstream_features_present() {
    [[ $allscan_version == v1.03 || $allscan_version == v1.04 || $allscan_version == v1.05 || $allscan_version == v1.06 ]] || return 1
    grep -Fq 'case "Edit Favorite":' "$INDEX_FILE" &&
    grep -Fq 'sortFavStats(5)' "$INDEX_FILE" &&
    grep -Fq 'sortFavStats(6)' "$INDEX_FILE" &&
    grep -Fq 'Save &amp; Close</button>' "$VIEW_FILE" &&
    grep -Fq 'id="automondisc"' "$VIEW_FILE" &&
    grep -Fq 'function sortFavStats(' "$JS_FILE" &&
    grep -Fq 'function openFavoriteEditor(' "$JS_FILE" &&
    grep -Fq 'if($automondisc)' "$CONNECT_FILE" &&
    grep -Fq 'Local modification: AllScan Favorites editor dialog.' "$CSS_FILE" &&
    grep -Fq 'function toggleAutodiscPreference()' "$SIMPLE_JS_FILE" &&
    grep -Fq 'id="autodiscBtn"' "$SIMPLE_INDEX_FILE" &&
    grep -Fq 'grid-template-columns:auto 1fr auto;' "$SIMPLE_CSS_FILE" &&
    { grep -Fq '$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP, $name];' "$FAVS_UTILS_FILE" ||
      grep -Fq '$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP, $editName];' "$FAVS_UTILS_FILE" ||
      grep -Fq '$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP, $f->label];' "$FAVS_UTILS_FILE"; }
}
# v1.04 includes PR #37; v1.05 and v1.06 include PR #37 and PR #38.
# Require the reviewed feature sets before applying Mods changes.
upstream_v106_features_present() {
    [[ $allscan_version == v1.06 ]] && upstream_features_present && touchgui_activity_present
}

upstream_integrated_features_present() {
    { [[ $allscan_version == v1.05 ]] && upstream_features_present && touchgui_activity_present; } ||
    upstream_v106_features_present
}

if [[ $allscan_version == v1.04 ]] && ! upstream_features_present; then
    echo "ERROR: AllScan v1.04 did not match the reviewed PR #37 feature layout. No Mods patches or backups made. Review the upstream files before proceeding." >&2
    exit 1
fi
if [[ $allscan_version == v1.05 ]] && ! upstream_integrated_features_present; then
    echo "ERROR: AllScan v1.05 did not match the reviewed PR #37 and PR #38 feature layout. No Mods patches or backups made. Review the upstream files before proceeding." >&2
    exit 1
fi
if [[ $allscan_version == v1.06 ]] && ! upstream_v106_features_present; then
    echo "ERROR: AllScan v1.06 did not match the reviewed PR #37 and PR #38 feature layout. No Mods patches or backups made. Review the upstream files before proceeding." >&2
    exit 1
fi
# Stop unrecognized Keyed layouts before the legacy patch path.
if [[ $allscan_version == v1.08 || $allscan_version == v1.09 || $allscan_version == v1.14 || $live_sort == true ]] && ! upstream_v108_features_present; then
    echo "ERROR: Unexpected AllScan $allscan_version Favorites or TouchGUI layout. No Mods applied." >&2
    exit 1
fi
if [[ $allscan_version == v1.08 || $allscan_version == v1.09 || $allscan_version == v1.14 || $live_sort == true ]] || upstream_features_present; then
    echo "AllScan already includes the integrated enhancements (PR #37). Applying/checking the shared Favorites editor label."
    # Check the JavaScript and any version-specific API changes before any feature writes. The helper tolerates partial restores.
    if [[ $live_sort == true ]]; then
        python3 "$MODS_DIR/lib/hybrid-keyed.py" "$ALLSCAN_DIR" --check
    fi
    apply_scheduled_actions_live
    apply_favorite_editor_label_live
    apply_favorites_name_auto_width_live
    # Legacy TouchGUI needs the upstream-style card renderer before we can extend it.
    if [[ $allscan_version == v1.03 || $allscan_version == v1.04 ]]; then
        apply_touchgui_activity_live
    fi
    apply_favorite_description_live
    # Install after the shared editor, including upgrades from v2.00.
    apply_manage_favorites_live
    apply_local_mon_live
    # Earlier releases have no Keyed column.
    case "$allscan_version" in
        v1.08|v1.09|v1.14) apply_keyed_activity_live ;;
        v1.15|v1.16|v1.18|v1.19|v1.2|v1.21) python3 "$MODS_DIR/lib/hybrid-keyed.py" "$ALLSCAN_DIR" ;;

    esac
    if [[ $live_sort == true ]]; then
        echo "TouchGUI uses compact descriptions, upstream polling and shared hybrid Keyed activity."
    elif [[ $allscan_version == v1.05 || $allscan_version == v1.06 || $allscan_version == v1.08 || $allscan_version == v1.09 || $allscan_version == v1.14 ]]; then
        echo "TouchGUI activity, statistics, and card layout are already integrated upstream (PR #38). Compact descriptions use the existing card layout."
    else
        echo "Legacy TouchGUI activity and compact descriptions checked."
    fi
    exit 0
fi
