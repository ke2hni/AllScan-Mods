#!/usr/bin/env bash
# TouchGUI activity colors mod version: v2.02
# AllScan v1.14 compatibility, 2026-12-17T10:51:00-05:00 by KE2HNI.
# Manage Favorites v2.01, updated 2026-12-13T20:46:00-05:00 by KE2HNI.
# AllScan v1.09 compatibility update: 2026-12-13T19:05:05-05:00 by KE2HNI.
# AllScan v1.08 compatibility update: 2026-12-13T18:05:02-05:00, updated by KE2HNI.
# AllScan v1.06 compatibility update: 2026-11-19T16:53:00-05:00; updated by KE2HNI.
# AllScan v1.06 schedule enhancements update: 2026-11-22T18:42:43-05:00; updated by KE2HNI.
# AllScan v1.06 schedule layout update: 2026-11-22T20:35:36-05:00; updated by KE2HNI.
set -Eeuo pipefail

SCRIPT_NAME=${0##*/}
ALLSCAN_DIR=/var/www/html/allscan

usage() {
    printf 'Usage: sudo ./%s [--allscan-dir PATH]\n' "$SCRIPT_NAME"
}

while (($#)); do
    case "$1" in
        --allscan-dir)
            (($# >= 2)) || { echo "ERROR: --allscan-dir requires a path." >&2; exit 2; }
            ALLSCAN_DIR=$2
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "ERROR: Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if ((EUID != 0)); then
    echo "ERROR: Run this script with sudo." >&2
    exit 1
fi

ensure_allscan_current() {
    local required
    required=(
        "$ALLSCAN_DIR/index.php"
        "$ALLSCAN_DIR/include/viewUtils.php"
        "$ALLSCAN_DIR/js/main.js"
        "$ALLSCAN_DIR/css/main.css"
        "$ALLSCAN_DIR/astapi/connect.php"
        "$ALLSCAN_DIR/include/common.php"
    )

    local missing=false
    for required_file in "${required[@]}"; do
        if [[ ! -f $required_file ]]; then
            missing=true
            break
        fi
    done

    if [[ $ALLSCAN_DIR != /var/www/html/allscan ]]; then
        [[ $missing == false ]] && return 0
        echo "ERROR: AllScan is not installed at $ALLSCAN_DIR." >&2
        echo "The official AllScan updater only manages /var/www/html/allscan." >&2
        echo "Use the default location or install AllScan there first." >&2
        exit 1
    fi

    command -v apt-get >/dev/null 2>&1 || {
        echo "ERROR: apt-get is required to install AllScan automatically." >&2
        exit 1
    }
    # Check one GitHub snapshot before backups or official updater changes.
    local installer_dir installer current_version backup_path preserved_backup timestamp pre_update_backup
    command -v curl >/dev/null 2>&1 || apt-get install -y curl
    command -v python3 >/dev/null 2>&1 || apt-get install -y python3
    installer_dir=$(mktemp -d /tmp/allscan-installer.XXXXXX)
    installer=$installer_dir/AllScanInstallUpdate.php
    # Capture the private temporary path before the function's local variables expire.
    trap "rm -rf -- '$installer_dir'" EXIT
    curl -fsSL --retry 3 https://github.com/davidgsd/AllScan/archive/refs/heads/main.zip -o "$installer_dir/main.zip"
    python3 - "$installer" <<'PY'
from pathlib import Path
import re
import sys
import zipfile

target = Path(sys.argv[1])
with zipfile.ZipFile(target.with_name("main.zip")) as archive:
    common = archive.read("AllScan-main/include/common.php")
    versions = re.findall(rb'^\$AllScanVersion = "v([0-9.]+)";', common, re.M)
    # Accept only reviewed snapshots. Both v1.14 views depend on common.js.
    if len(versions) != 1 or versions[0] not in (b"1.08", b"1.09", b"1.14"):
        found = "v" + versions[0].decode() if len(versions) == 1 else "unknown"
        sys.exit(f"ERROR: Unreviewed upstream AllScan {found}. Stopped before replacing AllScan.")
    if versions == [b"1.14"] and ("AllScan-main/js/common.js" not in archive.namelist()
            or b"class StatsPoller" not in archive.read("AllScan-main/js/common.js")):
        sys.exit("ERROR: Incomplete v1.14 shared JavaScript. AllScan left in place.")
    if archive.testzip() is not None:
        sys.exit("ERROR: Damaged upstream ZIP. AllScan left in place.")
    updater = archive.read("AllScan-main/AllScanInstallUpdate.php").decode()
    print("Checked upstream AllScan v" + versions[0].decode())

# Use the reviewed local ZIP even if main advances while the user answers prompts.
download = """execCmd("wget -q '$url'")"""
if updater.count(download) != 1:
    sys.exit("ERROR: Unrecognized updater download step. AllScan left in place.")
updater = updater.replace(download, "copy(__DIR__ . '/main.zip', $fname)")
target.write_text(updater, encoding="utf-8")
PY

    command -v php >/dev/null 2>&1 || {
        echo "Installing PHP and AllScan prerequisites..."
        apt-get update
        apt-get install -y php php-sqlite3 php-curl unzip avahi-daemon asl3-tts
    }

    php -l "$installer" >/dev/null
    if [[ $missing == false ]]; then
        current_version=$(sed -nE 's/^\$AllScanVersion = "(v[0-9.]+)";.*/\1/p' "$ALLSCAN_DIR/include/common.php")
        # Preserve modded v1.06, v1.08 and v1.09 trees plus any backup the updater would replace.
        if [[ $current_version == v1.01 || $current_version == v1.06 || $current_version == v1.08 || $current_version == v1.09 ]]; then
            timestamp=$(date +%Y%m%d-%H%M%S)
            pre_update_backup=$ALLSCAN_DIR.before-update-$current_version-$timestamp
            [[ ! -e $pre_update_backup ]] || {
                echo "ERROR: Update backup path already exists: $pre_update_backup" >&2
                exit 1
            }
            echo "Creating timestamped recovery copy of the current AllScan installation:"
            echo "  $pre_update_backup"
            cp -a -- "$ALLSCAN_DIR" "$pre_update_backup"

            # Cover the numeric upstream name and the older v-prefixed backup.
            for backup_path in "$ALLSCAN_DIR.bak.${current_version#v}" "$ALLSCAN_DIR.bak.$current_version"; do
                if [[ -e $backup_path ]]; then
                    preserved_backup=$backup_path.preserved-$timestamp
                    [[ ! -e $preserved_backup ]] || {
                        echo "ERROR: Backup preservation path already exists: $preserved_backup" >&2
                        exit 1
                    }
                    echo "Preserving existing AllScan $current_version backup before the official updater can replace it:"
                    echo "  $backup_path -> $preserved_backup"
                    cp -a -- "$backup_path" "$preserved_backup"
                fi
            done
        fi
    fi

    if ! chmod 755 "$installer"; then
        rm -rf -- "$installer_dir"
        echo "ERROR: Could not prepare David's AllScan updater." >&2
        exit 1
    fi

    if [[ $missing == true ]]; then
        echo "Running David's official AllScan installer before applying AllScan Mods."
        echo "Confirm the AllScan install when prompted. Decline the optional OS/package upgrade"
        echo "and optional DTMF support-file replacement unless you specifically want those actions."
    else
        echo "Running David's official AllScan updater to check for and install the current release."
        echo "For an older AllScan version, confirm the AllScan update when prompted."
        echo "Decline the optional OS/package upgrade and optional DTMF support-file replacement"
        echo "unless you specifically want those actions."
    fi
    if ! php "$installer"; then
        rm -rf -- "$installer_dir"
        echo "ERROR: Official AllScan installer/updater failed or was canceled." >&2
        exit 1
    fi
    rm -rf -- "$installer_dir"
    trap - EXIT

    for required_file in "${required[@]}"; do
        [[ -f $required_file ]] || {
            echo "ERROR: Official AllScan installation did not create: $required_file" >&2
            exit 1
        }
    done

    current_version=$(sed -nE 's/^\$AllScanVersion = "(v[0-9.]+)";.*/\1/p' "$ALLSCAN_DIR/include/common.php")
    if [[ $ALLSCAN_DIR == /var/www/html/allscan && $current_version == v1.01 ]]; then
        echo "ERROR: AllScan is still v1.01; its update was declined or did not complete." >&2
        echo "No AllScan Mods were applied. Rerun and confirm the official AllScan update." >&2
        exit 1
    fi
}

ensure_allscan_current

ensure_apache_sqlite() {
    command -v apt-get >/dev/null 2>&1 || {
        echo "ERROR: apt-get is required to configure PHP SQLite support." >&2
        exit 1
    }

    if ! dpkg-query -W -f='${Status}' php-sqlite3 2>/dev/null | grep -q 'install ok installed'; then
        echo "Installing PHP SQLite support..."
        apt-get update
        apt-get install -y php-sqlite3
    fi

    local apache_ini changed=false sqlite_ok=false
    shopt -s nullglob
    local apache_inis=(/etc/php/*/apache2/php.ini)
    shopt -u nullglob

    if ((${#apache_inis[@]} == 0)); then
        echo "ERROR: No Apache PHP configuration was found under /etc/php/*/apache2/." >&2
        exit 1
    fi

    for apache_ini in "${apache_inis[@]}"; do
        if command -v phpenmod >/dev/null 2>&1; then
            version=${apache_ini#/etc/php/}
            version=${version%%/*}
            phpenmod -v "$version" -s apache2 pdo_sqlite sqlite3
        else
            sed -i \
                -e 's/^;[[:space:]]*extension[[:space:]]*=[[:space:]]*pdo_sqlite[[:space:]]*$/extension=pdo_sqlite/' \
                -e 's/^;[[:space:]]*extension[[:space:]]*=[[:space:]]*sqlite3[[:space:]]*$/extension=sqlite3/' \
                "$apache_ini"
        fi

        if php -c "$apache_ini" -m 2>/dev/null | grep -qx 'pdo_sqlite' && \
           php -c "$apache_ini" -m 2>/dev/null | grep -qx 'sqlite3'; then
            sqlite_ok=true
        fi
    done

    if [[ $sqlite_ok != true ]]; then
        echo "Restarting Apache so PHP SQLite extensions become active..."
        systemctl restart apache2
        sqlite_ok=false
        for apache_ini in "${apache_inis[@]}"; do
            if php -c "$apache_ini" -m 2>/dev/null | grep -qx 'pdo_sqlite' && \
               php -c "$apache_ini" -m 2>/dev/null | grep -qx 'sqlite3'; then
                sqlite_ok=true
                break
            fi
        done
    fi

    [[ $sqlite_ok == true ]] || {
        echo "ERROR: PHP SQLite status: pdo_sqlite and/or sqlite3 are not enabled for Apache PHP." >&2
        echo "AllScan requires both extensions. Enable them, then rerun this installer." >&2
        exit 1
    }
}

ensure_apache_sqlite

INDEX_FILE=$ALLSCAN_DIR/index.php
VIEW_FILE=$ALLSCAN_DIR/include/viewUtils.php
JS_FILE=$ALLSCAN_DIR/js/main.js
CSS_FILE=$ALLSCAN_DIR/css/main.css
CONNECT_FILE=$ALLSCAN_DIR/astapi/connect.php
SCHEDULE_API_FILE=$ALLSCAN_DIR/astapi/schedule.php
COMMON_FILE=$ALLSCAN_DIR/include/common.php
FAVS_UTILS_FILE=$ALLSCAN_DIR/include/favsUtils.php
SIMPLE_CSS_FILE=$ALLSCAN_DIR/css/simple.css
SIMPLE_INDEX_FILE=$ALLSCAN_DIR/simple/index.php
SIMPLE_JS_FILE=$ALLSCAN_DIR/js/simple.js

for required in "$INDEX_FILE" "$VIEW_FILE" "$JS_FILE" "$CSS_FILE" "$CONNECT_FILE" "$COMMON_FILE"; do
    [[ -f $required ]] || { echo "ERROR: Required AllScan file not found: $required" >&2; exit 1; }
done

allscan_version=$(sed -nE 's/^\$AllScanVersion = "(v[0-9.]+)";.*/\1/p' "$COMMON_FILE")
case "$allscan_version" in
    v1.01) ;;
    v1.02|v1.03|v1.04|v1.05|v1.06|v1.08|v1.09|v1.14) [[ -f $SIMPLE_INDEX_FILE && -f $SIMPLE_JS_FILE ]] || { echo "ERROR: Required TouchGUI files are missing. No files changed." >&2; exit 1; }; [[ -f $FAVS_UTILS_FILE ]] || { echo "ERROR: Required AllScan file not found: $FAVS_UTILS_FILE" >&2; exit 1; }; [[ -f $SIMPLE_CSS_FILE ]] || { echo "ERROR: Required AllScan file not found: $SIMPLE_CSS_FILE" >&2; exit 1; } ;;
    *) echo "ERROR: Supports AllScan v1.01-v1.06 and v1.08-v1.09 plus v1.14; found ${allscan_version:-unknown}. No files changed." >&2; exit 1 ;;
esac

# PR #37 upstream integration guard. Check the complete feature set rather than
# trusting a version string alone: v1.03 may be either pre- or post-merge;
# v1.04 is the official release incorporating those features.
# A match is read-only and must not create backups or rewrite upstream files.
MODS_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
TOUCHGUI_ACTIVITY_PATCH=$MODS_DIR/lib/touchgui-activity.py
FAVORITE_EDITOR_PATCH=$MODS_DIR/lib/favorite-editor-label.py
FAVORITE_DESCRIPTION_PATCH=$MODS_DIR/lib/favorite-description.py
SCHEDULE_ACTIONS_PATCH=$MODS_DIR/lib/scheduled-actions.py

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
    backup=$INDEX_FILE.before-manage-favorites-v2.01-$(date +%Y%m%d-%H%M%S)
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
    grep -Fq 'id="favoriteEditDescription" maxlength="20"' "$VIEW_FILE" &&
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

apply_favorite_description_live() {
    if grep -Fq 'Favorites Description editor v1.93.' "$INDEX_FILE" &&
       grep -Fq 'favoriteEditDescriptionHint' "$VIEW_FILE" &&
       grep -Fq '20 characters max.' "$VIEW_FILE" &&
       grep -Fq 'maxlength="20"' "$VIEW_FILE" &&
       grep -Fq 'id="favoriteEditDescription" maxlength="20"' "$VIEW_FILE" &&
       ! grep -Fq '<textarea id="favoriteEditDescription"' "$VIEW_FILE" &&
       grep -Fq 'favoriteEditDescriptionHint' "$CSS_FILE" &&
       grep -Fq 'favoriteEditDescription' "$VIEW_FILE" &&
       grep -Fq 'databaseDescription' "$FAVS_UTILS_FILE"; then
        echo "Favorites Description editor is already installed. No changes made."
        return 0
    fi
    local work_dir timestamp i
    local -a originals staged backups
    work_dir=$(mktemp -d /tmp/allscan-favorite-description.XXXXXX)
    staged=("$work_dir/index.php" "$work_dir/viewUtils.php" "$work_dir/main.js" "$work_dir/favsUtils.php" "$work_dir/main.css")
    originals=("$INDEX_FILE" "$VIEW_FILE" "$JS_FILE" "$FAVS_UTILS_FILE" "$CSS_FILE")
    for i in "${!originals[@]}"; do cp -- "${originals[$i]}" "${staged[$i]}"; done
    python3 "$FAVORITE_DESCRIPTION_PATCH" "${staged[0]}" "${staged[1]}" "${staged[2]}" "${staged[3]}" "${staged[4]}"
    if command -v node >/dev/null 2>&1; then node --check "${staged[2]}"; fi
    if command -v php >/dev/null 2>&1; then
        php -l "${staged[0]}" >/dev/null
        php -l "${staged[1]}" >/dev/null
        php -l "${staged[3]}" >/dev/null
    fi
    for i in "${!originals[@]}"; do
        if cmp -s "${originals[$i]}" "${staged[$i]}"; then continue; fi
        timestamp=$(date +%Y%m%d-%H%M%S)
        backups[$i]=${originals[$i]}.before-favorite-description-v1.93-$timestamp
        [[ ! -e ${backups[$i]} ]] || { rm -rf -- "$work_dir"; echo "ERROR: Description backup path already exists; no files changed." >&2; return 1; }
    done
    for i in "${!originals[@]}"; do
        [[ -n ${backups[$i]:-} ]] || continue
        cp -a -- "${originals[$i]}" "${backups[$i]}"
        cp -- "${staged[$i]}" "${originals[$i]}"
    done
    rm -rf -- "$work_dir"
    echo "Favorites Description editor installed. Backups: ${backups[*]}"
}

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
    [[ $allscan_version == v1.06 || $allscan_version == v1.08 || $allscan_version == v1.09 || $allscan_version == v1.14 ]] || return 0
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
    if [[ $allscan_version == v1.14 ]]; then
        local shared=$ALLSCAN_DIR/js/common.js
        grep -Fq 'class StatsPoller' "$shared" &&
        grep -Fq 'class TxTracker' "$shared" &&
        grep -Fq 'js/common.js?v=' "$COMMON_FILE" &&
        grep -Fq 'js/common.js?v=' "$SIMPLE_INDEX_FILE" &&
        grep -Fq 'function fitChannelCard(button)' "$SIMPLE_JS_FILE" &&
        grep -Fq 'channel-keyed' "$SIMPLE_JS_FILE" &&
        grep -Fq '.channel-side span {' "$SIMPLE_CSS_FILE" &&
        grep -Fq 'setStatCell(cells[5], s.ktf,' "$JS_FILE" &&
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
    if [[ $allscan_version != v1.14 ]]; then
        grep -Fq 'var rxkeyed = cells[5];' "$JS_FILE" &&
        grep -Fq 'var busy = cells[6];' "$JS_FILE" &&
        grep -Fq 'var lcnt = cells[7];' "$JS_FILE" &&
        grep -Fq '.channel-stats {' "$SIMPLE_CSS_FILE" || return 1
    fi
    grep -Fq 'sortFavStats(5); return false;">Keyed' "$INDEX_FILE" &&
    grep -Fq 'sortFavStats(6); return false;">Rx%' "$INDEX_FILE" &&
    grep -Fq 'sortFavStats(7); return false;">LCnt' "$INDEX_FILE" &&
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
if [[ $allscan_version == v1.08 || $allscan_version == v1.09 || $allscan_version == v1.14 ]] && ! upstream_v108_features_present; then
    echo "ERROR: Unexpected AllScan $allscan_version Favorites or TouchGUI layout. No Mods applied." >&2
    exit 1
fi
if [[ $allscan_version == v1.08 || $allscan_version == v1.09 || $allscan_version == v1.14 ]] || upstream_features_present; then
    echo "AllScan already includes the integrated enhancements (PR #37). Applying/checking the shared Favorites editor label."
    apply_scheduled_actions_live
    apply_favorite_editor_label_live
    apply_favorites_name_auto_width_live
    apply_favorite_description_live
    # Install after the shared editor, including upgrades from v2.00.
    apply_manage_favorites_live
    if [[ $allscan_version == v1.05 || $allscan_version == v1.06 || $allscan_version == v1.08 || $allscan_version == v1.09 || $allscan_version == v1.14 ]]; then
        echo "TouchGUI activity, statistics, and card layout are already integrated upstream (PR #38). No TouchGUI changes made."
    else
        echo "Checking the independent TouchGUI activity, statistics, and card-layout features."
        apply_touchgui_activity_live
    fi
    exit 0
fi

command -v python3 >/dev/null 2>&1 || { echo "ERROR: python3 is required." >&2; exit 1; }

work_dir=$(mktemp -d /tmp/allscan-mods.XXXXXX)
trap 'rm -rf -- "$work_dir"' EXIT

stage_index=$work_dir/index.php
stage_view=$work_dir/viewUtils.php
stage_js=$work_dir/main.js
stage_css=$work_dir/main.css
stage_connect=$work_dir/connect.php
stage_favs_utils=$work_dir/favsUtils.php
stage_simple_css=$work_dir/simple.css
stage_simple_index=$work_dir/simple-index.php
stage_simple_js=$work_dir/simple.js
cp -- "$INDEX_FILE" "$stage_index"
cp -- "$VIEW_FILE" "$stage_view"
cp -- "$JS_FILE" "$stage_js"
cp -- "$CSS_FILE" "$stage_css"
cp -- "$CONNECT_FILE" "$stage_connect"
has_favs_utils=false
case "$allscan_version" in v1.02|v1.03|v1.04|v1.05|v1.06) has_favs_utils=true ;; esac
if [[ $has_favs_utils == true ]]; then cp -- "$FAVS_UTILS_FILE" "$stage_favs_utils"; fi
if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then cp -- "$SIMPLE_CSS_FILE" "$stage_simple_css"; cp -- "$SIMPLE_INDEX_FILE" "$stage_simple_index"; cp -- "$SIMPLE_JS_FILE" "$stage_simple_js"; fi

python3 - "$stage_index" "$stage_view" "$stage_js" "$stage_css" "$stage_connect" "$stage_favs_utils" "$stage_simple_css" "$stage_simple_index" "$stage_simple_js" "$allscan_version" <<'PY'
from pathlib import Path
import re
import sys

index_path, view_path, js_path, css_path, connect_path = map(Path, sys.argv[1:6])
favs_utils_path = Path(sys.argv[6])
simple_css_path = Path(sys.argv[7])
simple_index_path = Path(sys.argv[8])
simple_js_path = Path(sys.argv[9])
allscan_version = sys.argv[10]
index = index_path.read_text(encoding="utf-8")
view = view_path.read_text(encoding="utf-8")
js = js_path.read_text(encoding="utf-8")
css = css_path.read_text(encoding="utf-8")
connect = connect_path.read_text(encoding="utf-8")
has_v102_layout = allscan_version in ("v1.02", "v1.03")
has_favs_utils = allscan_version in ("v1.02", "v1.03", "v1.04", "v1.05", "v1.06")
simple_css = simple_css_path.read_text(encoding="utf-8") if has_v102_layout else ""
simple_index = simple_index_path.read_text(encoding="utf-8") if has_v102_layout else ""
simple_js = simple_js_path.read_text(encoding="utf-8") if has_v102_layout else ""

def replace_once(text, old, new, description):
    count = text.count(old)
    if count != 1:
        raise SystemExit(
            f"ERROR: Expected {description} exactly once, but found {count}. "
            "No live files were changed."
        )
    return text.replace(old, new, 1)

# Rx% / LCnt clickable headers.
old_header = "$hdrCols = ['#', 'Node', 'Name', 'Desc', 'Location', '<small>Rx%</small>', '<small>LCnt</small>'];"
new_header = "$hdrCols = ['#', 'Node', 'Name', 'Desc', 'Location', '<small><a href=\"#\" onclick=\"sortFavStats(5); return false;\">Rx%<span id=\"rxSortArrow\"></span></a></small>', '<small><a href=\"#\" onclick=\"sortFavStats(6); return false;\">LCnt<span id=\"lcntSortArrow\"></span></a></small>'];"
if new_header not in index:
    index = replace_once(index, old_header, new_header, "the stock Favorites header")

# Keep the friendly name available for the edit dialog without adding a visible table column.
old_fav_row = "$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP];"
new_fav_row = "$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP, $name];"
favs_utils = favs_utils_path.read_text(encoding="utf-8") if has_v102_layout else ""
if has_v102_layout:
    if old_fav_row in favs_utils:
        favs_utils = replace_once(favs_utils, old_fav_row, new_fav_row, "the v1.02 Favorites row builder")
    elif new_fav_row not in favs_utils:
        raise SystemExit("ERROR: Expected the v1.02 Favorites row builder. No live files were changed.")
elif new_fav_row not in index:
    index = replace_once(index, old_fav_row, new_fav_row, "the Favorites row builder")

# Keep the full callsign-prefixed Favorites Name and let its cell size to content.
if has_favs_utils and not has_v102_layout:
    favs_utils = favs_utils_path.read_text(encoding="utf-8")
old_name_truncation = "\t\t// Shorten long names\n\t\tif(strlen($name) > 33)\n\t\t\t$name = substr($name, 0, 33) . '&hellip;';"
new_name_truncation = "\t\t// AllScan Mods: Keep the complete callsign-prefixed Favorites Name visible v1.90."
if has_favs_utils:
    if old_name_truncation in favs_utils:
        favs_utils = replace_once(favs_utils, old_name_truncation, new_name_truncation, "the upstream 33-character Favorites Name truncation")
    elif "\t\t// AllScan Mods: Keep the complete callsign-prefixed Favorites Name visible v1.89." in favs_utils:
        favs_utils = favs_utils.replace("\t\t// AllScan Mods: Keep the complete callsign-prefixed Favorites Name visible v1.89.", new_name_truncation, 1)
    elif new_name_truncation not in favs_utils:
        raise SystemExit("ERROR: Expected upstream truncation or a supported v1.89/v1.90 Favorites Name marker. No files changed.")

# Keep favorite labels in Name; upstream moves them into Description when ASTDB Description is empty.
old_name_to_description = """\t\t// Many nodes in astdb have descriptive text in the name field but then a blank description. In this
\t\t// case, to make the table look more consistent and clean move any text from the name (except for the
\t\t// call sign) to the description column
\t\tif(empty($desc) && strlen($name) > strlen($call) && strlen($call) > 2) {
\t\t\tif(strpos($name, $call) === 0) {
\t\t\t\t$desc = trim(substr($name, strlen($call)), $trimchars);
\t\t\t\t$name = $call;
\t\t\t}
\t\t}"""
new_name_column = "\t\t// AllScan Mods: Keep custom Favorites Names in the Name column v1.92.\n\t\t// Description remains sourced from AllStarLink database data."
if old_name_to_description in favs_utils:
    favs_utils = favs_utils.replace(old_name_to_description, new_name_column, 1)
elif not has_v102_layout and new_name_column not in favs_utils:
    raise SystemExit("ERROR: Expected upstream Name-to-Description fallback or v1.92 marker. No files changed.")

name_width_marker = "td {\nmax-width:32em;\n}"
name_width_rule = """td {
max-width:32em;
}
/* AllScan Mods: Let the complete Favorites Name determine its column width v1.90. */
table.favs th:nth-child(3), table.favs td:nth-child(3) {
width:max-content;
max-width:none;
white-space:nowrap;
}"""
if name_width_rule not in css:
    old_name_width_marker = "/* AllScan Mods: Let the complete Favorites Name determine its column width v1.89. */"
    new_name_width_marker = "/* AllScan Mods: Let the complete Favorites Name determine its column width v1.90. */"
    if old_name_width_marker in css:
        css = css.replace(old_name_width_marker, new_name_width_marker, 1)
    else:
        css = replace_once(css, name_width_marker, name_width_rule, "the shared table-cell width rule")

new_row_output = '''foreach($favList as $f) {
	$favEditLabel = htmlspecialchars(array_pop($f), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
	// AllScan Mods: Pass the effective Description into the editor without adding a visible cell.
	$favEditDescription = htmlspecialchars((string)($f[3] ?? ''), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
	$favDescriptionCustom = '0';
	$nodeNumAttr = ['1' => 'class="nodeNum" data-fav-label="' . $favEditLabel
		. '" data-fav-description="' . $favEditDescription . '" data-fav-database-description="' . $favEditDescription . '" data-fav-description-custom="' . $favDescriptionCustom
		. '" onClick="selectFavorite(this)" onDblClick="connectNode(\\'connect\\')"'];'''
if has_v102_layout:
    old_v102_row_output = '''foreach($favList as $f) {
	$favEditLabel = htmlspecialchars($f[7], ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
	$nodeNumAttr = ['1' => 'class="nodeNum" data-fav-label="' . $favEditLabel
		. '" onClick="selectFavorite(this)" onDblClick="connectNode(\\'connect\\')"'];'''
    if old_v102_row_output in index:
        index = replace_once(index, old_v102_row_output, new_row_output, "the previous v1.02 Favorites row renderer")
if new_row_output not in index:
    row_pattern = re.compile(
        r'''foreach\(\$favList as \$f\) \{\s*'''
        r'''\$nodeNumAttr = \['1' => 'class="nodeNum" onClick="setNodeBox\('\.\$f\[1\]\.\'\)" '\s*'''
        r'''\.\s*'onDblClick="connectNode\(\\'connect\\'\)"'\];'''
    )
    if has_v102_layout:
        row_pattern = re.compile(r'''foreach\(\$favList as \$f\) \{\s*\$nodeNumAttr = \['1' => 'class="nodeNum" onClick="setNodeBox\('\.\$f\[1\]\.\'\)" '\s*\.\s*'onDblClick="connectNode\(\\'connect\\'\)"'\];''')
    matches = list(row_pattern.finditer(index))
    if len(matches) != 1:
        raise SystemExit(
            f"ERROR: Expected the stock Favorites row output exactly once, but found {len(matches)}. "
            "No live files were changed."
        )
    index = row_pattern.sub(lambda match: new_row_output, index, count=1)



# Keep the AllScan link visible in the v1.02 TouchGUI portrait header.
old_touch_header = ".topbar {\ngrid-template-columns:1fr auto;\nheight:44px;\n}\n.brand {\ndisplay:none;\n}\n.node-title {\nfont-size:15px;\n}"
new_touch_header = ".topbar {\ngrid-template-columns:auto 1fr auto;\ngap:8px;\npadding:6px 10px;\nheight:44px;\n}\n.brand {\ndisplay:block;\nwhite-space:nowrap;\n}\n.node-title {\ndisplay:none;\nfont-size:15px;\n}\n.node-number {\nfont-size:14px;\n}"
stock_touch_header = ".topbar {\ngrid-template-columns:auto 1fr auto;\ngap:8px;\npadding:6px 10px;\nheight:44px;\n}\n.brand {\ndisplay:block;\nwhite-space:nowrap;\n}\n.node-title {\ndisplay:none;\nfont-size:15px;\n}"
if has_v102_layout and new_touch_header not in simple_css:
    if old_touch_header in simple_css:
        simple_css = replace_once(simple_css, old_touch_header, new_touch_header, "the v1.02 TouchGUI portrait header")
    elif stock_touch_header in simple_css:
        simple_css = replace_once(simple_css, stock_touch_header, new_touch_header, "the v1.02 TouchGUI portrait header")
    else:
        raise SystemExit("ERROR: Expected the stock or previously tested v1.02 TouchGUI portrait header. No live files were changed.")

# Share Disconnect before Connect across the regular page and TouchGUI.
old_checkbox_line = """<input type=checkbox id=\"autodisc\"' . ($gCfg[autodisc_def] ? ' checked' : '') . '><label"""
new_checkbox_line = """<input type=checkbox id=\"autodisc\"' . ($gCfg[autodisc_def] ? ' checked' : '') . ' data-autodisc-default=\"' . ($gCfg[autodisc_def] ? 'true' : 'false') . '\"><label"""
old_checkbox_line_oldmods = """<input type=checkbox id=\"autodisc\"' . ($gCfg[autodisc_def] ? ' checked' : '') . ' data-autodisc-default=\"' . ($gCfg[autodisc_def] ? 'true' : 'false') . '"><label"""
if new_checkbox_line not in view:
    if old_checkbox_line_oldmods in view:
        view = replace_once(view, old_checkbox_line_oldmods, new_checkbox_line, "previous Mods Disconnect before Connect checkbox default")
    elif 'data-autodisc-default=' in view and 'for="autodisc">Disconnect before Connect</label>' in view:
        malformed = "' data-autodisc-default=\"' . ($gCfg[autodisc_def] ? 'true' : 'false') . '><label"
        if malformed not in view:
            raise SystemExit("ERROR: Previous Mods checkbox default could not be upgraded safely. No live files were changed.")
        view = replace_once(view, malformed, "' data-autodisc-default=\"' . ($gCfg[autodisc_def] ? 'true' : 'false') . '\"><label", "previous Mods Disconnect before Connect checkbox default")
    else:
        view = replace_once(view, old_checkbox_line, new_checkbox_line, "Disconnect before Connect checkbox default")

storage_sync = r'''function initAutodiscPreference() {
	var checkbox = document.getElementById('autodisc');
	if(!checkbox)
		return;
	var key = 'allscan.autodisc.' + (document.getElementById('localnode') || {}).value;
	function save(value) {
		try { localStorage.setItem(key, value ? 'true' : 'false'); } catch(e) {}
	}
	function load() {
		try {
			var value = localStorage.getItem(key);
			if(value === 'true' || value === 'false')
				checkbox.checked = value === 'true';
			else {
				checkbox.checked = checkbox.dataset.autodiscDefault === 'true';
				save(checkbox.checked);
			}
		} catch(e) {}
	}
	load();
	checkbox.addEventListener('change', function() { save(checkbox.checked); });
	window.addEventListener('storage', function(event) {
		if(event.key === key && (event.newValue === 'true' || event.newValue === 'false'))
			checkbox.checked = event.newValue === 'true';
	});
}

if(document.readyState === 'loading')
	document.addEventListener('DOMContentLoaded', initAutodiscPreference);
else
	initAutodiscPreference();
'''
if 'function initAutodiscPreference()' not in js:
    js = js.rstrip() + '\n\n' + storage_sync
if 'initAutodiscPreference();' not in js:
    js = js.replace('\t// Handle offline/online events', '\tinitAutodiscPreference();\n\t// Handle offline/online events', 1)
if 'initAutodiscPreference();' not in js:
    js = js.replace('\t// Handle offline/online events', '\tinitAutodiscPreference();\n\t// Handle offline/online events', 1)

simple_index_marker = """\t\t\t<button id=\"disconnectBtn\" class=\"disconnect-btn\" type=\"button\" disabled>Disconnect</button>"""
simple_index_control = """\t\t\t<div class=\"status-actions\">
\t\t\t\t<button id=\"autodiscBtn\" class=\"autodisc-btn\" type=\"button\" aria-pressed=\"true\">Disconnect before Connect: ON</button>
\t\t\t\t<button id=\"disconnectBtn\" class=\"disconnect-btn\" type=\"button\" disabled>Disconnect</button>
\t\t\t</div>"""
if has_v102_layout and simple_index_control not in simple_index:
    simple_index = replace_once(simple_index, simple_index_marker, simple_index_control, "TouchGUI disconnect preference button")
simple_index_cfg_marker = """\tcanModify: <?php echo $canModify ? 'true' : 'false'; ?>,"""
simple_index_cfg_new = """\tcanModify: <?php echo $canModify ? 'true' : 'false'; ?>,
\tautodiscDefault: <?php echo $gCfg[autodisc_def] ? 'true' : 'false'; ?>,"""
if has_v102_layout and simple_index_cfg_new not in simple_index:
    simple_index = replace_once(simple_index, simple_index_cfg_marker, simple_index_cfg_new, "TouchGUI server disconnect preference default")

simple_js_obj_marker = """\tcanModify: false,
\tbaseUrl: '',"""
simple_js_obj_new = """\tcanModify: false,
\tautodiscDefault: true,
\tautodisc: true,
\tautodiscBtn: null,
\tautodiscStorageKey: '',
\tbaseUrl: '',"""
if has_v102_layout and simple_js_obj_new not in simple_js:
    simple_js = replace_once(simple_js, simple_js_obj_marker, simple_js_obj_new, "TouchGUI preference state")
simple_js_init_marker = """\tsimple.canModify = !!cfg.canModify;
\tsimple.baseUrl = cfg.baseUrl || '';"""
simple_js_init_new = """\tsimple.canModify = !!cfg.canModify;
\tsimple.autodiscDefault = cfg.autodiscDefault !== false;
\tsimple.baseUrl = cfg.baseUrl || '';"""
if has_v102_layout and simple_js_init_new not in simple_js:
    simple_js = replace_once(simple_js, simple_js_init_marker, simple_js_init_new, "TouchGUI preference initialization")
simple_js_element_marker = """\tsimple.disconnectBtn = document.getElementById('disconnectBtn');"""
simple_js_element_new = """\tsimple.disconnectBtn = document.getElementById('disconnectBtn');
\tsimple.autodiscBtn = document.getElementById('autodiscBtn');
\tsimple.autodiscStorageKey = 'allscan.autodisc.' + simple.localNode;
\tinitAutodiscPreference();"""
if has_v102_layout and 'simple.autodiscBtn = document.getElementById' not in simple_js:
    simple_js = replace_once(simple_js, simple_js_element_marker, simple_js_element_new, "TouchGUI preference button setup")
simple_js_bind_marker = """\tsimple.disconnectBtn.addEventListener('click', function() {"""
simple_js_bind_new = """\tsimple.autodiscBtn.addEventListener('click', toggleAutodiscPreference);
\twindow.addEventListener('storage', handleAutodiscStorage);
\tsimple.disconnectBtn.addEventListener('click', function() {"""
if has_v102_layout and 'simple.autodiscBtn.addEventListener' not in simple_js:
    simple_js = replace_once(simple_js, simple_js_bind_marker, simple_js_bind_new, "TouchGUI preference button event")
simple_js_connect_old = """\t\t+ '&autodisc=true');"""
simple_js_connect_new = """\t\t+ '&autodisc=' + simple.autodisc);"""
if has_v102_layout and simple_js_connect_new not in simple_js:
    simple_js = replace_once(simple_js, simple_js_connect_old, simple_js_connect_new, "TouchGUI connect request disconnect setting")
simple_js_pref_funcs = r'''
function initAutodiscPreference() {
	try {
		var value = localStorage.getItem(simple.autodiscStorageKey);
		if(value === 'true' || value === 'false')
			simple.autodisc = value === 'true';
		else {
			simple.autodisc = simple.autodiscDefault;
			localStorage.setItem(simple.autodiscStorageKey, simple.autodisc ? 'true' : 'false');
		}
	} catch(e) {
		simple.autodisc = simple.autodiscDefault;
	}
	updateAutodiscButton();
}

function saveAutodiscPreference() {
	try { localStorage.setItem(simple.autodiscStorageKey, simple.autodisc ? 'true' : 'false'); } catch(e) {}
	updateAutodiscButton();
}

function toggleAutodiscPreference() {
	simple.autodisc = !simple.autodisc;
	saveAutodiscPreference();
}

function updateAutodiscButton() {
	if(!simple.autodiscBtn)
		return;
	simple.autodiscBtn.textContent = 'Disconnect before Connect: ' + (simple.autodisc ? 'ON' : 'OFF');
	simple.autodiscBtn.setAttribute('aria-pressed', simple.autodisc ? 'true' : 'false');
}

function handleAutodiscStorage(event) {
	if(event.key === simple.autodiscStorageKey && (event.newValue === 'true' || event.newValue === 'false')) {
		simple.autodisc = event.newValue === 'true';
		updateAutodiscButton();
	}
}
'''
if has_v102_layout and 'function toggleAutodiscPreference()' not in simple_js:
    simple_js = simple_js.rstrip() + '\n' + simple_js_pref_funcs

simple_css_marker = '.status-panel,\n.warning-panel,\n.readonly-panel {'
simple_css_addition = r'''
.status-actions {
display:flex;
justify-content:flex-end;
align-items:center;
gap:8px;
min-width:0;
}
.autodisc-btn {
min-height:44px;
max-width:100%;
padding:6px 10px;
border:2px solid #526a7d;
border-radius:6px;
color:#edf4fa;
background:#263646;
font-size:14px;
font-weight:bold;
}
.autodisc-btn[aria-pressed="true"] {
border-color:#b88732;
background:#493715;
}
.autodisc-btn[aria-pressed="false"] {
border-color:#36865a;
background:#173b29;
}
'''
if '.status-actions {' not in simple_css:
    simple_css = simple_css.replace(simple_css_marker, simple_css_addition + '\n' + simple_css_marker, 1)
simple_css = simple_css.replace('''grid-template-columns:1fr auto;
align-items:center;''','''grid-template-columns:minmax(0, 1fr) auto;
align-items:center;''',1)
mobile_marker = '''.disconnect-btn,
.disconnect-all-btn,
.login-btn {
min-width:120px;
min-height:50px;
font-size:15px;
}'''
mobile_new = '''.disconnect-btn,
.disconnect-all-btn,
.login-btn {
min-width:120px;
min-height:50px;
font-size:15px;
}
.status-panel {
grid-template-columns:minmax(0, 1fr);
}
.status-actions {
width:100%;
justify-content:flex-start;
gap:6px;
}
.status-actions .autodisc-btn {
flex:1 1 auto;
min-width:0;
min-height:42px;
padding:5px 7px;
font-size:12px;
}
.status-actions .disconnect-btn {
flex:0 0 auto;
min-width:92px;
min-height:42px;
padding:5px 8px;
font-size:14px;
}
.warning-panel,
.readonly-panel {
grid-template-columns:minmax(0, 1fr);
}
.warning-panel {
gap:6px;
}
.disconnect-all-btn {
width:100%;
min-width:0;
min-height:44px;
padding:4px 7px;
font-size:14px;
}'''
if has_v102_layout and mobile_new not in simple_css:
    simple_css = replace_once(simple_css, mobile_marker, mobile_new, "TouchGUI compact status controls")



# Server-side Edit Favorite action.
edit_case_marker = '\tcase "Edit Favorite":'
edit_case = r'''	case "Edit Favorite":
		$originalNode = isset($parms['originalnode']) ? trim($parms['originalnode']) : '';
		$newLabel = isset($parms['editlabel']) ? trim($parms['editlabel']) : '';
		$newOrder = isset($parms['editorder']) ? trim($parms['editorder']) : '';
		$newDescription = isset($parms['editdesc']) ? trim($parms['editdesc']) : '';
		$useDbDescription = isset($parms['editdescdb']) && $parms['editdescdb'] === '1';
		$msg[] = "Edit Favorite node $originalNode requested";
		if(!modifyOk()) {
			$msg[] = error("Modify permission is required.");
			break;
		}
		if(!isset($favsFile) || !$favsFile || !file_exists($favsFile)) {
			$msg[] = error("Favorites file does not exist.");
			break;
		}
		$allowedFavsFile = '';
		$allowedFavsFiles = findFavsFiles($allowedFavsFile);
		$requestedFavsFile = realpath($favsFile);
		if($requestedFavsFile === false || !in_array($requestedFavsFile, $allowedFavsFiles, true)) {
			$msg[] = error("Requested Favorites file is not allowed.");
			break;
		}
		$favsFile = $requestedFavsFile;
		if(!validDbID($originalNode) || strlen($originalNode) < 4 || strlen($originalNode) > 8 ||
			!validDbID($node) || strlen($node) < 4 || strlen($node) > 8) {
			$msg[] = error("Original and new node numbers must contain 4 to 8 digits.");
			break;
		}
		if($newLabel === '' || strlen($newLabel) > 50 || !checkAscii($newLabel) ||
			strpos($newLabel, '"') !== false || strpos($newLabel, "\r") !== false ||
			strpos($newLabel, "\n") !== false) {
			$msg[] = error("Friendly label must be no more than 50 plain-text characters and cannot contain double quotes or line breaks.");
			break;
		}
		// AllScan Mods: Validate optional per-favorite Description override text.
		if(!$useDbDescription && (strlen($newDescription) > 20 || !checkAscii($newDescription) || strpos($newDescription, '"') !== false || strpos($newDescription, "\r") !== false || strpos($newDescription, "\n") !== false)) {
			$msg[] = error("Description must be 20 plain-text characters or fewer and cannot contain quotes or line breaks.");
			break;
		}
		if(!preg_match('/^[1-9][0-9]*$/', $newOrder)) {
			$msg[] = error("Order must be a positive number.");
			break;
		}
		if(($favs = readFileLines($favsFile, $msg, false)) === false)
			break;
		$matchLine = null;
		$labelLine = null;
		$duplicate = false;
		$cmdPattern = '/^\\s*cmd\\[\\]\\s*=\\s*"rpt cmd %node% ilink 3 ([0-9]{4,8})"\\s*$/';
		foreach($favs as $i => $line) {
			if(preg_match($cmdPattern, $line, $matches) !== 1)
				continue;
			if($matches[1] === $node && $matches[1] !== $originalNode)
				$duplicate = true;
			if($matches[1] === $originalNode) {
				if($matchLine !== null) {
					$msg[] = error("Node $originalNode appears more than once; edit was not applied.");
					break 2;
				}
				$matchLine = $i;
				$labelLine = $i - 1;
			}
		}
		if($duplicate) {
			$msg[] = error("Node $node already exists in Favorites.");
			break;
		}
		if($matchLine === null || $labelLine < 0 ||
			preg_match('/^\\s*label\\[\\]\\s*=\\s*".*"\\s*$/', $favs[$labelLine]) !== 1) {
			$msg[] = error("Matching label/cmd pair for node $originalNode was not found.");
			break;
		}
		$favoritePairs = [];
		foreach($favs as $i => $line) {
			if(preg_match('/^\\s*label\\[\\]\\s*=\\s*".*"\\s*$/', $line) && isset($favs[$i + 1]) && preg_match($cmdPattern, $favs[$i + 1])) $favoritePairs[] = [$i, $i + 1];
		}
		$currentOrder = null;
		foreach($favoritePairs as $pos => $pair) if($pair[0] === $labelLine) $currentOrder = $pos + 1;
		if($currentOrder === null || (int)$newOrder > count($favoritePairs)) { $msg[] = error("Order must be between 1 and " . count($favoritePairs) . "."); break; }
		$backup = $favsFile . '.before-edit-' . date('Ymd-His');
		if(!copy($favsFile, $backup)) {
			$msg[] = error("Unable to create Favorites backup $backup.");
			break;
		}
		$favs[$labelLine] = 'label[] = "' . $newLabel . ' ' . $node . '"';
		$favs[$matchLine] = 'cmd[] = "rpt cmd %node% ilink 3 ' . $node . '"';
		if((int)$newOrder !== $currentOrder) { $pair = [$favs[$labelLine], $favs[$matchLine]]; $remaining = []; foreach($favoritePairs as $p) if($p[0] !== $labelLine) $remaining[] = [$favs[$p[0]], $favs[$p[1]]]; array_splice($remaining, (int)$newOrder - 1, 0, [$pair]); foreach($favoritePairs as $k => $p) { $favs[$p[0]] = $remaining[$k][0]; $favs[$p[1]] = $remaining[$k][1]; } }
		// AllScan Mods: Save per-favorite Description as a comment in favorites.ini, never in shared ASTDB.
		$favs = array_values(array_filter($favs, function($line) use ($originalNode, $node) {
			if(preg_match('/^; AllScan Mods Favorite Description v1\\.93 ([0-9]{4,8}) /', trim($line), $match) !== 1) return true;
			return $match[1] !== $originalNode && $match[1] !== $node;
		}));
		if(!$useDbDescription) $favs[] = '; AllScan Mods Favorite Description v1.93 ' . $node . ' ' . ($newDescription === '' ? '-' : base64_encode($newDescription));
		if(!writeFileLines($favsFile, $favs, $msg)) {
			copy($backup, $favsFile);
			break;
		}
		if(parse_ini_file($favsFile, true) === false) {
			copy($backup, $favsFile);
			$msg[] = error("Edited Favorites file failed validation; the original was restored.");
			break;
		}
		$msg[] = "Favorite node $originalNode updated to node $node with label: $newLabel and order: $newOrder";
		$msg[] = "Backup saved as $backup";
		break;

'''
if edit_case_marker not in index:
    index = replace_once(index, '\tcase "Delete Favorite":', edit_case + '\tcase "Delete Favorite":', "Delete Favorite action")
else:
    index, replaced = re.subn(r'\tcase "Edit Favorite":.*?(?=\tcase "Delete Favorite":)', lambda match: edit_case, index, count=1, flags=re.DOTALL)
    if replaced != 1:
        raise SystemExit("ERROR: Existing Edit Favorite action could not be upgraded safely. No live files were changed.")

# Final node-control layout and editor dialog.
final_view_marker = 'Save &amp; Close</button>'
if final_view_marker not in view:
    controls_pattern = re.compile(
        r'''<input type=hidden id="favsfile" name="favsfile".*?'''
        r'''<input type=button value="DTMF" onClick="dtmfCmd\(\);">''',
        re.DOTALL,
    )
    matches = list(controls_pattern.finditer(view))
    if len(matches) != 1:
        raise SystemExit(
            f"ERROR: Expected the AllScan node-control block exactly once, but found {len(matches)}. "
            "No live files were changed."
        )
    controls = '''<input type=hidden id="favsfile" name="favsfile" value="' . $favsFile .'">
<input type=hidden id="originalnode" name="originalnode" value="">
<input type=hidden id="editlabel" name="editlabel" value="">
<input type=hidden id="editorder" name="editorder" value="">
<label for="node">Node#</label><input type="text" inputmode="tel" pattern="[0-9a-dA-D\\*#]*"
	id="node" name="node" maxlength="10" value="' . $remNode . '">
<input type=button value="Connect" onClick="connectNode(\\'connect\\');">
<input type=button value="Disconnect" onClick="disconnectNode();">
<input type=button value="Monitor" onClick="connectNode(\\'monitor\\');">
<br>
<input type=submit name="Submit" value="Add Favorite" class="small">
<input type=button value="Edit Favorite" class="small" onClick="openFavoriteEditor();">
<input type=submit name="Submit" value="Delete Favorite" class="small"
	onClick="return confirmFavAction(\\'Delete Favorite\\');">
<input type=button value="Local Mon" onClick="connectNode(\\'localmonitor\\');">
<input type=button value="DTMF" onClick="dtmfCmd();">'''
    view = controls_pattern.sub(lambda match: controls, view, count=1)
    modal = '''
<div id="favoriteEditModal" class="favEditModal" hidden onClick="favoriteEditorBackdrop(event);">
<div class="favEditPanel" role="dialog" aria-modal="true" aria-labelledby="favoriteEditTitle">
<h3 id="favoriteEditTitle">Edit Favorite</h3>
<label for="favoriteEditNode">Node Number</label>
<input type="text" inputmode="numeric" pattern="[0-9]*" id="favoriteEditNode" maxlength="8">
<label for="favoriteEditOrder">Order</label>
<input type="number" min="1" step="1" id="favoriteEditOrder">
<label for="favoriteEditLabel">Friendly Name/Label</label>
<input type="text" id="favoriteEditLabel" maxlength="50">
<label for="favoriteEditDescription">Description</label>
<input type="text" id="favoriteEditDescription" maxlength="20">
<div class="favoriteEditDescriptionHint">20 characters max.</div>
<div class="favEditDescriptionSource"><label><input type="checkbox" id="favoriteEditUseDatabase" checked onchange="toggleFavoriteDescriptionSource();"> Use AllStarLink database Description</label></div>
<div class="favEditActions">
<button type="submit" name="Submit" value="Edit Favorite" class="small"
	onClick="return submitFavoriteEdit();">Save &amp; Close</button>
<input type="button" value="Cancel" class="small" onClick="closeFavoriteEditor();">
</div>
</div>
</div>'''
    view = replace_once(view, '</fieldset></form>', modal + '\n</fieldset></form>', "the node-control form closing tag")

# Upgrade an already-installed editor dialog that predates the Order field.
if 'id="editorder"' not in view:
    view = replace_once(view, '<input type=hidden id="editlabel" name="editlabel" value="">', '<input type=hidden id="editlabel" name="editlabel" value="">\n<input type=hidden id="editorder" name="editorder" value="">', "the existing edit hidden fields")
if 'id="editdesc"' not in view:
    view = replace_once(view, '<input type=hidden id="editlabel" name="editlabel" value=">', '<input type=hidden id="editlabel" name="editlabel" value=">\n<input type=hidden id="editdesc" name="editdesc" value=">\n<input type=hidden id="editdescdb" name="editdescdb" value="1">', "Description request hidden fields")
if 'id="favoriteEditOrder"' not in view:
    view = replace_once(view, '<label for="favoriteEditLabel">Friendly Name/Label</label>', '<label for="favoriteEditOrder">Order</label>\n<input type="number" min="1" step="1" id="favoriteEditOrder">\n<label for="favoriteEditLabel">Friendly Name/Label</label>', "the existing Favorites editor fields")

# Independent Disconnect before Monitor option. Keep all three checkboxes together.
monitor_checkbox = '''<input type=checkbox id="automondisc"><label
\tfor="automondisc">Disconnect before Monitor</label>'''
permanent_checkbox = '''<input type=checkbox id="permanent"><label for="permanent">Permanent</label>&nbsp;'''
autodisc_checkbox = '''<input type=checkbox id="autodisc"' . ($gCfg[autodisc_def] ? ' checked' : '') . ' data-autodisc-default="' . ($gCfg[autodisc_def] ? 'true' : 'false') . '"><label
\tfor="autodisc">Disconnect before Connect</label>'''
base_checkbox_row = permanent_checkbox + '\n' + autodisc_checkbox
old_two_line_row = base_checkbox_row + '\n<br>\n' + monitor_checkbox
unwrapped_checkbox_row = base_checkbox_row + '&nbsp;\n' + monitor_checkbox
final_checkbox_row = '<span style="white-space:nowrap">' + unwrapped_checkbox_row + '</span>'
if final_checkbox_row in view:
    pass
elif old_two_line_row in view:
    view = replace_once(view, old_two_line_row, final_checkbox_row, "two-line Monitor checkbox layout")
elif unwrapped_checkbox_row in view:
    view = replace_once(view, unwrapped_checkbox_row, final_checkbox_row, "unwrapped Monitor checkbox layout")
elif monitor_checkbox not in view:
    view = replace_once(view, base_checkbox_row, final_checkbox_row, "existing checkbox row")

old_connect_js = '''\t// Disconnect before Connect checkbox. Only applies if conncnt > 0
\tvar autodisc = document.getElementById('autodisc').checked;
\tif(conncnt.value < 1)
\t\tautodisc = false;
\tparms = 'remotenode='+remoteNode + '&perm='+perm + '&button='+button + '&localnode='+localNode + '&autodisc='+autodisc;'''
new_connect_js = '''\t// Independent disconnect-before actions. They apply only when links are connected.
\tvar autodisc = document.getElementById('autodisc').checked;
\tvar automondisc = (button === 'monitor') && document.getElementById('automondisc').checked;
\tif(conncnt.value < 1) {
\t\tautodisc = false;
\t\tautomondisc = false;
\t}
\tparms = 'remotenode='+remoteNode + '&perm='+perm + '&button='+button + '&localnode='+localNode
\t\t+ '&autodisc='+autodisc + '&automondisc='+automondisc;'''
if new_connect_js not in js:
    js = replace_once(js, old_connect_js, new_connect_js, "connectNode disconnect options")

old_connect_fields = "$fields = ['remotenode', 'button', 'localnode', 'perm', 'autodisc'];"
new_connect_fields = "$fields = ['remotenode', 'button', 'localnode', 'perm', 'autodisc', 'automondisc'];"
if new_connect_fields not in connect:
    connect = replace_once(connect, old_connect_fields, new_connect_fields, "connect.php request-field list")

old_connect_bool = "$autodisc = ($autodisc === 'true');"
new_connect_bool = "$autodisc = ($autodisc === 'true');\n$automondisc = ($automondisc === 'true');"
if new_connect_bool not in connect:
    connect = replace_once(connect, old_connect_bool, new_connect_bool, "autodisc boolean conversion")

old_monitor_action = '''\tcase 'monitor':
\t\tif($perm) {'''
new_monitor_action = '''\tcase 'monitor':
\t\tif($automondisc) {
\t\t\techo "Disconnect all nodes from $localnode before Monitor...";
\t\t\t$resp = $ami->command($fp, "rpt cmd $localnode ilink 6 0");
\t\t\techo $resp . BR;
\t\t\tusleep(500000);
\t\t}
\t\tif($perm) {'''
if new_monitor_action not in connect:
    connect = replace_once(connect, old_monitor_action, new_monitor_action, "Monitor action")

sorter = r'''

// Local modification: client-side sorting for Favorites Rx% and LCnt columns.
var favStatsSortCol = -1;
var favStatsSortAsc = true;

function sortFavStats(col)
{
	var table = document.getElementById('favs');
	if(!table || !table.tBodies.length || table.tBodies[0].rows.length < 2 || (col !== 5 && col !== 6))
		return;
	if(favStatsSortCol === col)
		favStatsSortAsc = !favStatsSortAsc;
	else {
		favStatsSortCol = col;
		favStatsSortAsc = false;
	}
	var tbody = table.tBodies[0];
	var rows = Array.from(tbody.rows);
	var sortedRows = rows.map(function(row, index) {
		var text = row.cells[col] ? row.cells[col].textContent.trim() : '';
		var value = parseFloat(text);
		return {row:row, index:index, value:value, missing:isNaN(value)};
	});
	sortedRows.sort(function(a, b) {
		if(a.missing && b.missing) return a.index - b.index;
		if(a.missing) return 1;
		if(b.missing) return -1;
		if(a.value === b.value) return a.index - b.index;
		return favStatsSortAsc ? a.value - b.value : b.value - a.value;
	});
	sortedRows.forEach(function(item) { tbody.appendChild(item.row); });
	var rxArrow = document.getElementById('rxSortArrow');
	var lcntArrow = document.getElementById('lcntSortArrow');
	if(rxArrow) rxArrow.textContent = '';
	if(lcntArrow) lcntArrow.textContent = '';
	if(col === 5 && rxArrow) rxArrow.textContent = favStatsSortAsc ? '▲' : '▼';
	if(col === 6 && lcntArrow) lcntArrow.textContent = favStatsSortAsc ? '▲' : '▼';
}
'''
if len(re.findall(r'\bfunction\s+sortFavStats\s*\(', js)) == 0:
    js = js.rstrip() + sorter + '\n'

editor_marker = '// Local modification: AllScan-styled Favorites editor with Node, Order, and Friendly Label fields.'
editor_js = r'''

// Local modification: AllScan-styled Favorites editor with Node, Order, and Friendly Label fields.
function selectFavorite(cell) {
	if(!cell) return;
	var node = cell.textContent.trim();
	setNodeBox(node);
	rnode.dataset.favoriteNode = node;
	rnode.dataset.favoriteLabel = cell.getAttribute('data-fav-label') || '';
}
function findSelectedFavorite() {
	var currentNode = rnode.value.trim();
	var selectedNode = rnode.dataset.favoriteNode || '';
	if(currentNode && selectedNode === currentNode) return true;
	var cells = document.querySelectorAll('#favs td.nodeNum');
	for(var i = 0; i < cells.length; i++) {
		if(cells[i].textContent.trim() === currentNode) {
			selectFavorite(cells[i]);
			return true;
		}
	}
	return false;
}
function openFavoriteEditor() {
	if(!findSelectedFavorite()) {
		alert('Select an existing favorite by clicking its node number before editing.');
		return;
	}
	var modal = document.getElementById('favoriteEditModal');
	var nodeInput = document.getElementById('favoriteEditNode');
	var labelInput = document.getElementById('favoriteEditLabel');
	var orderInput = document.getElementById('favoriteEditOrder');
	nodeInput.value = rnode.dataset.favoriteNode || '';
	labelInput.value = rnode.dataset.favoriteLabel || '';
	var favCells = document.querySelectorAll('#favs td.nodeNum');
	for(var oi = 0; oi < favCells.length; oi++) if(favCells[oi].textContent.trim() === (rnode.dataset.favoriteNode || '')) { orderInput.value = oi + 1; break; }
	modal.hidden = false;
	nodeInput.focus();
	nodeInput.select();
}
function closeFavoriteEditor() {
	var modal = document.getElementById('favoriteEditModal');
	if(modal) modal.hidden = true;
}
function favoriteEditorBackdrop(event) {
	if(event.target && event.target.id === 'favoriteEditModal') closeFavoriteEditor();
}
function submitFavoriteEdit() {
	var originalNode = rnode.dataset.favoriteNode || '';
	var newNode = document.getElementById('favoriteEditNode').value.trim();
	var newLabel = document.getElementById('favoriteEditLabel').value.trim();
	var newOrder = document.getElementById('favoriteEditOrder').value.trim();
	if(!/^[0-9]{4,8}$/.test(newNode)) {
		alert('Node number must contain 4 to 8 digits.');
		return false;
	}
	if(!newLabel || newLabel.length > 50 || /["\r\n]/.test(newLabel)) {
		alert('Friendly label must be no more than 50 characters and cannot contain double quotes or line breaks.');
		return false;
	}
	if(!/^[1-9][0-9]*$/.test(newOrder)) { alert('Order must be a positive number.'); return false; }
	document.getElementById('originalnode').value = originalNode;
	document.getElementById('editlabel').value = newLabel;
	document.getElementById('editorder').value = newOrder;
	rnode.value = newNode;
	return true;
}
document.addEventListener('keydown', function(event) {
	var modal = document.getElementById('favoriteEditModal');
	if(event.key === 'Escape' && modal && !modal.hidden) closeFavoriteEditor();
});
'''
if editor_marker not in js:
    old_editor_markers = [
        '// Local modification: AllScan-styled Favorites editor with Node and Friendly Label fields.',
        '// Local modification: select and safely edit an AllScan Favorite from the main page.',
    ]
    old_positions = [js.index(marker) for marker in old_editor_markers if marker in js]
    if old_positions:
        js = js[:min(old_positions)].rstrip()
    js = js.rstrip() + editor_js + '\n'

css_marker = '/* Local modification: AllScan Favorites editor dialog. */'
css_addition = r'''

/* Local modification: AllScan Favorites editor dialog. */
.favEditModal {position:fixed;inset:0;z-index:1000;display:flex;align-items:center;justify-content:center;padding:12px;background-color:rgba(0,0,0,0.72);}
.favEditModal[hidden] {display:none;}
.favEditPanel {box-sizing:border-box;width:min(420px,95vw);padding:12px 16px;border:3px solid rgb(51,51,119);border-radius:10px;background-color:hsl(240,25%,12%);box-shadow:0 8px 30px rgba(0,0,0,0.75);text-align:left;}
.favEditPanel h3 {margin:0 0 10px;text-align:center;font-size:16px;color:hsl(240,30%,70%);}
.favEditPanel label {display:block;margin-top:7px;color:#edc;}
.favEditPanel input[type=text] {box-sizing:border-box;width:100%;margin:2px 0 5px;padding:5px 7px;border:2px solid hsl(240,40%,60%);font-size:14px;}
.favEditActions {margin-top:10px;text-align:center;}
.favEditActions button {color:#fff;margin:2px 1px;background-color:#444;border-radius:3px;font:12px/1.25 Verdana,Arial,Helvetica,sans-serif;}
.favEditActions button:hover {background-color:#777;}
'''
if css_marker not in css:
    css = css.rstrip() + css_addition + '\n'

checks = {
    'Rx% header': 'onclick="sortFavStats(5); return false;"' in index,
    'LCnt header': 'onclick="sortFavStats(6); return false;"' in index,
    'Edit action': index.count(edit_case_marker) == 1,
    'Editable favorite Description': 'favoriteEditDescription' in view and 'editdescdb' in index and ('databaseDescription' in favs_utils if has_favs_utils else 'Favorite Description override cleanup v1.93.' in index),
    'row selection': 'onClick="selectFavorite(this)"' in index,
    'friendly label does not render as extra cell': 'htmlspecialchars(array_pop($f)' in index,
    'Save & Close dialog': final_view_marker in view,
    'sorter function': len(re.findall(r'\bfunction\s+sortFavStats\s*\(', js)) == 1,
    'editor function': len(re.findall(r'\bfunction\s+openFavoriteEditor\s*\(', js)) == 1,
    'editor CSS': css_marker in css,
    'Rx% live column': 'var busy = cells[5];' in js,
    'LCnt live column': 'var lcnt = cells[6];' in js,
    'Favorites label source': not has_v102_layout or new_fav_row in favs_utils,
    'Favorites Name auto width': 'table.favs th:nth-child(3), table.favs td:nth-child(3)' in css and 'width:max-content;' in css,
    'Complete Favorites Name': not has_favs_utils or new_name_truncation in favs_utils,
    'Name stays separate from Description': has_v102_layout or not has_favs_utils or 'Keep custom Favorites Names in the Name column v1.92.' in favs_utils,
    'TouchGUI portrait header': not has_v102_layout or new_touch_header in simple_css,
    'TouchGUI disconnect toggle': (not has_v102_layout) or ('id="autodiscBtn"' in simple_index and 'function toggleAutodiscPreference()' in simple_js and "+ '&autodisc=' + simple.autodisc)" in simple_js),
    'Monitor checkbox': view.count('id="automondisc"') == 1,
    'one-line checkbox row': final_checkbox_row in view,
    'Monitor JavaScript flag': js.count("var automondisc = (button === 'monitor')") == 1,
    'Monitor request parameter': js.count("'&automondisc='+automondisc") == 1,
    'Monitor API field': connect.count("'automondisc'") == 1,
    'Monitor API boolean': connect.count("$automondisc = ($automondisc === 'true');") == 1,
    'Monitor disconnect action': connect.count('if($automondisc)') == 1,
}
failed = [name for name, ok in checks.items() if not ok]
if failed:
    raise SystemExit('ERROR: Staged validation failed: ' + ', '.join(failed))

index_path.write_text(index, encoding="utf-8")
view_path.write_text(view, encoding="utf-8")
js_path.write_text(js, encoding="utf-8")
css_path.write_text(css, encoding="utf-8")
connect_path.write_text(connect, encoding="utf-8")
if has_favs_utils: favs_utils_path.write_text(favs_utils, encoding="utf-8")
if has_v102_layout: simple_css_path.write_text(simple_css, encoding="utf-8")
if has_v102_layout: simple_index_path.write_text(simple_index, encoding="utf-8")
if has_v102_layout: simple_js_path.write_text(simple_js, encoding="utf-8")
print('patch-ready')
PY

if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then
    python3 "$TOUCHGUI_ACTIVITY_PATCH" "$stage_simple_js" "$stage_simple_css"
fi

if [[ $has_favs_utils == true ]]; then
    python3 "$FAVORITE_DESCRIPTION_PATCH" "$stage_index" "$stage_view" "$stage_js" "$stage_favs_utils" "$stage_css"
fi

if cmp -s "$INDEX_FILE" "$stage_index" && cmp -s "$VIEW_FILE" "$stage_view" && \
   cmp -s "$JS_FILE" "$stage_js" && cmp -s "$CSS_FILE" "$stage_css" && \
   cmp -s "$CONNECT_FILE" "$stage_connect" && \
   { [[ $has_favs_utils != true ]] || cmp -s "$FAVS_UTILS_FILE" "$stage_favs_utils"; } && \
   { [[ $allscan_version != v1.02 && $allscan_version != v1.03 ]] || { cmp -s "$SIMPLE_CSS_FILE" "$stage_simple_css" && cmp -s "$SIMPLE_INDEX_FILE" "$stage_simple_index" && cmp -s "$SIMPLE_JS_FILE" "$stage_simple_js"; }; }; then
    echo "AllScan Mods are already installed. No changes made."
    echo "PHP SQLite status: pdo_sqlite and sqlite3 are enabled for Apache. AllScan requires both."
    exit 0
fi

if command -v php >/dev/null 2>&1; then
    php -l "$stage_index" >/dev/null
    php -l "$stage_view" >/dev/null
    php -l "$stage_connect" >/dev/null
    if [[ $has_favs_utils == true ]]; then php -l "$stage_favs_utils" >/dev/null; fi
    if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then php -l "$stage_simple_index" >/dev/null; fi
else
    echo "WARNING: php was not found; PHP syntax validation was skipped."
fi
if command -v node >/dev/null 2>&1; then
    node --check "$stage_js"
    if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then node --check "$stage_simple_js"; fi
else
    echo "NOTE: node was not found; JavaScript runtime syntax validation was skipped."
fi

timestamp=$(date +%Y%m%d-%H%M%S)
index_backup=$INDEX_FILE.before-allscan-mods-$timestamp
view_backup=$VIEW_FILE.before-allscan-mods-$timestamp
js_backup=$JS_FILE.before-allscan-mods-$timestamp
css_backup=$CSS_FILE.before-allscan-mods-$timestamp
connect_backup=$CONNECT_FILE.before-allscan-mods-$timestamp
if [[ $has_favs_utils == true ]]; then favs_utils_backup=$FAVS_UTILS_FILE.before-allscan-mods-$timestamp; fi
if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then simple_css_backup=$SIMPLE_CSS_FILE.before-allscan-mods-$timestamp; simple_index_backup=$SIMPLE_INDEX_FILE.before-allscan-mods-$timestamp; simple_js_backup=$SIMPLE_JS_FILE.before-allscan-mods-$timestamp; fi
cp -a -- "$INDEX_FILE" "$index_backup"
cp -a -- "$VIEW_FILE" "$view_backup"
cp -a -- "$JS_FILE" "$js_backup"
cp -a -- "$CSS_FILE" "$css_backup"
cp -a -- "$CONNECT_FILE" "$connect_backup"
if [[ $has_favs_utils == true ]]; then cp -a -- "$FAVS_UTILS_FILE" "$favs_utils_backup"; fi
if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then cp -a -- "$SIMPLE_CSS_FILE" "$simple_css_backup"; cp -a -- "$SIMPLE_INDEX_FILE" "$simple_index_backup"; cp -a -- "$SIMPLE_JS_FILE" "$simple_js_backup"; fi

installed=false
rollback() {
    if [[ $installed != true ]]; then
        cp -a -- "$index_backup" "$INDEX_FILE" 2>/dev/null || true
        cp -a -- "$view_backup" "$VIEW_FILE" 2>/dev/null || true
        cp -a -- "$js_backup" "$JS_FILE" 2>/dev/null || true
        cp -a -- "$css_backup" "$CSS_FILE" 2>/dev/null || true
        cp -a -- "$connect_backup" "$CONNECT_FILE" 2>/dev/null || true
        if [[ $has_favs_utils == true ]]; then cp -a -- "$favs_utils_backup" "$FAVS_UTILS_FILE" 2>/dev/null || true; fi
        if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then cp -a -- "$simple_css_backup" "$SIMPLE_CSS_FILE" 2>/dev/null || true; cp -a -- "$simple_index_backup" "$SIMPLE_INDEX_FILE" 2>/dev/null || true; cp -a -- "$simple_js_backup" "$SIMPLE_JS_FILE" 2>/dev/null || true; fi
        echo "ERROR: Installation failed; the original files were restored." >&2
    fi
}
trap rollback ERR

cp -- "$stage_index" "$INDEX_FILE"
cp -- "$stage_view" "$VIEW_FILE"
cp -- "$stage_js" "$JS_FILE"
cp -- "$stage_css" "$CSS_FILE"
cp -- "$stage_connect" "$CONNECT_FILE"
if [[ $has_favs_utils == true ]]; then cp -- "$stage_favs_utils" "$FAVS_UTILS_FILE"; fi
if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then cp -- "$stage_simple_css" "$SIMPLE_CSS_FILE"; cp -- "$stage_simple_index" "$SIMPLE_INDEX_FILE"; cp -- "$stage_simple_js" "$SIMPLE_JS_FILE"; fi

grep -Fq 'case "Edit Favorite":' "$INDEX_FILE"
grep -Fq 'Save &amp; Close</button>' "$VIEW_FILE"
grep -Fq 'Disconnect before Monitor</label>' "$VIEW_FILE"
grep -Fq 'if($automondisc)' "$CONNECT_FILE"
[[ $(grep -Ec 'function[[:space:]]+sortFavStats[[:space:]]*\(' "$JS_FILE") -eq 1 ]]
[[ $(grep -Ec 'function[[:space:]]+openFavoriteEditor[[:space:]]*\(' "$JS_FILE") -eq 1 ]]

if command -v php >/dev/null 2>&1; then
    php -l "$INDEX_FILE" >/dev/null
    php -l "$VIEW_FILE" >/dev/null
    php -l "$CONNECT_FILE" >/dev/null
    if [[ $has_favs_utils == true ]]; then php -l "$FAVS_UTILS_FILE" >/dev/null; fi
if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then php -l "$SIMPLE_INDEX_FILE" >/dev/null; fi
fi
if command -v node >/dev/null 2>&1; then
    node --check "$JS_FILE"
    if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then node --check "$SIMPLE_JS_FILE"; fi
fi

installed=true
trap - ERR

echo "AllScan Mods installed successfully."
echo "PHP SQLite status: pdo_sqlite and sqlite3 are enabled for Apache. AllScan requires both."
echo "Backups:"
echo "  $index_backup"
echo "  $view_backup"
echo "  $js_backup"
echo "  $css_backup"
echo "  $connect_backup"
if [[ $has_favs_utils == true ]]; then echo "  $favs_utils_backup"; fi
if [[ $allscan_version == v1.02 || $allscan_version == v1.03 ]]; then echo "  $simple_css_backup"; echo "  $simple_index_backup"; echo "  $simple_js_backup"; fi
echo "Hard-refresh the AllScan page with Ctrl+F5."
