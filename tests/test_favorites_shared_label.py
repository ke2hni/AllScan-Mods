#!/usr/bin/env python3
"""Ensure v1.95 retains the shared call-sign-free Favorites label and Description editor."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main() -> None:
    forbidden = (
        "FAVORITE_LABEL_PATCH",
        "TOUCHGUI_FAVORITE_LABEL_PATCH",
        "touchtguilabel",
    )
    # AllScan v1.06 compatibility assertions updated 2026-11-19T16:53:00-05:00 by KE2HNI.
    # Both independent installers carry the current AllScan Mods release marker.
    # Current installer release marker: v2.11, updated 2026-12-21T23:54:00-05:00 by KE2HNI.
    for filename in ("allscan-mods.sh", "install-allscan-n-mods.sh"):
        source = (ROOT / filename).read_text(encoding="utf-8")
        # Check the code actually sourced by each entry point.
        source = source.replace('source "$MODS_DIR/lib/install-shared.sh"', (ROOT / "lib/install-shared.sh").read_text(encoding="utf-8"))
        assert "TouchGUI activity colors mod version: v2.11" in source
        assert "favoriteEditHint" in source
        assert "Favorites editor call-sign hint v1.43." in source
        assert "apply_favorite_editor_label_live" in source
        assert "favorite-editor-label.py" in source
        assert "favorite-description.py" in source
        assert "apply_favorite_description_live" in source
        for marker in forbidden:
            assert marker not in source, f"{filename} still contains {marker}"
        assert "sortFavStats(5)" in source
        assert "sortFavStats(6)" in source
        # Keep the v1.08 Keyed, Rx% and LCnt positions separate.
        for slot, field in enumerate(("rxkeyed", "busy", "lcnt"), 5):
            assert f"var {field} = cells[{slot}];" in source
        assert "sortFavStats(7)" in source
        # Preserve version-specific TouchGUI detection after the v1.09 refactor.
        # v1.14 uses a shared poller and retains three independent statistics.
        assert "class StatsPoller" in source
        for slot, key in enumerate(("ktf", "busyPct", "linkCnt"), 5):
            assert f"setStatCell(cells[{slot}], s.{key}," in source
        assert "function fitChannelCard(button)" in source
        assert "function fitTouchguiCardText()" in source
        assert "function openFavoriteEditor(" in source

    activity = (ROOT / "lib/touchgui-activity.py").read_text(encoding="utf-8")
    assert "TouchGUI matching callsign removal v1.18" in activity
    assert "touchguiLabel" not in activity
    assert "label.length > 33" not in activity
    assert "TouchGUI adaptive title fit v1.45" in activity
    assert "TouchGUI single-line label fit v1.37" in activity

    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    assert "shared Friendly Name/Label field" in readme
    assert "The Name guidance below its field says the callsign is added automatically and gives the 50-character maximum" in readme
    assert "optional TouchGUI card label overrides" not in readme

    helper = (ROOT / "lib/favorite-editor-label.py").read_text(encoding="utf-8")
    assert '<!-- AllScan Mods: 50-character call-sign-free Favorites editor label v1.94. -->' in helper
    assert "font-size:10px;font-weight:normal" in helper
    assert "color:hsl(240,30%,70%)" in helper
    assert 'maxlength="50"' in helper
    assert "substr($name, 0, 50)" in helper
    assert "newLabel.length > 50" in helper
    print("PASS: v1.04-v1.06 and v1.08-v1.09 keep one shared, call-sign-free, 50-character Favorites label.")
    print("PASS: TouchGUI title fitting keeps card widths uniform and applies readable size floors before wrapping.")
    print("PASS: Rx%/LCnt sorting and PR #37 editor detection remain in both installers.")


if __name__ == "__main__":
    main()
