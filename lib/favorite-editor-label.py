#!/usr/bin/env python3
# AllScan Mods v1.99 compatibility update, 2026-12-13T18:05:02-05:00 by KE2HNI.
"""Keep the shared Favorites editor label call-sign-free and easy to read."""
from pathlib import Path
import sys


def replace_once(text: str, old: str, new: str, description: str) -> str:
    count = text.count(old)
    if count != 1:
        raise SystemExit(
            f"ERROR: Expected {description} exactly once, found {count}. "
            "No staged files were written."
        )
    return text.replace(old, new, 1)


def main() -> None:
    if len(sys.argv) != 6:
        raise SystemExit(
            "Usage: favorite-editor-label.py INDEX_PHP VIEWUTILS_PHP MAIN_JS FAVSUTILS_PHP MAIN_CSS"
        )
    index_path, view_path, js_path, favs_path, css_path = map(Path, sys.argv[1:])
    index = index_path.read_text(encoding="utf-8")
    view = view_path.read_text(encoding="utf-8")
    js = js_path.read_text(encoding="utf-8")
    favs = favs_path.read_text(encoding="utf-8")
    css = css_path.read_text(encoding="utf-8")

    view_marker = "<!-- AllScan Mods: 50-character call-sign-free Favorites editor label v1.94. -->"
    view_markers_old = (
        "// AllScan Mods: 33-character call-sign-free Favorites editor label v1.37.",
        "<!-- AllScan Mods: 33-character call-sign-free Favorites editor label v1.38. -->",
        "<!-- AllScan Mods: 33-character call-sign-free Favorites editor label v1.39. -->",
        "<!-- AllScan Mods: 33-character call-sign-free Favorites editor label v1.40. -->",
        "<!-- AllScan Mods: 33-character call-sign-free Favorites editor label v1.41. -->",
        "<!-- AllScan Mods: 33-character call-sign-free Favorites editor label v1.42. -->",
        "<!-- AllScan Mods: 33-character call-sign-free Favorites editor label v1.43. -->",
        "<!-- AllScan Mods: 50-character call-sign-free Favorites editor label v1.91. -->",
        "<!-- AllScan Mods: 50-character call-sign-free Favorites editor label v1.92. -->",
        "<!-- AllScan Mods: 50-character call-sign-free Favorites editor label v1.93. -->",
    )
    fav_marker = "// AllScan Mods: Call-sign-free Favorites editor value v1.43."
    fav_markers_old = (
        "// AllScan Mods: Call-sign-free Favorites editor value v1.37.",
        "// AllScan Mods: Call-sign-free Favorites editor value v1.38.",
        "// AllScan Mods: Call-sign-free Favorites editor value v1.39.",
        "// AllScan Mods: Call-sign-free Favorites editor value v1.40.",
        "// AllScan Mods: Call-sign-free Favorites editor value v1.41.",
        "// AllScan Mods: Call-sign-free Favorites editor value v1.42.",
    )
    css_marker = "/* AllScan Mods: Favorites editor call-sign hint v1.43. */"
    old_css_markers = (
        "/* AllScan Mods: Favorites editor call-sign hint v1.39. */",
        "/* AllScan Mods: Favorites editor call-sign hint v1.40. */",
        "/* AllScan Mods: Favorites editor call-sign hint v1.41. */",
        "/* AllScan Mods: Favorites editor call-sign hint v1.42. */",
    )
    hint_markup = '<div class="favoriteEditHint">The callsign is added automatically. 50 characters max.</div>'
    old_hint_markup = '<div class="favoriteEditHint">The callsign is added automatically.</div>'
    hint_style = (
        ".favEditPanel .favoriteEditHint {margin:2px 0 6px;color:hsl(240,30%,70%);"
        "font-size:10px;font-weight:normal;}"
    )
    label_style_old = ".favEditPanel label {display:block;margin-top:7px;color:#edc;}"
    label_style = ".favEditPanel label {display:block;margin-top:7px;color:#edc;font-size:12px;}"

    if (view_marker in view and fav_marker in favs and css_marker in css
            and hint_markup in view and hint_style in css and label_style in css):
        print("Favorites editor label and guidance are already applied.")
        return

    # Keep up to 50 call-sign-free name characters in the editor's hidden value.
    insertion = "\t\t// Name is derived from favorites file text, but if that contained only redundant information to what\n"
    value_marker_present = any(marker in favs for marker in fav_markers_old) or fav_marker in favs
    if not value_marker_present:
        if favs.count(insertion) != 1:
            raise SystemExit("ERROR: Expected the v1.04 favorite-name cleanup block exactly once.")
        favs = favs.replace(
            insertion,
            insertion + "\t\t" + fav_marker + "\n\t\t$editName = substr($name, 0, 50);\n",
            1,
        )
    else:
        for old in fav_markers_old:
            if old in favs:
                favs = replace_once(favs, old, fav_marker, "the previous editor value marker")
        favs = favs.replace("$editName = substr($name, 0, 33);", "$editName = substr($name, 0, 50);")
    old_fav_row = "$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP, $name];"
    new_fav_row = "$favList[] = [$n, $f->node, $name, $desc, $loc, NBSP, NBSP, $editName];"
    # Keep the extra Keyed slot before the hidden editor value in v1.08.
    if "$loc, NBSP, NBSP, NBSP," in favs:
        old_fav_row = old_fav_row.replace("$loc,", "$loc, NBSP,")
        new_fav_row = new_fav_row.replace("$loc,", "$loc, NBSP,")
    if old_fav_row in favs:
        favs = replace_once(favs, old_fav_row, new_fav_row, "the v1.04 Favorites editor data value")
    elif new_fav_row not in favs:
        raise SystemExit("ERROR: Existing Favorites editor data structure is unexpected.")

    # Replace stock field/help markup or migrate the earlier v1.37/v1.38 help.
    old_field = '<input type="text" id="favoriteEditLabel" maxlength="120">'
    if old_field in view:
        view = replace_once(view, old_field,
                            '<input type="text" id="favoriteEditLabel" maxlength="50">',
                            "the v1.04 Favorites editor label field")
    elif '<input type="text" id="favoriteEditLabel" maxlength="33">' in view:
        view = replace_once(view,
                            '<input type="text" id="favoriteEditLabel" maxlength="33">',
                            '<input type="text" id="favoriteEditLabel" maxlength="50">',
                            "the existing 33-character Favorites editor label field")
    elif '<input type="text" id="favoriteEditLabel" maxlength="50">' not in view:
        raise SystemExit("ERROR: Existing Favorites editor label field is unexpected.")
    old_help = '<small>Up to 33 characters. The callsign is added automatically.</small>'
    if old_help in view:
        view = replace_once(view, old_help, hint_markup, "the previous Favorites editor guidance")
    elif '<small>The callsign is added automatically.</small>' in view:
        view = replace_once(view, '<small>The callsign is added automatically.</small>', hint_markup,
                            "the previous Favorites editor guidance")
    elif old_hint_markup in view:
        view = replace_once(view, old_hint_markup, hint_markup, "the v1.92 call-sign guidance")
    elif hint_markup not in view:
        view = replace_once(
            view,
            '<input type="text" id="favoriteEditLabel" maxlength="50">',
            '<input type="text" id="favoriteEditLabel" maxlength="50">\n' + hint_markup,
            "the v1.04 Favorites editor guidance insertion point",
        )

    label_marker_old = next((marker for marker in view_markers_old if marker in view), None)
    if view_marker not in view:
        if label_marker_old:
            view = replace_once(view, label_marker_old, view_marker, "the previous editor marker")
        else:
            view = replace_once(view,
                                '<label for="favoriteEditLabel">Friendly Name/Label</label>',
                                view_marker + "\n<label for=\"favoriteEditLabel\">Friendly Name/Label</label>",
                                "the v1.04 Favorites editor label")

    # Upgrade recognized stock or previously patched browser validation to 50 characters.
    if "newLabel.length > 50" not in js:
        if "newLabel.length > 120" in js:
            js = js.replace("!newLabel || newLabel.length > 120", "newLabel.length > 50")
            js = js.replace("1 to 120 characters", "no more than 50 characters")
        elif "newLabel.length > 33" in js:
            js = js.replace("newLabel.length > 33", "newLabel.length > 50")
            js = js.replace("no more than 33 characters", "no more than 50 characters")
        else:
            raise SystemExit("ERROR: Existing browser-side Favorites validation is unexpected.")

    # Upgrade server-side validation for the stock and prior 33-character states.
    if "strlen($newLabel) > 50" not in index:
        if "strlen($newLabel) > 120" in index:
            index = index.replace("$newLabel === '' || strlen($newLabel) > 120", "strlen($newLabel) > 50")
            index = index.replace("1 to 120 plain-text characters", "no more than 50 plain-text characters")
        elif "strlen($newLabel) > 33" in index:
            index = index.replace("strlen($newLabel) > 33", "strlen($newLabel) > 50")
            index = index.replace("no more than 33 plain-text characters", "no more than 50 plain-text characters")
        else:
            raise SystemExit("ERROR: Existing server-side Favorites validation is unexpected.")
    old_message = 'Friendly label must be 1 to 120 plain-text characters and '
    new_message = 'Friendly label must be no more than 50 plain-text characters and '
    old_message_33 = 'Friendly label must be no more than 33 plain-text characters and '
    if old_message in index:
        index = replace_once(index, old_message, new_message, "the v1.04 label validation message")
    elif old_message_33 in index:
        index = replace_once(index, old_message_33, new_message, "the previous 33-character validation message")

    if css_marker not in css:
        old_hint_styles = (
            ".favEditPanel .favoriteEditHint {margin:2px 0 6px;color:#edc;"
            "font-size:13px;font-weight:bold;line-height:1.25;}",
            ".favEditPanel .favoriteEditHint {margin:2px 0 6px;color:#fff;"
            "font:12px/1.25 Verdana,Arial,Helvetica,sans-serif;font-weight:normal;}",
            ".favEditPanel .favoriteEditHint {margin:2px 0 6px;color:#fff;font-size:11px;}",
            ".favEditPanel .favoriteEditHint {margin:2px 0 6px;color:hsl(240,30%,70%);"
            "font-size:10px;font-weight:normal;}",
        )
        old_css_marker = next((marker for marker in old_css_markers if marker in css), None)
        old_hint_style = next((style for style in old_hint_styles if style in css), None)
        if old_css_marker and old_hint_style:
            css = replace_once(css, old_css_marker, css_marker, "the previous guidance style marker")
            css = replace_once(css, old_hint_style, hint_style, "the previous explicit guidance style")
        elif ".favEditPanel .favoriteEditHint" in css:
            raise SystemExit("ERROR: Existing Favorites guidance style is unexpected.")
        else:
            css = css.rstrip() + "\n\n" + css_marker + "\n" + hint_style + "\n"
    elif hint_style not in css:
        raise SystemExit("ERROR: Existing v1.43 Favorites guidance style is incomplete.")

    if label_style not in css:
        # v1.08 uses one declaration per line for the same label style.
        if label_style_old not in css:
            label_style_old = ".favEditPanel label {\ndisplay:block;\nmargin-top:7px;\ncolor:#edc;\n}"
        if label_style_old not in css:
            raise SystemExit("ERROR: Existing Favorites field-label style is unexpected.")
        css = replace_once(css, label_style_old, label_style, "the stock Favorites field-label style")

    # Only write after each upstream structure has been recognized.
    favs_path.write_text(favs, encoding="utf-8")
    view_path.write_text(view, encoding="utf-8")
    js_path.write_text(js, encoding="utf-8")
    index_path.write_text(index, encoding="utf-8")
    css_path.write_text(css, encoding="utf-8")
    print("Favorites editor label and readable guidance are patch-ready.")


if __name__ == "__main__":
    main()
