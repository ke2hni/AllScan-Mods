#!/usr/bin/env python3
# v2.19 | 2026-12-29T20:16:00-05:00 | Created by KE2HNI
# v2.11 | 2026-12-21T23:54:00-05:00 | Created by KE2HNI
# v2.10 | 2026-12-21T22:23:00-05:00 | Created by KE2HNI
# v2.03 | 2026-12-17T11:27:00-05:00 | Created by KE2HNI
# AllScan Mods v2.02 compatibility update, 2026-12-17T10:51:00-05:00 by KE2HNI.
"""Add v1.93 editable per-favorite Description support without changing TouchGUI controls."""
from pathlib import Path
import re
import sys


MARKER = "AllScan Mods: Favorites Description editor v1.93."
INI_MARKER = "; AllScan Mods Favorite Description v1.93 "


def replace_once(text: str, old: str, new: str, name: str) -> str:
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"ERROR: Expected {name} exactly once, found {count}; no staged files were written.")
    return text.replace(old, new, 1)


def patch_favs(source: str) -> str:
    if "Favorite Description override data v1.93." not in source:
        source = replace_once(
            source,
            "\t$favsIni = parse_ini_file($favsFile, true);",
            "\t$favsIni = parse_ini_file($favsFile, true);\n"
            "\t// AllScan Mods: Read Description overrides from INI comments without changing ASTDB.\n"
            "\t$favoriteDescriptionOverrides = [];\n"
            "\t$favoriteDescriptionLines = @file($favsFile, FILE_IGNORE_NEW_LINES);\n"
            "\tif(is_array($favoriteDescriptionLines)) {\n"
            "\t\tforeach($favoriteDescriptionLines as $favoriteDescriptionLine) {\n"
            "\t\t\tif(preg_match('/^; AllScan Mods Favorite Description v1\\.93 ([0-9]{4,8}) ([A-Za-z0-9+\\/=]*|-)$/', trim($favoriteDescriptionLine), $favoriteDescriptionMatch) === 1) {\n"
            "\t\t\t\t$favoriteDescription = $favoriteDescriptionMatch[2] === '-' ? '' : base64_decode($favoriteDescriptionMatch[2], true);\n"
            "\t\t\t\tif($favoriteDescription !== false)\n"
            "\t\t\t\t\t$favoriteDescriptionOverrides[$favoriteDescriptionMatch[1]] = $favoriteDescription;\n"
            "\t\t\t}\n\t\t}\n\t}\n",
            "Favorites INI load point",
        )
        source = replace_once(
            source,
            "$favs[$i] = (object)['node'=>$m[0], 'label'=>$label, 'cmd'=>$c];",
            "$favs[$i] = (object)['node'=>$m[0], 'label'=>$label, 'cmd'=>$c, 'descriptionOverride'=>$favoriteDescriptionOverrides[$m[0]] ?? null];",
            "favorite object builder",
        )
        # Keep all statistics cells, including Keyed on v1.08.
        stats = "NBSP, NBSP, NBSP" if "$loc, NBSP, NBSP, NBSP," in source else "NBSP, NBSP"
        row = f"\t\t$favList[] = [$n, $f->node, $name, $desc, $loc, {stats}, $editName];"
        if row not in source:
            row = row.replace("$editName", "$name")
        source = replace_once(
            source,
            row,
            "\t\t// AllScan Mods: Keep the database Description separate from its optional favorite override. Favorite Description override data v1.93.\n"
            "\t\t$f->databaseDescription = $desc;\n"
            "\t\tif($f->descriptionOverride !== null)\n"
            "\t\t\t$desc = $f->descriptionOverride;\n"
            + row,
            "Favorites row builder",
        )
    # Migrate the exact two-read implementation on fresh installs and upgrades alike.
    old_read = "$favoriteDescriptionLines = @file($favsFile, FILE_IGNORE_NEW_LINES);"
    if old_read in source:
        source = replace_once(
            source, "$favsIni = parse_ini_file($favsFile, true);",
            "// AllScan Mods: parse settings and overrides from the same Favorites snapshot.\n"
            "\t$favoriteIniText = file_get_contents($favsFile);\n"
            "\t$favsIni = $favoriteIniText === false ? false : parse_ini_string($favoriteIniText, true);",
            "Favorites INI snapshot",
        )
        source = replace_once(
            source, old_read,
            '$favoriteDescriptionLines = $favoriteIniText === false ? [] : explode("\\n", $favoriteIniText);\n'
            '\tunset($favoriteIniText);', "Description snapshot",
        )
    # The Name-to-Description fallback is suppressed only by v1.92; keep the v1.93 patch
    # independent so explicit Description edits can be introduced without changing v1.92 behavior.
    return source


def migrate_limit(source: str, expression: str) -> str:
    """Update only Description validators, including previously installed JS."""
    for old in (20, 120):
        source = source.replace(f"{expression} > {old} ", f"{expression} > 50 ")
        source = source.replace(f"Description must be {old} plain-text", "Description must be 50 plain-text")
    return source


def patch_index(source: str) -> str:
    if "$newDescription = isset($parms['editdesc'])" not in source:
        source = replace_once(
            source,
            "$newOrder = isset($parms['editorder']) ? trim($parms['editorder']) : '';",
            "$newOrder = isset($parms['editorder']) ? trim($parms['editorder']) : '';\n"
            "$newDescription = isset($parms['editdesc']) ? trim($parms['editdesc']) : '';\n"
            "$useDbDescription = isset($parms['editdescdb']) && $parms['editdescdb'] === '1';",
            "Favorites editor request fields",
        )
        validation = "\t\tif(!preg_match('/^[1-9][0-9]*$/', $newOrder)) {"
        source = replace_once(
            source,
            validation,
            "\t\t// AllScan Mods: Validate optional Description overrides as single-line plain text.\n"
            "\t\tif(!$useDbDescription && (strlen($newDescription) > 50 || !checkAscii($newDescription) ||\n"
            "\t\t\tstrpos($newDescription, '\"') !== false || strpos($newDescription, \"\\r\") !== false ||\n"
            "\t\t\tstrpos($newDescription, \"\\n\") !== false)) {\n"
            "\t\t\t$msg[] = error(\"Description must be 50 plain-text characters or fewer and cannot contain quotes or line breaks.\");\n"
            "\t\t\tbreak;\n\t\t}\n" + validation,
            "Favorites Description validation point",
        )
        write_point = "\t\tif(!writeFileLines($favsFile, $favs, $msg)) {"
        source = replace_once(
            source,
            write_point,
            "\t\t// AllScan Mods: Re-key this favorite's override when its node number changes.\n"
            "\t\t$favs = array_values(array_filter($favs, function($line) use ($originalNode, $node) {\n"
            "\t\t\tif(preg_match('/^; AllScan Mods Favorite Description v1\\.93 ([0-9]{4,8}) ([A-Za-z0-9+\\/=]*|-)$/', trim($line), $match) !== 1)\n"
            "\t\t\t\treturn true;\n"
            "\t\t\treturn $match[1] !== $originalNode && $match[1] !== $node;\n"
            "\t\t}));\n"
            "\t\tif(!$useDbDescription)\n"
            "\t\t\t$favs[] = '; AllScan Mods Favorite Description v1.93 ' . $node . ' ' . ($newDescription === '' ? '-' : base64_encode($newDescription));\n"
            "\t\telse\n"
            "\t\t\t$msg[] = \"Using AllStarLink database Description for node $node.\";\n"
            + write_point,
            "Favorites Description save point",
        )
        source = replace_once(source, '\t\tcase "Edit Favorite":', '\t\t// ' + MARKER + '\n\t\tcase "Edit Favorite":', "Edit Favorite action")
    elif MARKER not in source:
        # The legacy installer builds this action inline before running this helper.
        # Accept that complete implementation and mark it; reject incomplete fragments.
        required = (
            "isset($parms['editdescdb'])",
            "Description as a comment in favorites.ini",
            "base64_encode($newDescription)",
        )
        if not all(token in source for token in required):
            raise SystemExit("ERROR: Description editor action is partially installed; review the staged index.php.")
        source = replace_once(source, '\tcase "Edit Favorite":', '\t// ' + MARKER + '\n\tcase "Edit Favorite":', "Edit Favorite action")

    # The re-key pass already removes both IDs. Only migrate the known duplicate.
    duplicate = r"""		// Remove any existing override for this favorite before appending its current mode.
		$favs = array_values(array_filter($favs, function($line) use ($node) {
			return preg_match('/^; AllScan Mods Favorite Description v1\.93 ' . preg_quote((string)$node, '/') . ' (?:[A-Za-z0-9+\/=]*|-)$/', trim($line)) !== 1;
		}));
"""
    if "Remove any existing override for this favorite before appending" in source:
        if "return $match[1] !== $originalNode && $match[1] !== $node;" not in source:
            raise SystemExit("ERROR: Unrecognized Description override filter.")
        source = replace_once(source, duplicate, "", "duplicate override filter")
    # Keep the original INI metadata and migrate both shipped server limits.
    source = migrate_limit(source, "strlen($newDescription)")

    if "Favorite Description override cleanup v1.93." not in source:
        delete_case = '\t\tcase "Delete Favorite":'
        cleanup = "\t\t// AllScan Mods: Remove a favorite's private Description override when deleting that node. Favorite Description override cleanup v1.93.\n\t\tcase \"Delete Favorite\":"
        source = replace_once(source, delete_case, cleanup, "Delete Favorite action")
        read_point = "\t\t\tif(($favs = readFileLines($favsFile, $msg, true)) === false)\n\t\t\t\tbreak;"
        read_new = read_point + "\n\t\t\t$favs = array_values(array_filter($favs, function($line) use ($node) {\n\t\t\t\treturn preg_match('/^; AllScan Mods Favorite Description v1\\\\.93 ' . preg_quote((string)$node, '/') . ' (?:[A-Za-z0-9+\\\\/=]*|-)$/', trim($line)) !== 1;\n\t\t\t}));"
        source = replace_once(source, read_point, read_new, "Delete Favorite file read")

    # Add effective and database values to the existing selectable node cell.
    if 'data-fav-description=' not in source or "Favorite Description row data v1.93." not in source:
        row_start = "\t\t$favEditLabel = htmlspecialchars(array_pop($f), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');"
        attr_end = "\t\t\t. '\" onClick=\"selectFavorite(this)\" onDblClick=\"connectNode(\\'connect\\')\"'];"
        if source.count(row_start) != 1 or source.count(attr_end) != 1:
            raise SystemExit("ERROR: Favorites row renderer differs from the supported structure; no staged files were written.")
        data_values = "\n\t\t// AllScan Mods: Attach effective and database Descriptions to the row used by the editor. Favorite Description row data v1.93.\n"
        data_values += "\t\t$favEditDescription = htmlspecialchars((string)($f[3] ?? ''), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');\n"
        data_values += "\t\t$favEditData = $favsData['favs'][$f[0]] ?? null;\n"
        data_values += "\t\t$favDatabaseDescription = htmlspecialchars((string)($favEditData->databaseDescription ?? ''), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');\n"
        data_values += "\t\t$favDescriptionCustom = ($favEditData && $favEditData->descriptionOverride !== null) ? '1' : '0';"
        if 'data-fav-description=' in source:
            existing = re.compile(r"\n\t\t// AllScan Mods: .*?\n\t\t\$favEditDescription = .*?;\n\t\t\$favDescriptionCustom = .*?;", re.DOTALL)
            source, count = existing.subn(data_values, source, count=1)
            if count != 1:
                raise SystemExit("ERROR: Existing Favorites Description row data could not be upgraded safely.")
        else:
            source = source.replace(row_start, row_start + data_values, 1)
        old_attrs = "\t\t. '\" data-fav-description=\"' . $favEditDescription . '\" data-fav-database-description=\"' . $favEditDescription . '\" data-fav-description-custom=\"' . $favDescriptionCustom"
        new_attrs = "\t\t. '\" data-fav-description=\"' . $favEditDescription\n"
        new_attrs += "\t\t. '\" data-fav-database-description=\"' . $favDatabaseDescription\n"
        new_attrs += "\t\t. '\" data-fav-description-custom=\"' . $favDescriptionCustom"
        if old_attrs in source:
            source = replace_once(source, old_attrs, new_attrs, "existing Favorites Description data attributes")
        elif 'data-fav-description=' not in source:
            source = source.replace(attr_end, new_attrs + "\n" + attr_end, 1)
    return source


def patch_view(source: str) -> str:
    description_field = (
        '<!-- AllScan Mods: Single-line 50-character favorite Description editor v2.10. -->\n'
        '<label for="favoriteEditDescription">Description</label>\n'
        '<input type="text" id="favoriteEditDescription" maxlength="50">\n'
        '<div class="favoriteEditDescriptionHint">50 characters max.</div>\n'
        '<div class="favEditDescriptionSource"><label><input type="checkbox" id="favoriteEditUseDatabase" checked onchange="toggleFavoriteDescriptionSource();"> Use AllStarLink database Description</label></div>'
    )
    if 'id="favoriteEditDescription"' not in source:
        old_fields = (
            '<input type="text" id="favoriteEditLabel" maxlength="50">',
            '<input type="text" id="favoriteEditLabel" maxlength="33">',
            '<input type="text" id="favoriteEditLabel" maxlength="120">',
        )
        old_field = next((field for field in old_fields if field in source), None)
        if old_field is None:
            raise SystemExit("ERROR: Favorites editor label field was not found; no staged files were written.")
        hint = re.search(r'<div class="favoriteEditHint">.*?</div>', source)
        if hint:
            point = hint.group(0)
            source = replace_once(source, point, point + '\n' + description_field, "Description field after the Name guidance")
        else:
            source = replace_once(source, old_field, old_field + '\n' + description_field, "Favorites editor Description field")
    else:
        # Replace the old marker in place rather than adding another on upgrade.
        source = source.replace("Single-line 20-character favorite Description editor v1.94.",
                                "Single-line 50-character favorite Description editor v2.10.")
        textarea = re.search(r'<textarea id="favoriteEditDescription"[^>]*></textarea>', source)
        if textarea:
            input_field = '<input type="text" id="favoriteEditDescription" maxlength="50">'
            marker = '<!-- AllScan Mods: Single-line 50-character favorite Description editor v2.10. -->\n'
            prefix = '' if marker.strip() in source else marker
            source = source[:textarea.start()] + prefix + input_field + source[textarea.end():]
        else:
            description_input = re.search(r'<input type="text" id="favoriteEditDescription"[^>]*>', source)
            if description_input is None:
                raise SystemExit("ERROR: Existing Description field markup is unexpected.")
            updated_input = re.sub(r'maxlength="\d+"', 'maxlength="50"', description_input.group(0))
            if updated_input != description_input.group(0):
                source = source[:description_input.start()] + updated_input + source[description_input.end():]
            if "Single-line 50-character favorite Description editor v2.10." not in source:
                source = source[:description_input.start()] + '<!-- AllScan Mods: Single-line 50-character favorite Description editor v2.10. -->\n' + source[description_input.start():]
        if 'class="favoriteEditDescriptionHint"' not in source:
            source = replace_once(source, input_field if textarea else updated_input,
                (input_field if textarea else updated_input) + '\n<div class="favoriteEditDescriptionHint">50 characters max.</div>',
                "Description character-limit guidance")
        else:
            source = re.sub(r'class="favoriteEditDescriptionHint">(?:20|120) characters max\.', 'class="favoriteEditDescriptionHint">50 characters max.', source)
    if 'id="favoriteEditUseDatabase"' not in source:
        source = replace_once(
            source,
            '<div class="favoriteEditDescriptionHint">50 characters max.</div>',
            '<div class="favoriteEditDescriptionHint">50 characters max.</div>\n'
            '<div class="favEditDescriptionSource"><label><input type="checkbox" id="favoriteEditUseDatabase" checked onchange="toggleFavoriteDescriptionSource();"> Use AllStarLink database Description</label></div>',
            "database Description preference checkbox",
        )
    # Keep the Name guidance directly beneath its field, even on already-patched dialogs.
    hint_match = re.search(r'<div class="favoriteEditHint">.*?</div>', source)
    label_match = re.search(r'<input type="text" id="favoriteEditLabel" maxlength="(?:50|33|120)">', source)
    if hint_match and label_match:
        hint_markup = hint_match.group(0)
        source = source[:hint_match.start()] + source[hint_match.end():]
        label_match = re.search(r'<input type="text" id="favoriteEditLabel" maxlength="(?:50|33|120)">', source)
        if label_match is None:
            raise SystemExit("ERROR: Favorites Name input disappeared while placing its guidance.")
        label_end = label_match.end()
        source = source[:label_end] + "\n" + hint_markup + source[label_end:]
        source = re.sub(r'(</div>)\n{2,}(?=<!-- AllScan Mods: Single-line 50-character favorite Description editor v2\.10\. -->)', r'\1\n', source, count=1)
    if 'id="editdesc"' not in source:
        source = replace_once(
            source,
            '<input type=hidden id="editlabel" name="editlabel" value="">',
            '<input type=hidden id="editlabel" name="editlabel" value="">\n'
            '<input type=hidden id="editdesc" name="editdesc" value="">\n'
            '<input type=hidden id="editdescdb" name="editdescdb" value="1">',
            "Favorites editor Description request fields",
        )
    return source


def patch_js(source: str) -> str:
    # Existing editors skip the fresh-install block below.
    source = migrate_limit(source, "newDescription.length")
    if "favoriteDescriptionOverride v1.93" not in source:
        # Legacy-generated editor already contains the same behavior inline.
        legacy_requirements = (
            "favoriteEditDescription",
            "favoriteEditUseDatabase",
            "editdescdb",
            "toggleFavoriteDescriptionSource",
        )
        if all(token in source for token in legacy_requirements):
            # Keep the inline legacy marker unique across migrations.
            if "Shared Favorites Description editor v1.93." in source:
                return source
            source = replace_once(
                source,
                "function selectFavorite(cell) {",
                "// AllScan Mods: Shared Favorites Description editor v1.93.\nfunction selectFavorite(cell) {",
                "legacy Description editor marker",
            )
            return source
        source = replace_once(
            source,
            "\trnode.dataset.favoriteLabel = cell.getAttribute('data-fav-label') || '';",
            "\trnode.dataset.favoriteLabel = cell.getAttribute('data-fav-label') || '';\n"
            "\t// favoriteDescriptionOverride v1.93 keeps database and custom values distinct.\n"
            "\t// AllScan Mods: Load effective and database Description values for the shared editor.\n"
            "\trnode.dataset.favoriteDescription = cell.getAttribute('data-fav-description') || '';\n"
            "\trnode.dataset.favoriteDatabaseDescription = cell.getAttribute('data-fav-database-description') || '';\n"
            "\trnode.dataset.favoriteDescriptionCustom = cell.getAttribute('data-fav-description-custom') || '0';",
            "selected favorite Description data",
        )
        # v1.09 uses scoped $() lookups. Expose the checkbox callback to PHP markup.
        # v1.14 uses the same $ helper globally and needs no window export.
        scoped = "Object.assign(window, {" in source
        modern = scoped or "const newOrder = $('favoriteEditOrder').value.trim();" in source
        label = "\tlabelInput.value = rnode.dataset.favoriteLabel || '';"
        if modern:
            label = "\t$('favoriteEditLabel').value = rnode.dataset.favoriteLabel || '';"
        if scoped:
            source = replace_once(source, "submitFavoriteEdit, openScheduleDialog,",
                                  "submitFavoriteEdit, toggleFavoriteDescriptionSource, openScheduleDialog,",
                                  "Description handler export")
        source = replace_once(
            source, label, label + "\n"
            "\tvar descriptionInput = document.getElementById('favoriteEditDescription');\n"
            "\tvar useDatabaseDescription = document.getElementById('favoriteEditUseDatabase');\n"
            "\tdescriptionInput.dataset.effectiveValue = rnode.dataset.favoriteDescription || '';\n"
            "\tdescriptionInput.dataset.databaseValue = rnode.dataset.favoriteDatabaseDescription || '';\n"
            "\tdescriptionInput.dataset.customValue = descriptionInput.dataset.effectiveValue;\n"
            "\tuseDatabaseDescription.checked = rnode.dataset.favoriteDescriptionCustom !== '1';\n"
            "\tdescriptionInput.value = descriptionInput.dataset.effectiveValue;\n"
            "\ttoggleFavoriteDescriptionSource();",
            "editor Description prefill",
        )
        toggle = """\n// AllScan Mods: Toggle between live database Description and a saved favorite override.\nfunction toggleFavoriteDescriptionSource() {\n\tvar field = document.getElementById('favoriteEditDescription');\n\tvar useDatabase = document.getElementById('favoriteEditUseDatabase').checked;\n\tif(useDatabase) {\n\t\tif(!field.disabled) field.dataset.customValue = field.value;\n\t\tfield.value = field.dataset.databaseValue || '';\n\t\tfield.disabled = true;\n\t} else {\n\t\tfield.disabled = false;\n\t\tfield.value = field.dataset.customValue || field.dataset.effectiveValue || '';\n\t}\n}\n"""
        source = replace_once(source, "function closeFavoriteEditor() {", toggle + "\nfunction closeFavoriteEditor() {", "editor Description source toggle")
        # Insert the same validation and request values around either upstream syntax.
        order = "\tconst newOrder = $('favoriteEditOrder').value.trim();" if modern else "\tvar newOrder = document.getElementById('favoriteEditOrder').value.trim();"
        source = replace_once(source, order, order + "\n\tvar newDescription = document.getElementById('favoriteEditDescription').value.trim();\n\tvar useDatabaseDescription = document.getElementById('favoriteEditUseDatabase').checked;", "submitted Description values")
        validation = "\tif(!/^[1-9][0-9]*$/.test(newOrder)) {"
        source = replace_once(source, validation, "\tif(!useDatabaseDescription && (newDescription.length > 50 || /[\\\"\\r\\n]/.test(newDescription) || /[^\\x20-\\x7e]/.test(newDescription))) { alert('Description must be 50 plain-text characters or fewer.'); return false; }\n" + validation, "Description browser validation")
        submit = "\t$('editlabel').value = newLabel;" if modern else "\tdocument.getElementById('editlabel').value = newLabel;"
        source = replace_once(source, submit, submit + "\n\tdocument.getElementById('editdesc').value = newDescription;\n\tdocument.getElementById('editdescdb').value = useDatabaseDescription ? '1' : '0';", "Description request values")
    return source


def patch_css(source: str) -> str:
    if "Favorites Description editor styling v1.93." not in source:
        source = source.rstrip() + """\n\n/* AllScan Mods: Favorites Description editor styling v1.93. */\n.favEditPanel {max-height:95vh;overflow-y:auto;}\n.favEditPanel .favoriteEditDescriptionHint {margin:0 0 5px;color:hsl(240,30%,70%);font-size:10px;}\n.favEditPanel .favEditDescriptionSource label {display:flex;align-items:center;gap:6px;margin:2px 0 5px;font-size:11px;}\n.favEditPanel .favEditDescriptionSource input {width:auto;margin:0;}\n"""
    else:
        source = re.sub(r"\.favEditPanel textarea \{[^}]*\}\n?", "", source)
        if ".favEditPanel .favoriteEditDescriptionHint" not in source:
            source += "\n.favEditPanel .favoriteEditDescriptionHint {margin:0 0 5px;color:hsl(240,30%,70%);font-size:10px;}\n"
    # Match the Order number field outline to the other editor inputs without changing its sizing.
    order_border = "/* AllScan Mods: Favorites Order field outline v1.95. */\n.favEditPanel #favoriteEditOrder {border:2px solid hsl(240,40%,60%);}\n"
    if "Favorites Order field outline v1.95." not in source:
        source = source.rstrip() + "\n\n" + order_border
    return source


# v2.11 keeps the dashboard text independent of the optional one-line card value.
def card_editor(index, view, js, favs, css):
    def swap(text, old, new):
        return replace_once(text, old, new, "TouchGUI Description: " + old[:44])

    if 'amCardOverrides' not in favs:
        favs = swap(favs, '$favoriteDescriptionOverrides = [];',
                    '$favoriteDescriptionOverrides = [];\n\t$amCardOverrides = [];')
        anchor = 'foreach($favoriteDescriptionLines as $favoriteDescriptionLine) {'
        favs = swap(favs, anchor, anchor + r"""
            // Read both kinds of override from the same INI snapshot.
            if(preg_match('/^; AllScan Mods Card v2\.11 ([0-9]{4,8}) ([A-Za-z0-9+\/=]+)$/D', trim($favoriteDescriptionLine), $card)) {
                $short = base64_decode($card[2], true);
                if($short !== false && preg_match('/^[ -~]{1,20}$/D', $short))
                    $amCardOverrides[$card[1]] = $short;
                continue;
            }""")
        favs = swap(favs, "'descriptionOverride'=>", "'cardDescription'=>$amCardOverrides[$m[0]] ?? '', 'descriptionOverride'=>")
    if 'data-fav-card=' not in index:
        anchor = "$favEditData = $favsData['favs'][$f[0]] ?? null;"
        index = swap(index, anchor, anchor + r"""
        // Only the table cell gets an anchor. Keep the raw editor values as text.
        $amCard = htmlspecialchars($favEditData->cardDescription ?? '', ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
        $amText = trim((string)($f[3] ?? ''));
        $f[3] = $favEditDescription;
        if(preg_match('~^(?:https?://)?(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}(?::[0-9]{1,5})?(?:[/?#][^\s<>"]*)?$~iD', $amText)) {
            $amURL = preg_match('~^https?://~i', $amText) ? $amText : 'https://' . $amText;
            if(filter_var($amURL, FILTER_VALIDATE_URL))
                $f[3] = '<a class="amWebsite" target="_blank" rel="noopener noreferrer" href="' .
                    htmlspecialchars($amURL, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8') . '">' . $favEditDescription . '</a>';
        }""")
        anchor = '''. '" data-fav-description="' . $favEditDescription'''
        index = swap(index, anchor, '''. '" data-fav-card="' . $amCard\n\t\t''' + anchor)
        anchor = "$useDbDescription = isset($parms['editdescdb']) && $parms['editdescdb'] === '1';"
        index = swap(index, anchor, anchor + r"""
        // A cached pre-v2.11 editor must not silently clear a saved card value.
        $amShort = $parms['editcard'] ?? null;
        if($amShort !== null && (!is_string($amShort) || !preg_match('/^[ !#-~]{0,20}$/D', $amShort))) {
            $msg[] = error("TouchGUI text must be 20 plain-text characters or fewer without double quotes.");
            break;
        }
        if($amShort !== null) $amShort = trim($amShort);""")
        anchor = 'function($line) use ($originalNode, $node) {'
        index = swap(index, anchor, r"""function($line) use ($originalNode, $node, &$amShort) {
            if(preg_match('/^; AllScan Mods Card v2\.11 ([0-9]{4,8}) ([A-Za-z0-9+\/=]+)$/D', trim($line), $card)) {
                if($card[1] === $originalNode && $amShort === null)
                    $amShort = base64_decode($card[2], true);
                return $card[1] !== $originalNode && $card[1] !== $node;
            }""")
        anchor = "$favs[] = '; AllScan Mods Favorite Description v1.93 '"
        pos = index.index(anchor)
        # Insert before the database conditional to preserve the matching else.
        pos = index.rindex('if(!$useDbDescription)', 0, pos)
        index = index[:pos] + """if(is_string($amShort) && $amShort !== '')
            $favs[] = '; AllScan Mods Card v2.11 ' . $node . ' ' . base64_encode($amShort);
        """ + index[pos:]
        # A single delete must remove both metadata records.
        line = next((s for s in index.splitlines() if 'return preg_match' in s and 'Favorite Description' in s and 'preg_quote' in s), None)
        if not line:
            raise SystemExit("ERROR: Missing single-delete metadata filter.")
        index = swap(index, line, r"""                return !preg_match('/^; AllScan Mods (?:Favorite Description v1\.93|Card v2\.11) ' . preg_quote((string)$node, '/') . ' /', trim($line));""")
    if 'id="favoriteEditCard"' not in view:
        fields = re.search(r'(<label for="favoriteEditNode">[^<]+</label>\s*<input [^>]*id="favoriteEditNode"[^>]*>)\s*(<label for="favoriteEditOrder">[^<]+</label>\s*<input [^>]*id="favoriteEditOrder"[^>]*>)', view)
        if not fields:
            raise SystemExit("ERROR: Unrecognized Order or Node field.")
        view = swap(view, fields[0], '<div class="amOrderNode"><div>' + fields[2] + '</div><div>' + fields[1] + '</div></div>')
        anchor = '<input type=hidden id="editdescdb" name="editdescdb" value="1">'
        view = swap(view, anchor, anchor + '\n<input type=hidden id="editcard" name="editcard" value="">')
        anchor = 'Use AllStarLink database Description</label></div>'
        view = swap(view, anchor, anchor + """
<label for="favoriteEditCard">TouchGUI Description <small>(optional)</small></label>
<input type="text" id="favoriteEditCard" maxlength="20" aria-describedby="amCardHint">
<div id="amCardHint" class="favoriteEditDescriptionHint">20 max. Blank uses a shortened Description.</div>
""".rstrip())
    if 'rnode.dataset.amCard' not in js:
        anchor = "rnode.dataset.favoriteDescriptionCustom = cell.getAttribute('data-fav-description-custom') || '0';"
        js = swap(js, anchor, anchor + "\n\trnode.dataset.amCard = cell.getAttribute('data-fav-card') || '';")
        anchor = "var descriptionInput = document.getElementById('favoriteEditDescription');"
        js = swap(js, anchor, anchor + "\n\tdocument.getElementById('favoriteEditCard').value = rnode.dataset.amCard || '';")
        anchor = "document.getElementById('editdesc').value = newDescription;"
        js = swap(js, anchor, """var card = document.getElementById('favoriteEditCard').value.trim();
    if(!/^[ !#-~]{0,20}$/.test(card)) {
        alert('TouchGUI text must be 20 plain-text characters or fewer without double quotes.');
        return false;
    }
    document.getElementById('editcard').value = card;
    """ + anchor)
    if '.amOrderNode' not in css:
        css += """
/* AllScan Mods v2.11: compact number fields and dashboard-only web links. */
.favEditPanel .amOrderNode {display:grid;grid-template-columns:minmax(0,3fr) minmax(0,7fr);gap:12px}
.favEditPanel .amOrderNode input {box-sizing:border-box;width:100%;min-width:0;height:31px;margin:2px 0 5px;padding:5px 7px;font-size:14px}
#favs a.amWebsite {color:inherit;text-decoration:underline;text-underline-offset:2px}
#favs a.amWebsite:hover,#favs a.amWebsite:focus {color:#72deff}
"""
    return index, view, js, favs, css


def card_display(page, script, style):
    # Retain the full desc for Parrot checks, Name cleanup and the connected banner.
    if "'amCard' =>" not in page:
        anchor = "'desc' => $f[3],"
        page = replace_once(page, anchor, anchor + "\n\t\t'amCard' => $favsData['favs'][$f[0]]->cardDescription ?? '',", "TouchGUI card data")
    if 'function amCardText(' not in script:
        anchor = 'function channelDescription(channel) {'
        script = replace_once(script, anchor, r"""// AllScan Mods v2.11: shorten only the cyan card line, never the saved value.
function amCardText(channel) {
    if(channel.amCard) return channel.amCard;
    let text = channelDescription(channel);
    if(/^(?:https?:\/\/|www\.)/i.test(text))
        text = text.replace(/^(?:https?:\/\/)?(?:www\.)?/i, '').replace(/\/+$/, '');
    const chars = Array.from(text);
    return chars.length > 20 ? chars.slice(0, 19).join('') + '…' : text;
}
""" + anchor, "TouchGUI description formatter")
        script = replace_once(script, 'escapeHtml(channelDescription(channel))', 'escapeHtml(amCardText(channel))', "TouchGUI card text")
    if 'escapeHtml(amCardText(channel))' not in script:
        raise SystemExit("ERROR: Incomplete TouchGUI card renderer.")
    if '/* AllScan Mods: one-line card v2.11 */' not in style:
        style += """
/* AllScan Mods: one-line card v2.11 */
.channel-description {white-space:nowrap!important;overflow:hidden!important;text-overflow:ellipsis}
"""
    return page, script, style


def preserve_order(index, js):
    # Compare with the original input, then let PHP resolve untouched order from the file.
    if '$amKeepOrder' not in index:
        validation = "if(!preg_match('/^[1-9][0-9]*$/', $newOrder)) {"
        index = replace_once(index, validation,
            "$amKeepOrder = $newOrder === 'keep';\n\t\t\tif(!$amKeepOrder && " + validation.removeprefix("if("),
            'favorite order validation')
        bounds = 'if($currentOrder === null || (int)$newOrder > count($favoritePairs)) {'
        index = replace_once(index, bounds,
            'if($amKeepOrder) $newOrder = (string)$currentOrder;\n\t\t\t' + bounds,
            'saved favorite position')
    if 'amSavedOrder' not in js:
        # Sort a detached list by the permanent # column, never the visible table.
        start = js.index('function openFavoriteEditor() {')
        end = js.index('nodeInput.focus();', start)
        editor = js[start:end]
        queries = ("document.querySelectorAll('#favs td.nodeNum')", 'favNodeCells()')
        matches = [q for q in queries if q in editor]
        if len(matches) != 1:
            raise SystemExit("ERROR: Unrecognized favorite order lookup.")
        query = matches[0]
        ordered = "Array.from(" + query + ").sort((a, b) =>\n\t\tNumber(a.parentNode.cells[0].textContent) - Number(b.parentNode.cells[0].textContent))"
        editor = replace_once(editor, query, ordered, 'saved favorite order')
        js = (js[:start] + editor + "const amOrder = document.getElementById('favoriteEditOrder');\n"
              "\tamOrder.dataset.amSavedOrder = amOrder.value;\n\t" + js[end:])
        js = replace_once(js, "('editorder').value = newOrder;",
            "('editorder').value = newOrder === document.getElementById('favoriteEditOrder').dataset.amSavedOrder ? 'keep' : newOrder;",
            'explicit favorite move')
    return index, js


def main() -> None:
    if len(sys.argv) not in (6, 9):
        raise SystemExit("Usage: favorite-description.py INDEX_PHP VIEWUTILS_PHP MAIN_JS FAVSUTILS_PHP MAIN_CSS [SIMPLE_INDEX SIMPLE_JS SIMPLE_CSS]")
    index_path, view_path, js_path, favs_path, css_path = map(Path, sys.argv[1:6])
    # Prepare every changed file in memory first, so a mismatch never partially edits staged inputs.
    changed = {
        index_path: patch_index(index_path.read_text(encoding="utf-8")),
        view_path: patch_view(view_path.read_text(encoding="utf-8")),
        js_path: patch_js(js_path.read_text(encoding="utf-8")),
        favs_path: patch_favs(favs_path.read_text(encoding="utf-8")),
        css_path: patch_css(css_path.read_text(encoding="utf-8")),
    }
    # Stage the editor and card changes together before publishing any file.
    editor = card_editor(*changed.values())
    changed = dict(zip(changed, editor))
    changed[index_path], changed[js_path] = preserve_order(changed[index_path], changed[js_path])
    if len(sys.argv) == 9:
        paths = list(map(Path, sys.argv[6:]))
        changed.update(zip(paths, card_display(*(path.read_text(encoding='utf-8') for path in paths))))
    # Do not publish a mix of old and new limits after a partial restore.
    for path, token in ((index_path, 'strlen($newDescription) > 50 '),
                        (js_path, 'newDescription.length > 50 '),
                        (view_path, 'id="favoriteEditDescription" maxlength="50"')):
        if token not in changed[path]:
            raise SystemExit(f"ERROR: Unrecognized Description limit in {path.name}.")
    # Reject fragmentary JavaScript before publishing any staged files.
    if not all(token in changed[js_path] for token in ("function toggleFavoriteDescriptionSource()", "getElementById('editdescdb').value = useDatabaseDescription")):
        raise SystemExit("ERROR: Incomplete Description JavaScript. Restore the matching main.js backup.")
    for path, content in changed.items():
        path.write_text(content, encoding="utf-8")
    print("Favorites Description editor and shared TouchGUI Description data are patch-ready.")


if __name__ == "__main__":
    main()
