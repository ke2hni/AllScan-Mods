#!/usr/bin/env python3
"""Check v1.95 Favorites editor styling and v2.10 Description editing behavior."""
from pathlib import Path
import shutil
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]
UPSTREAM = ROOT.parent.parent / "upstream" / "AllScan-main"


def patch_fixture(source_dir: Path, migrate_120_limit: bool = False) -> dict[str, str]:
    with tempfile.TemporaryDirectory(prefix="favs-description-v193-") as folder:
        target = Path(folder)
        paths = {
            "index.php": target / "index.php",
            "viewUtils.php": target / "viewUtils.php",
            "main.js": target / "main.js",
            "favsUtils.php": target / "favsUtils.php",
            "main.css": target / "main.css",
        }
        for name, path in paths.items():
            source = source_dir / name if name in ("index.php",) else source_dir / "include" / name
            if name == "main.js":
                source = source_dir / "js" / name
            elif name == "main.css":
                source = source_dir / "css" / name
            shutil.copy(source, path)
        files = [str(p) for p in paths.values()]
        label_args = ["python3", str(ROOT / "lib/favorite-editor-label.py"), *files]
        subprocess.run(label_args, check=True, capture_output=True, text=True)
        args = ["python3", str(ROOT / "lib/favorite-description.py"), *files]
        subprocess.run(args, check=True, capture_output=True, text=True)
        if migrate_120_limit:
            for filename in ("index.php", "main.js"):
                path = paths[filename]
                content = path.read_text(encoding="utf-8")
                content = content.replace("$newDescription) > 50", "$newDescription) > 120")
                content = content.replace("newDescription.length > 50", "newDescription.length > 120")
                content = content.replace("Description must be 50 plain-text characters", "Description must be 120 plain-text characters")
                path.write_text(content, encoding="utf-8")
            view = paths["viewUtils.php"]
            content = view.read_text(encoding="utf-8").replace('<input type="text" id="favoriteEditDescription" maxlength="50">', '<textarea id="favoriteEditDescription" maxlength="120" rows="3"></textarea>').replace('favoriteEditDescriptionHint">50 characters max.', 'favoriteEditDescriptionHint">120 characters max.')
            view.write_text(content, encoding="utf-8")
            subprocess.run(args, check=True, capture_output=True, text=True)
            assert '<input type="text" id="favoriteEditDescription" maxlength="50">' in view.read_text(encoding="utf-8")
            assert '<textarea id="favoriteEditDescription"' not in view.read_text(encoding="utf-8")
            assert '50 characters max.' in view.read_text(encoding="utf-8")
        # Check all three layers after installing or migrating the older textarea.
        assert 'strlen($newDescription) > 50 ' in paths['index.php'].read_text()
        assert 'newDescription.length > 50 ' in paths['main.js'].read_text()
        assert 'id="favoriteEditDescription" maxlength="50"' in paths['viewUtils.php'].read_text()
        # A second pass must leave supported v1.93 files unchanged.
        before = {name: path.read_text(encoding="utf-8") for name, path in paths.items()}
        subprocess.run(args, check=True, capture_output=True, text=True)
        after = {name: path.read_text(encoding="utf-8") for name, path in paths.items()}
        assert before == after
        return after


def main() -> None:
    integrated = ROOT.parent.parent / "integration" / "allscan"
    legacy = ROOT.parent.parent / "upstream" / "AllScan-main"
    modified = patch_fixture(integrated, migrate_120_limit=True)
    # Run the installed editor against a table whose ninth favorite is displayed first.
    js = modified["main.js"]
    opening = js[js.index('function openFavoriteEditor() {'):].split('nodeInput.focus();', 1)[0]
    submit = next(line for line in js.splitlines() if "('editorder').value =" in line)
    subprocess.run(["node", "-"], input="""
const fields = {};
const $ = id => fields[id] ||= {dataset:{},focus(){},select(){}};
const cellsByScreen = [9,1,2,3,4,5,6,7,8].map(n => ({
    textContent:String(2000+n), parentNode:{cells:[{textContent:String(n)}]}
}));
const document = {getElementById:$, querySelectorAll:()=>cellsByScreen};
const rnode = {dataset:{favoriteNode:'2009'}};
const favNodeCells = () => cellsByScreen;
function findSelectedFavorite(){return true;}
function toggleFavoriteDescriptionSource(){}
""" + opening + """
}
function save(newOrder) {
""" + submit + """
    return $('editorder').value;
}
openFavoriteEditor();
const initial = $('favoriteEditOrder').value;
if (+initial !== 9 || cellsByScreen[0].textContent !== '2009' ||
    save(initial) !== 'keep' || save('2') !== '2') throw Error('Unexpected favorite move');
""", text=True, check=True)
    assert 'if($amKeepOrder) $newOrder = (string)$currentOrder;' in modified["index.php"]
    # Check the hidden editor value after both legacy and v1.08 statistics.
    slots = 3 if "Keyed" in modified["index.php"] else 2
    assert "$loc, " + "NBSP, " * slots + "$editName];" in modified["favsUtils.php"]
    # Inline Description callbacks must be reachable outside the v1.09 closure.
    if "Object.assign(window, {" in modified["main.js"]:
        assert "submitFavoriteEdit, toggleFavoriteDescriptionSource," in modified["main.js"]
    # v1.14 exposes global handlers after common.js. Test the schedule and editor together.
    if (integrated / "js/common.js").is_file():
        with tempfile.TemporaryDirectory() as work:
            paths = [Path(work) / name for name in ("schedule.php", "viewUtils.php", "main.js", "main.css")]
            shutil.copy(integrated / "astapi/schedule.php", paths[0])
            for target in paths[1:]:
                target.write_text(modified[target.name], encoding="utf-8")
            command = ["python3", str(ROOT / "lib/scheduled-actions.py"), *paths]
            subprocess.run(command, check=True)
            saved = [f.read_bytes() for f in paths]
            subprocess.run(command, check=True)
            assert saved == [f.read_bytes() for f in paths]
            script = paths[2].read_text(encoding="utf-8")
            for name in ("saveSchedule", "schedCancelEdit", "toggleFavoriteDescriptionSource"):
                assert script.count("function " + name + "(") == 1
            # v1.15 passes its adjusted value to the renderer.
            key = "kt" if "function applyFavSort()" in script else "s"
            assert f"setStatCell(cells[5], {key}.ktf," in script
            subprocess.run(["node", "--check", paths[2]], check=True)
    legacy_modified = patch_fixture(legacy)
    assert 'id="favoriteEditDescription"' in modified["viewUtils.php"]
    assert '<input type="text" id="favoriteEditDescription" maxlength="50">' in modified["viewUtils.php"]
    assert '<textarea id="favoriteEditDescription"' not in modified["viewUtils.php"]
    assert 'Single-line 50-character favorite Description editor v2.10.' in modified["viewUtils.php"]
    assert '50 characters max.' in modified["viewUtils.php"]
    assert "Favorites Order field outline v1.95." in modified["main.css"]
    assert ".favEditPanel #favoriteEditOrder {border:2px solid hsl(240,40%,60%);}" in modified["main.css"]
    assert 'The callsign is added automatically. 50 characters max.' in modified["viewUtils.php"]
    assert modified["viewUtils.php"].index('id="favoriteEditLabel"') < modified["viewUtils.php"].index('class="favoriteEditHint"') < modified["viewUtils.php"].index('id="favoriteEditDescription"')
    assert 'id="favoriteEditUseDatabase" checked' in modified["viewUtils.php"]
    assert "data-fav-database-description" in modified["index.php"]
    assert "editdescdb" in modified["index.php"]
    assert "Favorite Description override cleanup v1.93." in modified["index.php"]
    assert "databaseDescription" in modified["favsUtils.php"]
    assert "descriptionOverride" in modified["favsUtils.php"]
    assert "channelDescription(channel)" in (UPSTREAM / "js/simple.js").read_text(encoding="utf-8")
    # Both editor fields must survive the migration and subsequent repair runs.
    view = modified["viewUtils.php"]
    assert view.index('id="favoriteEditOrder"') < view.index('id="favoriteEditNode"')
    assert view.count('id="favoriteEditCard" maxlength="20"') == 1
    assert "TouchGUI text must be 20" in modified["index.php"] and "TouchGUI text must be 20" in modified["main.js"]
    assert 'target="_blank" rel="noopener noreferrer"' in modified["index.php"]
    assert 'cardDescription' in modified["favsUtils.php"]
    # This five-file editor test does not patch the TouchGUI controls.
    assert "autodiscBtn" not in modified["main.js"]
    # The v1.02/v1.03 installer-generated editor includes the same field and server action.
    assert "favoriteEditDescription" in legacy_modified["viewUtils.php"]
    assert "50 characters max." in legacy_modified["viewUtils.php"]
    assert legacy_modified["viewUtils.php"].index('id="favoriteEditLabel"') < legacy_modified["viewUtils.php"].index('class="favoriteEditHint"') < legacy_modified["viewUtils.php"].index('id="favoriteEditDescription"')
    assert "Description must be 50 plain-text characters" in legacy_modified["index.php"]

    assert 'Single-line 50-character favorite Description editor v2.10.' in (ROOT / 'lib/favorite-description.py').read_text(encoding='utf-8')


    # Current installer release marker: v2.20, updated 2027-01-01T13:26:00-05:00 by KE2HNI.
    for filename in ("allscan-mods.sh", "install-allscan-n-mods.sh"):
        installer = (ROOT / filename).read_text(encoding="utf-8")
        # Check the code actually sourced by each entry point.
        installer = installer.replace('source "$MODS_DIR/lib/install-shared.sh"', (ROOT / "lib/install-shared.sh").read_text(encoding="utf-8"))
        assert "TouchGUI activity colors mod version: v2.20" in installer
        assert 'The callsign is added automatically. 50 characters max.' in installer
        assert 'favoriteEditDescriptionHint">50 characters max.' in installer
        assert 'id="favoriteEditLabel" maxlength="50"' in installer
        assert 'id="favoriteEditDescription" maxlength="50"' in installer
        # The embedded v1.01 form must agree with the shared PHP and JS validators.
        assert "newDescription.length > 50 ||" in installer
        assert "strlen($newDescription) > 50 ||" in installer
        assert 'newLabel.length > 50' in installer
        assert "apply_favorite_description_live" in installer
        assert '"$FAVORITE_DESCRIPTION_PATCH" "$stage_index" "$stage_view" "$stage_js" "$stage_favs_utils" "$stage_css"' in installer
    print("PASS: the single-line 50-character Description editor patches idempotently and leaves TouchGUI button code untouched.")
    print("PASS: database Description remains the default; override metadata flows through the shared Favorites row.")


if __name__ == "__main__":
    main()
