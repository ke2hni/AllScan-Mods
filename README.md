<div align="center">

# AllScan Mods

### TouchGUI activity and statistics, Rx% / LCnt sorting, and safer monitoring for AllScan

![Platform](https://img.shields.io/badge/Platform-AllStarLink%203-0b7285?style=for-the-badge)
![Debian](https://img.shields.io/badge/Debian-12%20%7C%2013-a81d33?style=for-the-badge&logo=debian&logoColor=white)
![AllScan](https://img.shields.io/badge/AllScan-v1.01%20%7C%20v1.02%20%7C%20v1.03%20%7C%20v1.04%20%7C%20v1.05%20%7C%20v1.06%20%7C%20v1.08%20%7C%20v1.09%20%7C%20v1.14%20%7C%20v1.15%20%7C%20v1.16%20%7C%20v1.18%20%7C%20v1.19%20%7C%20v1.2%20%7C%20v1.21-2f9e44?style=for-the-badge)
![Installer](https://img.shields.io/badge/Installer-Idempotent-6741d9?style=for-the-badge)

**AllScan Mods add TouchGUI activity colors and live `Rx%` / `LCnt` values, clickable sorting for those table columns on legacy releases, an independent Disconnect before Monitor option, and grouped editable schedules for AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21. Choose the Mods-only installer or the combined AllScan updater.**

<!-- v2.07 | 2026-12-20T11:58:00-05:00 | Created by KE2HNI -->
## AllScan v1.21 and Mods v2.20

<!-- v2.20 | 2027-01-01T13:26:00-05:00 | Created by KE2HNI -->
Run `sudo ./install-allscan-n-mods.sh` to upgrade AllScan and apply the Mods. If already on v1.21, use `sudo ./allscan-mods.sh`. Hard-refresh both views afterward.

The combined updater makes a timestamped `allscan.before-update-v1.2-*` recovery copy before upgrading v1.2.

Multi-node requests cover only the first 100 eligible favorites in file order. AllScan controls the polling interval and identifies itself to the stats service. Hybrid Keyed uses those results and local RX. The saved-order fix remains active.

## Mods v2.19 — Preserve favorite order

<!-- v2.19 | 2026-12-29T20:16:00-05:00 | Created by KE2HNI -->
Edit Favorite uses saved order even when the table is sorted. Leave Order unchanged to retain the current file position, or enter a new position to move a favorite. Earlier moves require manual correction.

On v2.18 run `sudo ./allscan-mods.sh` and press Ctrl+F5. To undo this upgrade restore the matching `.before-favorite-description-v2.19-*` copies of index.php and js/main.js together.

## Mods v2.18 — Keyed hover snapshots

<!-- v2.18 | 2026-12-29T10:42:00-05:00 | Created by KE2HNI -->
On AllScan v1.16, v1.18, v1.19 and v1.2, hover over Keyed in Favorites or TouchGUI for a snapshot of the latest available statistics. The popup stays fixed while the underlying display updates. Leave and re-enter to refresh it. Escape dismisses it. No extra requests. Touch taps retain their existing behavior.

Run `sudo ./allscan-mods.sh` then hard-refresh both views. To revert a v2.17 upgrade restore the matching `.before-hybrid-keyed-v2.18-*` copies of `js/common.js`, `js/main.js` and `js/simple.js` together.

## Mods v2.17 — Local Asterisk RX

<!-- v2.17 | 2026-12-29T10:07:00-05:00 | Created by KE2HNI -->
Run `sudo ./allscan-mods.sh` and hard-refresh both views. On v1.16, v1.18, v1.19 and v1.2 the most recent local link RX or remote activity drives Keyed. Local RX may be linked traffic. Received retains the last known time for the current connection through missing readings. A disconnect or decreasing connected duration resets Received. Favorites and TouchGUI keep recent RX history separately from the connection timer. They share observations via session storage and BroadcastChannel where available. No additional polling. Older releases keep their previous behavior.

To revert a v2.16 upgrade restore the matching `.before-hybrid-keyed-v2.17-*` copies of `js/common.js`, `js/main.js` and `js/simple.js` together and refresh both pages.

## Mods v2.16 — Keyed history on reset and reload

<!-- v2.16 | 2026-12-29T00:20:00-05:00 | Created by KE2HNI -->
Run `sudo ./allscan-mods.sh` and hard-refresh each view. Counter resets establish a new baseline while preserving observed activity. Favorites and TouchGUI each save up to 500 recent observations in session storage on navigation. Reloading the same view in the same tab can restore observations less than 24 hours old. No extra requests. To undo the upgrade restore the `js/common.js.before-hybrid-keyed-v2.16-*` backup.

## Mods v2.15 — Keyed history

<!-- v2.15 | 2026-12-28T23:40:00-05:00 | Created by KE2HNI -->
Run `sudo ./allscan-mods.sh` and hard-refresh Favorites and TouchGUI. On AllScan v1.16, v1.18, v1.19 and v1.2 a stale report keeps the last observed activity aging without live highlighting. The next fresh report establishes a counter baseline. History is held in each open page and resets on reload or node counter reset. To undo a v2.14 upgrade restore the timestamped `js/common.js.before-hybrid-keyed-v2.15-*` copy as `js/common.js`.

## AllScan v1.2 and Mods v2.14

<!-- v2.14 | 2026-12-28T23:07:00-05:00 | Created by KE2HNI -->
The v1.20 archive identifies itself as v1.2. Run `sudo ./install-allscan-n-mods.sh` to upgrade or `sudo ./allscan-mods.sh` on v1.2. Refresh both views with Ctrl+F5. AllScan v1.2 requests up to 500 nodes together and ignores favorites beyond 500. Hybrid Keyed uses the same response and updates the recent count and display after sleep. For rollback use the four files listed below with the v2.14 backup marker.

## AllScan v1.19 and Mods v2.13

<!-- v2.13 | 2026-12-28T13:45:23-05:00 | Created by KE2HNI -->
Both installers support v1.19. Use `sudo ./install-allscan-n-mods.sh` to upgrade an older site or `sudo ./allscan-mods.sh` on v1.19. Keep the full recovery directory printed before upgrading. Refresh Favorites and TouchGUI with Ctrl+F5. The intermediate v1.17 source was not reviewed and is excluded as an installation target.

After sleep or a network interruption, Favorites and TouchGUI ignore counter increases spanning the interruption. Each node needs a fresh baseline before counter estimates resume. Direct activity reports still work. AllScan handles retries, compressed responses and scan recovery.

Both views use the new API's valid Unix timestamp `lastkeyup` before falling back to receiver age `keytime`. Newer observed activity can still supply a ≤ bound. The tooltip identifies the source. The parser tolerates omitted status, registration and activity fields. David’s HTTPS endpoint, retry delays and registration checks remain in place. No extra polling.

Run `node tests/test_timestamp_keyed.js /path/to/clean/AllScan-v1.19` and `python3 tests/test_install_recovery.py /path/to/clean/AllScan-v1.19` for the timing, PHP parser and recovery checks. To undo just the v1.19 activity changes restore the matching `.before-hybrid-keyed-v2.13-*` files for `stats/stats.php`, `js/common.js`, `js/main.js` and `js/simple.js` to their original names. Restore all four together and refresh both views. On v1.18 the corresponding backup marker remains v2.12.

### v2.11 Favorite descriptions

<!-- v2.11 | 2026-12-21T23:54:00-05:00 | Created by KE2HNI -->
Order and Node Number share one row. Description still accepts 50 characters. A complete website such as `www.eastcoastreflector.com` opens in a separate tab. Bare domains default to HTTPS. Frequencies and ordinary text stay plain.

**TouchGUI Description** accepts 20 printable ASCII characters without double quotes. It works even with database Description enabled. Leave it blank to shorten the current Description automatically. The cyan line loses web prefixes and trailing slashes and uses an ellipsis when needed. Tap the card to control the radio. Existing favorites need no edits.

From v2.10 run `sudo ./allscan-mods.sh` and hard-refresh both pages. Save the printed backups. To undo this upgrade restore the v2.11 Manage Favorites backup first, then the matching v2.11 Description backups to their original filenames. The previous release ignores card comments. The uninstaller removes the entire AllScan installation.

### v2.10 Description changes

<!-- v2.10 | 2026-12-21T22:23:00-05:00 | Created by KE2HNI -->
Custom Favorite Descriptions now accept up to 50 printable ASCII characters on one line, including `www.eastcoastreflector.com`. Double quotes remain excluded. Clear **Use AllStarLink database Description** to enter a custom value. Favorites and TouchGUI read the same saved value. Existing overrides stay intact. Previously truncated text must be re-entered.

On an existing v2.09 installation run `sudo ./allscan-mods.sh` and press Ctrl+F5. To roll back this change, restore the matching `.before-favorite-description-v2.10-*` backups for `index.php`, `include/viewUtils.php` and `js/main.js` to their original filenames and refresh. The earlier editor cannot resave longer overrides without shortening them.

### v1.16 activity tracking

<!-- v2.09 | 2026-12-21T21:57:00-05:00 | Created by KE2HNI -->
From v1.15 use `sudo ./install-allscan-n-mods.sh` to upgrade. Save the printed recovery directory. On existing v1.16 use `sudo ./allscan-mods.sh`. Refresh both views with Ctrl+F5.

Favorites and TouchGUI use one TxTracker per page with ASL report timestamps. A counter increase gives an upper bound from the previous report, even after sleep. **≤3m** means activity occurred within three minutes. A plain time comes from receiver data. The tooltip identifies the source. Linked traffic counts. Parrot times stay hidden. Reports over 60 seconds old cannot show a live key. Offline or incomplete reports and reports over 180 seconds old receive no highlight. Both columns match for five minutes, then the number returns to green and Keyed fades. No extra polling. Reloading clears observation history.

Run `node tests/test_timestamp_keyed.js /path/to/clean/AllScan-v1.16`. To undo just this renderer, restore all three matching `.before-hybrid-keyed-v2.09-*` copies to `js/common.js`, `js/main.js` and `js/simple.js` and refresh both views.

## AllScan v1.15 and Mods v2.08

<!-- v2.08 | 2026-12-20T14:56:00-05:00 | Created by KE2HNI -->
**Local Mon** follows **Monitor** on the first row of the main dashboard. The second row keeps the Favorites buttons, optional Schedule and DTMF. The connection commands and checkboxes are unchanged. On v1.15 with Mods v2.07 run `sudo ./allscan-mods.sh` from the updated repository and refresh the dashboard.

Keep both installers and the complete `lib/` folder together. From a modded v1.14 site use `sudo ./install-allscan-n-mods.sh` and save the printed recovery directory. If v1.15 is already installed, use `sudo ./allscan-mods.sh`. Hard-refresh the dashboard and TouchGUI after installation.

David’s v1.15 JavaScript sorts all eight Favorites columns, stores sort preferences in the URL and form fields, and reorders changed statistics automatically. Polling stays in Favorite number order. Selected rows stay selected while moving. Bulk deletion preserves surviving rows and their visual order.

### Reading Keyed

Both v1.15 views use the same calculation in `js/common.js`, with separate observation histories for each open page. A refresh starts a new history. The helper makes no additional requests or node connections. Rx%, LCnt, polling, and the TouchGUI layout remain upstream.

| Display | Meaning at the latest poll |
|---|---|
| 3m | Receiver age reported by AllStarLink |
| ≤3m | The node was keyed at report time or its keyup count or TX seconds increased within the observation interval. The upper bound includes report age. |
| ~3m | David’s rolling TX estimate when direct timing is unavailable and the receiver age is missing or over ten minutes. An unchanged average cannot refresh the estimate. |
| - | No usable activity age |

Hover over Keyed for the receiver value, source, report age, rolling TX average and available counter changes. Linked traffic can count. Zero receiver time alone is treated as missing on v1.15. Reports older than 180 seconds lose their highlights. Gaps longer than five minutes, counter resets and restarts require a new baseline. A fresh keyed flag can supply a time on the first poll.

The # and Keyed cells share bright red for a keyed report, then strong red through one minute, medium red through three minutes and dark red through five minutes. After five minutes the online index turns green and Keyed fades through 24 hours. Offline reports have no highlight. For v1.08, v1.09 and v1.14 the v2.06 dashboard helper and original TouchGUI remain in use. Earlier supported releases without Keyed keep their previous behavior.

Run `node tests/test_keyed_activity.js` for legacy checks and `node tests/test_hybrid_keyed.js /path/to/clean/AllScan-v1.15` for the hybrid checks. Run `python3 tests/test_install_recovery.py /path/to/clean/AllScan-v1.15` for both installers in disposable directories. The optional previous Mods path applies only to AllScan releases supported by that previous installer.

AllScan v1.08 added Keyed before Rx% and LCnt. Version 2.00 also supports the v1.09 JavaScript changes. AllScan v1.07 remains unreviewed.

If the official updater already installed v1.09 and the previous Mods stopped, run `sudo ./allscan-mods.sh` from this repository, then press Ctrl+F5. This applies the Mods to the installed version without calling the updater.

</div>

> [!NOTE]
> This is an unofficial modification. AllScan is created by **David Gleason, NR9V**. The official upstream project is [davidgsd/AllScan](https://github.com/davidgsd/AllScan) and remains the source of truth.

## Installation

On the AllStarLink node, choose the command for your situation. The commands below clone the repository for a new checkout. If it is already cloned, run the selected installer from `/home/asl/AllScan-Mods` instead; use the Upgrade section first if you need the latest Mods.

- **Install AllScan and Mods, or update AllScan before applying Mods:**

  ```bash
  cd /home/asl && git clone https://github.com/ke2hni/AllScan-Mods.git && cd AllScan-Mods && sudo ./install-allscan-n-mods.sh
  ```

  This runs David's official installer/updater first, then checks Apache PHP SQLite support and applies the Mods. The SQLite check occurs after the updater, so an AllScan update may complete even if the later check stops before Mods are applied. Review its prompts; accept the optional OS/package upgrade or DTMF-file replacement only if you want those actions.

- **AllScan is already installed; apply Mods without running David's updater:**

  ```bash
  cd /home/asl && git clone https://github.com/ke2hni/AllScan-Mods.git && cd AllScan-Mods && sudo ./allscan-mods.sh
  ```

  For a custom AllScan directory, add `--allscan-dir PATH`; AllScan must already be installed there.

The repository includes both installers and the helper scripts for TouchGUI and Favorites editor changes. The combined installer also downloads and runs David’s official updater. After installation, open AllScan and press **Ctrl+F5** (or clear the browser cache on a phone) to reload the page, JavaScript, and CSS.

## Upgrade

To update the Mods repository on a node where it is already cloned, run this from its directory. It saves the current commit on a local backup branch, stashes local changes, and updates `main` from GitHub.

If already in the AllScan-Mods folder, use the below command

```bash
git pull --ff-only
```
If in the default folder, use the below command

```bash
cd /home/asl/AllScan-Mods && git pull --ff-only
```

If `git pull --ff-only` cannot fast-forward because the local branch has diverged, use this recovery command. It creates a local backup branch, stashes tracked and untracked changes, then resets `main` to `origin/main`:

```bash
cd /home/asl/AllScan-Mods && git fetch origin && backup="pre-update-$(date +%Y%m%d-%H%M%S)-$$" && git branch "$backup" HEAD && git stash push -u -m "Pre-update $backup" && git switch -C main origin/main
```

Then choose **one** installer:

- Apply or reapply the Mods to the currently installed AllScan version: `sudo ./allscan-mods.sh`
- Run David's official AllScan installer/updater first, then apply the Mods: `sudo ./install-allscan-n-mods.sh`

The combined installer can update AllScan itself and may prompt you to confirm that update. The Mods-only installer does not update AllScan. After either installer completes, hard-refresh the AllScan page with **Ctrl+F5**.

## Official AllScan integration (PR #37 in v1.04; PR #38 in v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)

David merged the dashboard and TouchGUI enhancements into the official [AllScan pull request #37](https://github.com/davidgsd/AllScan/pull/37). New AllScan installations containing these features **do not need the legacy PR #37 patch**.

AllScan v1.04 includes PR #37. David later merged PR #38 and released AllScan v1.05 with the TouchGUI activity, statistics, and card-layout features integrated; v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 retain those integrated features. The installers detect these upstream features and skip the legacy TouchGUI layout patch on v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21. AllScan Mods still applies its separate Favorites enhancements.

The installers verify the integrated PR #37 feature set on v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 and PR #38 on v1.05-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21; if required upstream features are missing, they stop before changing files. The independent TouchGUI activity, statistics, and card-layout patch applies on v1.02-v1.04. The Mods add the shared Favorites editor's call-sign-free label view, full Name display, and optional per-favorite Description override. The database Description remains the default; a custom value is saved with its favorite. TouchGUI uses its own optional short value or a shortened copy of the effective Description. Legacy compatibility patches remain for v1.02 and pre-integration v1.03. v1.01 remains supported for existing Mods features but has no TouchGUI. Unknown versions are refused pending review.

### Enable Scheduled Connections (AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)

Scheduled Connections is part of David's AllScan v1.06 release. The Mods-only and combined installers extend its Schedule dialog on v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 with per-node grouping, multiple timed actions for the same node, and an **Edit** control for each action. As an AllScan administrator, first open **Cfgs**, select **Scheduled Connects**, and click **Edit Cfg**. In the edit form, set **Value** to **On**, then click the **Edit Cfg** button below the selector to save. The table's **Value** column shows the saved setting; **Default Value** remains **Off**. After saving, the main page should show a **Schedule** button. If saving fails, read the **Process Form Results** message; AllScan may report that it could not update the web-server user's cron entry and provide a manual cron line. In the Schedule dialog, add a Connect, Disconnect, Monitor, or Local Monitor action for the node; add another timed action for the same node as needed. Actions appear together under one node row. Use **Edit** on a particular action to change its node, action, time, days, and options. Existing saved schedule entries are kept in their current format.

Never restore an older `.before-allscan-mods-*` backup onto a newer upstream installation: those backups may remove David's integrated features or later fixes. Use the official AllScan updater to recover current upstream files. If the earlier Mods-only TouchGUI Favorites-label experiment is still installed, restore or reinstall the matching official AllScan files first; the installer detects that state and stops without changing files.

## Features

<!-- Manage Favorites v2.01, 2026-12-13T20:46:00-05:00, KE2HNI -->
### Manage Favorites

For an existing AllScan v1.08, v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 or v1.21 installation, run `sudo ./allscan-mods.sh` from the repository and press Ctrl+F5 once. Both installers use the same helper. The new controls are for users with modification permission on the main dashboard. Older integrated versions with matching controller layouts can also use them. Legacy installers retain their original deletion workflow.

1. Open the desired Favorites file and click **Manage Favorites**. The # cells become checkboxes. Click those cells or use Tab and Space to select nodes. The node links keep their normal connection behavior.
2. Use **Select All** or **Deselect All** as needed. **Cancel** exits without saving.
3. Choose **Delete Selected (count)**. Check the filename, numbers and names before confirming. Scheduled connections remain active even when the associated favorite is removed.
4. For a single favorite, select its node number and use **Delete Favorite** normally. Both methods save in the background without reloading the page or restarting stats polling. Normal polling limits and retry intervals still apply.

One request updates the selected file under a lock. The server checks the file revision and requires an unambiguous standard label and `rpt cmd %node% ilink 3` command pair for every selected node. It removes associated custom Description comments and leaves other nodes and schedules intact. If the list has changed, refresh and reselect. If a connection fails during saving, refresh to check what was saved before trying again.

Before writing, the server verifies a private copy at `/etc/allscan/<original-filename>.before-delete-YYYYMMDD-HHMMSS-<random>.bak`. Hover over the success message for the exact path. Backups are retained until removed manually. A backup failure stops the deletion. To recover, first preserve the current file, then copy the chosen backup's contents over the same Favorites file while no one is editing it. Keep the destination permissions. Reload the dashboard. Restoring a backup also reverses later edits to that file.

### Edit Favorites from the main page

- Keeps **Add Favorite**, **Edit Favorite**, and **Delete Favorite** together.
- Places **Connect**, **Disconnect**, and **Monitor** beside the Node# field.
- Leaves **Local Mon** and **DTMF** available in their established positions.
- Keeps **Permanent**, **Disconnect before Connect**, and **Disconnect before Monitor** together on one line.
- Click a favorite's node number, then click **Edit Favorite**.
- The editor keeps David’s shared Friendly Name/Label field and favorite order field. AllScan adds the callsign for the main table; the editor omits it and allows up to 50 label characters. A compact Description field can use the AllStarLink database value or a per-favorite override; its note states the 50-character limit.
- Existing favorites prefill the shared name without the automatically added callsign and show their effective Description. The database option is checked by default, so changing only the Name does not freeze the current database Description. Uncheck it to save a custom Description; an intentionally blank override is supported. The Name guidance below its field says the callsign is added automatically and gives the 50-character maximum.
- Edit the **favorite's order number** from the same dialog; moving a favorite inserts it at that position and shifts the other favorites automatically.
- Use **Save & Close** to apply the edit or **Cancel** to leave the file unchanged.
- Click outside the dialog or press Escape to close it.
- Rejects invalid node numbers, duplicate destinations, malformed labels, and unauthorized favorites-file paths.
- Creates a timestamped backup of the selected `favorites*.ini` before every edit.
- Validates the edited INI and restores its backup automatically if validation fails.
- Rejects zero, non-numeric, and out-of-range order values; no favorite is discarded when positions conflict.

AllScan’s Location remains sourced from the AllStarLink database. Description follows the database unless that favorite has an override stored as a comment in the selected favorites.ini file; the shared ASTDB file is never changed. The Favorites Name remains separate, uses the saved call-sign-free label, and its displayed width follows the full label. TouchGUI shows the short override when available and preserves its radio controls.

### Disconnect before Monitor

- Adds a third checkbox labeled **Disconnect before Monitor**.
- When selected, clicking **Monitor** disconnects all current links before monitoring the selected node.
- Waits briefly after disconnecting before starting Monitor so the commands occur in the intended order.
- Operates independently from **Disconnect before Connect**; either option can be enabled without enabling the other.
- Applies only to the **Monitor** button and does not change **Local Mon** behavior.
- If no nodes are connected, Monitor proceeds normally without issuing an unnecessary disconnect command.

### TouchGUI remote-node activity and statistics (testing)

- Uses AllScan's existing `stats.php` endpoint. `Rx%`, `LCnt`, and activity colors come from the same response, so displaying the added values does not create extra requests.
- Mirrors the Favorites table calculations: red Tx coloring uses the rolling percentage calculated from the difference in total Tx time across consecutive responses, with the same `>5%` threshold and red gradient; Rx uses the same green percentage gradient; LCnt uses the same blue count gradient; active and WebTransceiver states retain the table's green shades.
- Polls unique public favorites one at a time in the displayed Favorites order. The existing 2-second minimum between requests and 30-second minimum refresh interval per node are retained, limiting one TouchGUI page to at most 30 statistics requests per minute. A JSON-level 429 response retries the same node after 15 seconds.
- Places the favorite number at the upper left, with the Rx% and LCnt values stacked below it without labels to save card space. Rx values include the `%` sign. All three color fields have rounded corners. The Rx% and LCnt value text and badges are slightly larger, with compact line spacing. Card labels and metadata share a constrained, centered text column. The bold green node/callsign line aligns with the top of the # badge and is centered with the lower rows, with a visible gap before the aqua description and white note/location lines. Landscape cards give the line 1.5ch of extra width shifted left; portrait uses the matching balanced offset. Titles shrink within readable limits, then wrap inside the same card when needed; metadata keeps its existing single-line fit. Card sizing rules and the favorite-number badge size remain unchanged. Each item in that left strip uses the same color and threshold as its matching Favorites-table column: `#` for Tx/active state, green for Rx%, and blue for LCnt. Stats no longer recolor the full card; existing TouchGUI selected/connection styling remains.
- Preserves the existing TouchGUI connection border and footer layout. Other status messages remain unchanged.
- Each TouchGUI card shows the existing green node/callsign line and aqua one-line description, followed by a white favorite Name. If most of the Name text substantially matches the Description or Location, the card uses Location once; when the Name fits on one line, Location appears below it as an additional white row. A repeated country suffix such as `US` when Location is `USA` is removed from the aqua Description. This reuses existing favorite fields and adds no saved field. Description and note text fit responsively and can wrap within the card. For this test, the grid's minimum card width grows by `5ch` on desktop and narrow screens; the existing minimum card height is unchanged. The aqua description line sits 2px higher and shifts left by `0.5ch` to center it within the right column. Version 1.82 lowered the white note block 2px and added a small line gap; v1.83 adds 2px more space between white lines and lowers the block another 2px. Versions 1.84 and 1.85 tested Arial and Tahoma on the white text; v1.86 restores the original inherited Verdana-based font. Version 1.87 uses a 16px line box for wrapped white text and a 1px Name-to-Location gap to make the spacing more consistent across cards. Green and aqua rows keep their existing font styling. Aqua descriptions retain their responsive sizing up to 18px and scale down to 13px. White note/location text retains its responsive sizing. The green-to-aqua gap is reduced by 3px. A small fit buffer and bounded horizontal scaling keep near-fit descriptions on one line; scaled text can paint beyond its unscaled clipping box, while longer text still wraps. The extra width flows into the right text column.
- The AllScan JavaScript keeps the matching-callsign cleanup and responsive card text fitting. Both shell installers show a standalone `v2.20` tag near the top. The connected banner shows the channel description followed by `(node# - callsign)` when a callsign is available; it keeps `(node#)` when it is not.
- TouchGUI card labels and their node/callsign metadata use responsive text sizing. Long card titles shrink no smaller than 14px on larger screens or 12px on narrow screens, then wrap within the existing card width. New editor labels are limited to 50 characters. In portrait orientation only, the node/callsign metadata may shrink to 10px to fit its single line; the existing landscape sizing remains unchanged.
- The legacy Mods TouchGUI patch applies to AllScan v1.02-v1.04. AllScan v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 include these TouchGUI features upstream; v1.01 has no TouchGUI.
- On integrated v1.03/v1.04, the installer creates timestamped backups for the TouchGUI patch. On v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21, it verifies PR #38 and keeps the upstream TouchGUI layout. On v1.15 the shared activity calculation also updates the TouchGUI badges.

### Sort Rx% and LCnt

- Click `Rx%` or `LCnt` to sort the Favorites table.
- First click sorts highest to lowest; the next click reverses the order.
- Direction arrows indicate ascending or descending order.
- Rows without live statistics remain at the bottom.
- Equal values retain their relative order.
- Existing node click/double-click actions remain attached.
- No additional AllStarLink statistics requests are made.
- Live values continue updating without automatically moving rows after every update.

## Custom AllScan directory

The default directory is `/var/www/html/allscan`.

```bash
cd /home/asl/AllScan-Mods && sudo ./allscan-mods.sh --allscan-dir /your/allscan/path
```

HamVOIP example:

```bash
cd /home/asl/AllScan-Mods && sudo ./allscan-mods.sh --allscan-dir /srv/http/allscan
```

## Safety

The installer:

- Supports AllScan v1.01 through v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21. Legacy TouchGUI activity colors are patched on v1.02-v1.04; v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 include PR #38 upstream, and v1.01 has no TouchGUI.
- Applies legacy Mods to clean v1.01-v1.03 layouts; v1.04 verifies PR #37 and applies the TouchGUI enhancement; v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 verify PR #37 and PR #38 and skip the integrated TouchGUI patch.
- Upgrades an installation containing only the earlier Rx%/LCnt sorting modification.
- Upgrades the previous combined Favorites editor/sorting package.
- Recognizes installations containing the separately tested Disconnect before Monitor patch.
- Detects when the legacy Mods and TouchGUI activity, statistics, and text layout are already applied and avoids unnecessary changes or backups.
- Stages and validates changes before touching live files, then creates timestamped backups before applying them.
- Stops if required upstream structures are missing or ambiguous.
- Runs PHP syntax validation when PHP is installed.
- Runs JavaScript syntax validation when Node.js is installed.
- At the default path, the combined installer runs David's current official installer/updater before applying Mods; it prompts before installing or updating AllScan and stops if an old v1.01 installation remains.
- The combined installer runs David's updater first, then installs `php-sqlite3` if needed, enables `pdo_sqlite` and `sqlite3` for Apache PHP, restarts Apache when required, and verifies both extensions before applying Mods.
- The Mods-only installer does not change PHP settings. It reports Apache PHP SQLite status on its standard patch path; its integrated PR #37 fast path may exit without checking or reporting SQLite. The combined installer checks SQLite support before applying Mods, including on its integrated path.
- Before updating v1.01, v1.06, v1.08 or v1.09, the combined installer makes a timestamped recovery copy such as `allscan.before-update-v1.06-YYYYMMDD-HHMMSS`. It also preserves existing backups such as `allscan.bak.1.06` and `allscan.bak.v1.06` with a timestamped suffix. Allow disk space for those copies.
- For other version updates, David's updater may preserve the previous directory and database. During the reported v1.05-to-v1.06 update these were `allscan.bak.1.05` and `/etc/allscan/allscan.db.1.05`; the Mods installer does not create these updater backups.
- The combined installer preserves the official installer filename so AllScan's self-update check works correctly.
- Preserves existing file ownership and permissions.
- Automatically restores the backed-up files if applying the Mods fails after backups are created.
- On v1.02-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21, also backs up and patches `include/favsUtils.php`, where upstream builds Favorites rows; the v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 integrated path also backs up and patches `css/main.css` for the Name column width.
- On v1.02 and v1.03, also patches `css/simple.css` so the AllScan link remains visible in TouchGUI portrait mode; v1.01 is unchanged.
- On AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21, the v1.97 mod adds grouped per-node Schedule rows and per-action editing while retaining the existing `schedule.json` format and cron runner. Version 1.98 places the form beside a bounded, independently scrolling schedule list on desktop; narrow layouts stack the list below the form. Other AllScan versions are unchanged. The shared implementation is `lib/scheduled-actions.py`, called by both installers.
- On AllScan v1.02-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21, adds the optional per-favorite Description editor to the shared main-page dialog; the database remains the default, and TouchGUI uses the card override or a compact fallback. On integrated PR #37 v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21, it also retains the single-field Favorites editor and adds its call-sign-free, 50-character label view. The independent TouchGUI activity, statistics, and text-layout enhancement applies to v1.02-v1.04; v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 include PR #38 upstream.
- The TouchGUI, Favorites editor-label, Favorites Description, and scheduled-actions helpers are included under `lib/`; keep the `lib` directory beside the installer files when running either script.
- Preserves v1.03's TouchGUI selected-favorites-file link behavior and its duplicate-favorite handling in upstream code.
- At phone widths, including portrait mode, stacks the TouchGUI status and extra-connection panels so text and controls do not overlap or overflow.
- On v1.02 and v1.03, adds a TouchGUI Disconnect before Connect toggle synchronized with the regular-page checkbox. Its selection persists across reloads and tabs in the same browser, keyed to the local node; the configured AllScan default seeds first use. v1.01 has no TouchGUI and retains the regular-page behavior.
- The Mods-only installer does not restart Asterisk, Apache, or the node. The combined installer may restart Apache if needed to activate PHP SQLite support; it does not restart Asterisk or reboot the node.

It creates matching timestamped backups:

```text
index.php.before-allscan-mods-YYYYMMDD-HHMMSS
include/viewUtils.php.before-allscan-mods-YYYYMMDD-HHMMSS
js/main.js.before-allscan-mods-YYYYMMDD-HHMMSS
css/main.css.before-allscan-mods-YYYYMMDD-HHMMSS
astapi/connect.php.before-allscan-mods-YYYYMMDD-HHMMSS
include/favsUtils.php.before-allscan-mods-YYYYMMDD-HHMMSS (v1.02 and v1.03)
css/simple.css.before-allscan-mods-YYYYMMDD-HHMMSS (v1.02 and v1.03)
js/simple.js.before-touchgui-activity-YYYYMMDD-HHMMSS (integrated v1.03 and v1.04; not created on v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 or v1.21)
index.php.before-favorite-editor-label-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
include/viewUtils.php.before-favorite-editor-label-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
js/main.js.before-favorite-editor-label-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
include/favsUtils.php.before-favorite-editor-label-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
simple/index.php.before-favorite-description-v2.19-*
js/simple.js.before-favorite-description-v2.19-*
css/simple.css.before-favorite-description-v2.19-*
index.php.before-manage-favorites-v2.11-*
index.php.before-favorite-description-v2.19-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
include/viewUtils.php.before-favorite-description-v2.19-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
js/main.js.before-favorite-description-v2.19-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
include/favsUtils.php.before-favorite-description-v2.19-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
css/main.css.before-favorite-description-v2.19-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
include/favsUtils.php.before-favorites-name-v1.90-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
css/main.css.before-favorites-name-v1.90-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
css/simple.css.before-touchgui-activity-YYYYMMDD-HHMMSS (integrated v1.03 and v1.04; not created on v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 or v1.21)
css/main.css.before-favorite-editor-label-YYYYMMDD-HHMMSS (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
astapi/schedule.php.before-scheduled-actions-v1.97-YYYYMMDD-HHMMSS (AllScan v1.06)
include/viewUtils.php.before-scheduled-actions-v1.97-YYYYMMDD-HHMMSS (AllScan v1.06)
js/main.js.before-scheduled-actions-v1.97-YYYYMMDD-HHMMSS (AllScan v1.06)
css/main.css.before-scheduled-actions-v1.97-YYYYMMDD-HHMMSS (AllScan v1.06)
astapi/schedule.php.before-scheduled-actions-v1.98-YYYYMMDD-HHMMSS (AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
include/viewUtils.php.before-scheduled-actions-v1.98-YYYYMMDD-HHMMSS (AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
js/main.js.before-scheduled-actions-v1.98-YYYYMMDD-HHMMSS (AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
css/main.css.before-scheduled-actions-v1.98-YYYYMMDD-HHMMSS (AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
simple/index.php.before-allscan-mods-YYYYMMDD-HHMMSS (v1.02 and v1.03)
js/simple.js.before-allscan-mods-YYYYMMDD-HHMMSS (v1.02 and v1.03)
```

Each successful Favorite edit separately creates:

```text
favorites.ini.before-edit-YYYYMMDD-HHMMSS
```

The actual name matches whichever `favorites*.ini` file is selected in AllScan.

## Files modified

```text
/var/www/html/allscan/index.php
/var/www/html/allscan/include/viewUtils.php
/var/www/html/allscan/js/main.js
/var/www/html/allscan/css/main.css
/var/www/html/allscan/astapi/connect.php
/var/www/html/allscan/include/favsUtils.php (v1.02 and v1.03)
/var/www/html/allscan/css/simple.css (v1.02-v1.04)
/var/www/html/allscan/simple/index.php (v1.02 and v1.03)
/var/www/html/allscan/js/simple.js (v1.02-v1.04)
/var/www/html/allscan/include/favsUtils.php (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
/var/www/html/allscan/css/main.css (integrated v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
/var/www/html/allscan/astapi/schedule.php (grouped schedule edit API, AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
/var/www/html/allscan/include/viewUtils.php (grouped schedules, AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
/var/www/html/allscan/js/main.js (grouped schedules, AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
/var/www/html/allscan/css/main.css (grouped schedules, AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)
/var/www/html/allscan/include/viewUtils.php (integrated v1.03 and v1.04)
/var/www/html/allscan/js/main.js (integrated v1.03 and v1.04)
/var/www/html/allscan/css/main.css (integrated v1.03 and v1.04)
```

The main-page statistics polling is unchanged. TouchGUI requests one unique public node at a time in Favorites order, with at least 2 seconds between requests and at least 30 seconds between requests for the same node. This limits one TouchGUI page to at most 30 statistics requests per minute; larger favorite lists take longer than 30 seconds to complete a full pass. Multiple open AllScan clients still share the ASL statistics API's per-IP limit.

`favorites*.ini` changes only when an authorized user explicitly saves an edit.

## Verification

### Favorites editor

1. Click an existing favorite's node number.
2. Click **Edit Favorite**.
3. Confirm that Node Number, Order, and the single Friendly Name/Label field appear.
4. Confirm the single shared label field omits the callsign, shows the callsign-only guidance in clear bold text, prefills existing text without an ellipsis, and contains no stray internal marker text.
5. Change the shared name (test 50 characters and a 51st), node number, and/or order, then click **Save & Close**.
6. Confirm the favorite updates at the selected order and both views remain based on the same saved label; verify long TouchGUI titles stay legible within their cards.
7. Reopen the editor and confirm the shared name remains. Add a favorite and confirm David’s default add/edit behavior is unchanged.

### Rx% / LCnt sorting

1. Wait for live values to appear.
2. Click `Rx%` and confirm the highest value moves to the top with a `▼` arrow.
3. Click it again and confirm the order reverses with a `▲` arrow.
4. Repeat with `LCnt`.
5. Click and double-click nodes to confirm the original controls still work.

### TouchGUI activity, statistics, and footer

1. Confirm card numbers follow the displayed Favorites order and appear at upper left, with the Rx% (including `%`) and LCnt values beneath them and without text labels.
2. Confirm only the left stats strip is colored by activity: `#` follows the table's red/green/clear rules, higher `Rx%` produces a brighter green, and `LCnt` follows the blue gradient. Existing TouchGUI selected/connection styling should remain.
3. Confirm red Tx state responds to changes in total Tx time across successive stats responses, even when the raw keyed field is zero.
4. Check the layout on a laptop, tablet, and phone; card labels should remain legible within the existing card widths; metadata should not overlap the #/Rx/LCnt strip.
5. Check the status footer and confirm the TouchGUI controls and local-connection border still work.

### Scheduled actions (AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21)

1. Open **Schedule** and add Connect and Disconnect actions for the same node at different times.
2. Confirm the Schedule list shows one row for that node with both timed actions grouped together. On desktop it sits to the right of the form; a long list scrolls within its own pane.
3. Edit one action and change its time or action; confirm the other action is unchanged.
4. Disable an action, edit it, and confirm it remains disabled.
5. Confirm existing schedules remain listed and their enabled state is preserved. On a narrow screen, confirm the list stacks below the form and can scroll independently.

### Disconnect before Monitor

1. Connect to a node normally.
2. Select a different favorite.
3. Check **Disconnect before Monitor**.
4. Click **Monitor**.
5. Confirm the existing connection disconnects before monitoring begins.
6. Uncheck **Disconnect before Monitor** and confirm Monitor retains its normal behavior.
7. Confirm **Local Mon** is unaffected by this checkbox.

### File check

```bash
sudo grep -F 'case "Edit Favorite":' /var/www/html/allscan/index.php && sudo grep -Ec 'function[[:space:]]+sortFavStats[[:space:]]*\(' /var/www/html/allscan/js/main.js && sudo grep -Ec 'function[[:space:]]+openFavoriteEditor[[:space:]]*\(' /var/www/html/allscan/js/main.js && sudo grep -Fc 'id="automondisc"' /var/www/html/allscan/include/viewUtils.php && sudo grep -Fc 'if($automondisc)' /var/www/html/allscan/astapi/connect.php
```

Each of the five command checks should report `1`.

## Rollback

For the v2.07 to v2.08 layout change on v1.15, restore the printed `include/viewUtils.php.before-local-mon-v2.08-*` backup to `include/viewUtils.php` and refresh. A later installer run will reapply the layout.

For a v1.15 hybrid rollback, restore the printed `js/simple.js`, `js/main.js` and `js/common.js` backups ending in `.before-hybrid-keyed-v2.07-*` to their original names in reverse order. Refresh both views. To undo earlier Mods steps, continue in reverse install order. For a full upstream rollback, use the matching pre-update directory and matching database backup. Never mix v1.14 and v1.15 JavaScript files.

For an upgrade from v2.05 or v2.04 to v2.06, restore the printed `main.js.before-keyed-v2.06-*` backup to `js/main.js` and press Ctrl+F5.

For a v2.04 to v2.05 upgrade, restore the printed `main.js.before-keyed-v2.05-*` backup to `js/main.js` and press Ctrl+F5.

For a v2.03 to v2.04 upgrade, restore the printed `main.js.before-keyed-v2.04-*` backup to `js/main.js` and press Ctrl+F5. For a full rollback restore earlier backups in reverse step order.

For v2.03, keep the backup paths printed by each installer step. Restore the changed files in reverse step order. If both Manage Favorites and Description changed `index.php`, restore the Manage Favorites backup first, then the Description backup. Use the original file names in their original directories and press Ctrl+F5. The standalone uninstaller removes AllScan itself. Use file backups to undo only the Mods.

For a v2.00 to v2.01 upgrade that only installed Manage Favorites, restore the exact `index.php.before-manage-favorites-v2.01-YYYYMMDD-HHMMSS` printed during installation to `index.php` in that same directory and press Ctrl+F5. This reverses the controls only. Recover deleted entries separately using the Favorites backup above.

Restore only files changed by that installation, using backups with its timestamp. For a legacy v1.01-v1.03 install, restore the five core files below. For v1.02 and pre-integration v1.03, also restore the four additional TouchGUI/Favorites files. Do not restore legacy backups onto a later upstream installation.

```bash
sudo cp -a /var/www/html/allscan/index.php.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/index.php && sudo cp -a /var/www/html/allscan/include/viewUtils.php.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/include/viewUtils.php && sudo cp -a /var/www/html/allscan/js/main.js.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/js/main.js && sudo cp -a /var/www/html/allscan/css/main.css.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/css/main.css && sudo cp -a /var/www/html/allscan/astapi/connect.php.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/astapi/connect.php
```

Replace the timestamp, restore all five matching files, and press **Ctrl+F5**.

For v1.02 and pre-integration v1.03, also run these commands with the same timestamp:

```bash
sudo cp -a /var/www/html/allscan/include/favsUtils.php.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/include/favsUtils.php
sudo cp -a /var/www/html/allscan/css/simple.css.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/css/simple.css
sudo cp -a /var/www/html/allscan/simple/index.php.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/simple/index.php
sudo cp -a /var/www/html/allscan/js/simple.js.before-allscan-mods-YYYYMMDD-HHMMSS /var/www/html/allscan/js/simple.js
```

For AllScan v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 schedule changes, restore the four backups printed by the installer if you need to remove the schedule enhancement. Replace `YYYYMMDD-HHMMSS` with the timestamp shown in its backup paths. Use the matching v1.97 or v1.98 suffix:

```bash
sudo cp -a /var/www/html/allscan/astapi/schedule.php.before-scheduled-actions-v1.98-YYYYMMDD-HHMMSS /var/www/html/allscan/astapi/schedule.php && sudo cp -a /var/www/html/allscan/include/viewUtils.php.before-scheduled-actions-v1.98-YYYYMMDD-HHMMSS /var/www/html/allscan/include/viewUtils.php && sudo cp -a /var/www/html/allscan/js/main.js.before-scheduled-actions-v1.98-YYYYMMDD-HHMMSS /var/www/html/allscan/js/main.js && sudo cp -a /var/www/html/allscan/css/main.css.before-scheduled-actions-v1.98-YYYYMMDD-HHMMSS /var/www/html/allscan/css/main.css
```

Do not restore these backups after an official AllScan update has replaced these files.

For integrated AllScan v1.03 or v1.04, the TouchGUI enhancement has its own JavaScript and CSS backups. v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 include PR #38, so the installer does not create or restore TouchGUI backups there. Restore the matching pair printed by the installer:

```bash
sudo cp -a /var/www/html/allscan/js/simple.js.before-touchgui-activity-YYYYMMDD-HHMMSS /var/www/html/allscan/js/simple.js && sudo cp -a /var/www/html/allscan/css/simple.css.before-touchgui-activity-YYYYMMDD-HHMMSS /var/www/html/allscan/css/simple.css
```

Only restore these backups while the same AllScan version and files are still installed. If an official AllScan update has replaced these files or integrated the feature, do not restore the older backups; that could remove upstream changes. Reinstall or update AllScan through David's official installer instead.

To reverse an individual Favorite edit, copy its matching `.before-edit-YYYYMMDD-HHMMSS` backup over the active `favorites*.ini` file.

## Official AllScan updates

David's official updater may replace locally modified files. Before an upgrade from v1.01, v1.06, v1.08 or v1.09, the combined installer prints the path of a complete timestamped recovery copy. If you need to roll back, use the version you upgraded from and replace the timestamps below with the printed backup timestamp; this moves the updated AllScan directory aside and restores the pre-update copy without deleting either directory:

```bash
sudo mv /var/www/html/allscan /var/www/html/allscan.failed-YYYYMMDD-HHMMSS && sudo cp -a /var/www/html/allscan.before-update-v1.06-YYYYMMDD-HHMMSS /var/www/html/allscan
```

After an update, press **Ctrl+F5** and check the one-field Favorites editor, its 50-character limit, sorting, Monitor-disconnect option, and TouchGUI activity colors, statistics, responsive card-title fit, and footer. Run `allscan-mods.sh` again if you separately ran David's updater and only want to reapply Mods.

The installer safely reapplies the package on reviewed AllScan v1.01-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 layouts. It recognizes PR #37 on v1.03-v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 and requires the complete PR #38 TouchGUI feature set on v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21. It applies the legacy TouchGUI layout patch on v1.02-v1.04 and skips it on v1.05, v1.06, v1.08–v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21. The combined installer checks the upstream ZIP before running the updater. Only v1.08, v1.09, v1.14–v1.16, v1.18–v1.19, v1.2 and v1.21 downloads are accepted. A temporary copy of the official updater uses that same checked ZIP. The Mods-only installer continues to work offline on supported installed versions.

## Troubleshooting

### `Run this script with sudo`

Run the complete command from the Installation section.

### `Required AllScan file not found`

Confirm AllScan is under `/var/www/html/allscan`, or use `--allscan-dir`.

### Unsupported AllScan version or layout

The installed AllScan version differs from the reviewed version. Review David's newer source before updating this package.

### Compatibility or expected-structure error

The installer stopped at an unexpected layout. Check earlier step messages and backups before retrying.

### Changes do not appear

Press **Ctrl+F5** or clear the browser cache.

### Matching label/cmd pair was not found

The selected entry is not a standard adjacent `label[]` and `cmd[] = "rpt cmd %node% ilink 3 ..."` pair, so it is intentionally left unchanged.

## Tested configuration

| Component | Tested configuration |
|:--|:--|
| Platform | AllStarLink 3 |
| Operating system | Debian 12 (Bookworm) and Debian 13 (Trixie) |
| AllScan | v1.01-v1.03 legacy patches; v1.04 PR #37 detection and TouchGUI patch; v1.05/v1.06/v1.08/v1.09/v1.14/v1.15/v1.16/v1.18/v1.19/v1.2/v1.21 PR #37 and PR #38 detection |
| Default web root | `/var/www/html/allscan` |

The Favorites editor, page layout, Save & Close workflow, validation, backups, Add/Delete controls, connection controls, Rx%/LCnt sorting, and Disconnect before Monitor behavior were browser-tested before consolidation. On `node446900` (2026-11-19), the supplied terminal output shows David’s updater completing the v1.05-to-v1.06 update and the combined installer reporting Favorites enhancements as installed or patch-ready; PR #38 TouchGUI was already integrated upstream. The supplied screenshots show the v1.97 schedule behavior working on node446900. The v1.98 side-by-side layout has not yet been node-tested.

## Release history

| Version | Changes |
|:--|:--|
| v2.20 | Support AllScan v1.21 with its native stats request limit and timing. |
| v2.19 | Preserve favorite order on edits in sorted tables. |
| v2.18 | Freeze the Keyed popup on hover while activity continues updating. |
| v2.17 | Local RX in Favorites and TouchGUI, with Received retention per connection. |
| v2.16 | Preserve Keyed observations across counter resets and same-tab reloads. |
| v2.15 | Keep the last known Keyed estimate across stale reports in Favorites and TouchGUI. |
| v2.14 | AllScan v1.2 multi-node statistics, recent counts and wake recovery. |
| v2.13 | Supports AllScan v1.19 and preserves upstream error handling and compressed stats requests. |
| v2.12 | Supports AllScan v1.18 and the new stats API in Favorites and TouchGUI. |
| v2.11 | Adds clickable dashboard websites, a compact editor and independent one-line TouchGUI descriptions. |
| v2.10 | Raises custom Favorite Descriptions to 50 characters in both installers. |
| v2.09 | Integrates v1.16 timestamp tracking and Parrot filtering in both views. |
| v2.08 | Moves Local Mon immediately after Monitor in both installation paths. |
| v2.07 | Adds v1.15 live sorting support and shared hybrid activity estimates in Favorites and TouchGUI. Preserves v1.14 before the upstream update. |
| v2.06 | Synchronizes # and Keyed colors using recent activity and TX time changes. |
| v2.05 | Matches estimated Keyed colors to the native activity scale. |
| v2.04 | Adds marked keyup estimates to Favorites using existing stats responses in both installers. |
| v2.03 | Shares installer checks, repairs missing Description JavaScript, validates Manage Favorites upgrades and speeds up selection and deletion. |
| v2.02 | Adds v1.14 compatibility for both installers, the shared JavaScript, Schedule controls and Favorites editor. Backs up v1.09 before upgrading. |
| v2.01 | Adds checkbox selection, single and bulk deletion without reloading, and verified Favorites backups to both installers. |
| v2.00 | Supports v1.09 Favorites and Schedule controls, recognizes the new TouchGUI layout and checks the upstream download before installation. |
| v1.99 | Adds AllScan v1.08 support to both installers, preserves the Keyed column and handles the refactored CSS. Adds recovery copies for upgrades from v1.06. |
| v1.98 | Moves the grouped schedule list beside the form on desktop and bounds its scrolling area; stacks the layout on narrow screens |
| v1.97 | Adds grouped, editable timed actions for nodes in AllScan v1.06 through both installers while preserving existing schedule data |
| v1.96 | Adds AllScan v1.06 compatibility checks, skips upstream PR #38 TouchGUI changes, and applies the Favorites editor label, Name width, and Description enhancements |
| v1.95 | Adds the same purple outline to the Order field as the other Favorites editor fields, without changing its size or behavior |
| v1.94 | Changes the Description editor to a single-line 20-character input and migrates the earlier v1.93 textarea |
| v1.93 | Adds per-favorite Description editing and TouchGUI data reuse, with compact fields and character-limit guidance |
| v1.92 | Keeps custom favorite labels in the Name column when the AllStarLink Description field is empty |
| v1.91 | Expands the call-sign-free Favorites editor label limit from 33 to 50 characters in both installers |
| v1.90 | Applies the Favorites Name fix through both installers, including the combined installer’s integrated v1.03-v1.06 path |
| v1.89 | Adds full Favorites Name display and auto-width handling to the Mods-only path |
| v1.88 | Recognizes AllScan v1.05, verifies PR #37 and PR #38, and skips reapplying upstream TouchGUI features |
| v1.87 | Gives wrapped white lines a 16px line box and reduces the separate Location gap to 1px for more even spacing |
| v1.86 | Removes Arial/Tahoma overrides and restores the original inherited white-text font |
| v1.85 | Tests Tahoma bold font rendering on white TouchGUI card text, with Arial fallback |
| v1.84 | Tests Arial bold font rendering on the white TouchGUI card text only |
| v1.83 | Adds another 2px between the white text lines and lowers the white text block another 2px |
| v1.82 | Balances vertical spacing between card rows: reduces the callsign-to-description gap, moves white text down, and adds a small gap between white lines |
| v1.81 | Removes the unsuccessful v1.77-v1.80 white-text rendering experiments and keeps the last accepted card spacing |
| v1.76 | Restores responsive aqua and white text sizing and adds a 2px visual gap between the white name and location lines |
| v1.75 | Sets white note/location text to a 14.3px base while retaining responsive shrinking |
| v1.74 | Caps the aqua description text size at 14.3px for testing |
| v1.73 | Lets card text descenders paint beyond the clipping card edge and restores the white note’s original line height |
| v1.72 | Always checks for missing incremental TouchGUI patches, even when the main feature set is already installed |
| v1.71 | Applies descender clearance to both aqua descriptions and white note/location rows |
| v1.70 | Adds aqua description line-height clearance for descenders without increasing card height |
| v1.69 | Collapses equivalent `US` and `USA` favorite-name and Location rows to one white row |
| v1.68 | Fixes v1.67 card-helper detection so existing TouchGUI installs can upgrade safely |
| v1.67 | Recognizes US/USA suffixes despite punctuation or surrounding Location text |
| v1.66 | Removes repeated words shared by the aqua description and white location row, including HUB and US/USA |
| v1.65 | Avoids duplicated Name/Location text, removes repeated US/USA suffixes, centers the white row, and clears aqua descenders |
| v1.64 | Uses a conservative similarity check to catch partial Name/Description overlap while retaining distinct user notes |
| v1.63 | Uses Location when Name repeats the ASTDB description and shows Location beneath a one-line Name |
| v1.62 | Prevents clipping of descenders in the white note row |
| v1.61 | Shifts aqua descriptions left by 0.5ch and raises white notes another 2px |
| v1.60 | Prevents scaled aqua descriptions from clipping and raises white card notes |
| v1.59 | Fixes the installer migration for v1.57 TouchGUI wrapping code and upgrades v1.58 safely |
| v1.58 | Moves white notes toward the bottom of each card and keeps near-fit aqua descriptions on one line |
| v1.57 | Removes the extra aqua font shrink, keeps measured-fit descriptions on one line, and preserves the note gap |
| v1.56 | Adds a small width buffer to keep near-fit aqua descriptions on one line and adds separation before white notes |
| v1.55 | Centers the portrait node/callsign line and sizes aqua descriptions from 13px to 18px based on rendered width |
| v1.54 | Reduces the aqua description text from 14px to 13px while preserving responsive fitting |
| v1.53 | Moves the aqua row up 2px and fits each text row against the full available width before wrapping |
| v1.52 | Adds aqua one-line descriptions and white favorite notes/location to TouchGUI cards, and widens the test cards by 5ch |
| v1.51 | Adds the callsign after the node number in the TouchGUI connected banner when one is available |
| v1.50 | Reduces the landscape shift to 0.75ch while retaining 1.5ch of extra width, moving the bold line right without changing portrait |
| v1.49 | Shifts the bold node/callsign line left and gives it more width in landscape only; portrait is unchanged |
| v1.48 | Makes only the green node/callsign line bold |
| v1.47 | Aligns the green node/callsign line with the top of the # badge and adds spacing before the white description |
| v1.46 | Shows the green node/callsign line above the white description on each TouchGUI card |
| v1.45 | Sets readable title-size floors of 14px on larger screens and 12px on narrow screens before wrapping long titles |
| v1.44 | Removes per-card grid expansion and lets long titles wrap within their normal card width |
| v1.43 | Tried giving long TouchGUI titles extra grid width; that made cards uneven and oversized |
| v1.42 | Makes the callsign guidance 10px in the Edit Favorite heading color and raises the field labels one size to 12px |
| v1.41 | Matches the callsign guidance to the neighboring 11px form labels, with regular weight and higher contrast |
| v1.40 | Returns the callsign guidance to the form’s normal 12px font and weight, with higher contrast |
| v1.39 | Removes the redundant length phrase and makes the callsign guidance larger, bold, and clearer |
| v1.38 | Hides the Favorites editor patch marker from the dialog and safely upgrades the v1.37 marker in place |
| v1.37 | Shows the shared label without the automatic callsign in the editor, limits it to 33 characters, and fits TouchGUI titles on one line without an ellipsis |
| v1.36 | Restores David’s stock single-field Favorites editor; keeps TouchGUI statistics, color mapping, responsive text sizing, and the confirmed portrait clipping fix |
| v1.35 | Allows portrait metadata glyphs to paint past their own text box while keeping the card boundary clipped |
| v1.34 | Removes the portrait-only max-width cap so the extra 1.5ch line width can take effect; the final glyph remained clipped |
| v1.33 | Adds portrait-only width compensation so shifting the node/callsign line left does not reduce space at its right edge; CSS max-width still capped the expansion |
| v1.32 | Makes the portrait node/callsign line measurable so the existing fit routine can prevent clipping |
| v1.31 | Shifts the node/callsign line left by 1.5ch in portrait mode only |
| v1.30 | Added a portrait-only horizontal fitting margin; landscape fit is unchanged |
| v1.29 | Portrait-only node/callsign fitting; moved the 33-character reminder below its field and bolded the editor field titles |
| v1.28 | Desktop and landscape layout looked good; phone portrait showed node/callsign clipping, addressed in v1.29 |
| v1.27 | User confirmed install succeeded; node/callsign metadata still looked smaller than upstream 14px |
| v1.26 | User test found the v1.25 metadata helper did not match the migration pattern; installer stopped safely without changes |
| v1.25 | Tighter TouchGUI card column spacing and smaller Favorites editor guidance; user reported node/callsign metadata became too small |
| v1.24 | User visual review approved the card text sizing; reported card-column gap and editor-help sizing issues |
| v1.23 | Superseded before node testing; not installed |
| v1.22 | Previous dual-label experiment; removed in v1.36 to restore the v1.04 single-field editor |
| v1.21 | Regression tests and simulated v1.20-to-v1.21 migration/idempotence passed; `pi4test` pending |
| v1.20 | Local regression tests and simulated v1.04 install/idempotence passed; `pi4test` testing pending |
| v1.19 | Installed on `pi4test`; editor still showed `&hellip;`, prompting the v1.20 fix |
| TouchGUI v1.18 | Workspace regression tests passed; test-node testing pending |
| TouchGUI v1.17 | Workspace regression tests passed; test-node testing pending |
| TouchGUI v1.16 | Workspace regression tests passed; test-node testing pending |
| TouchGUI v1.15 | Workspace regression tests passed; test-node testing pending |
| TouchGUI v1.14 | User confirmed the value-only cards worked after AllStar stats requests recovered |
| TouchGUI v1.13 | Workspace regression tests passed; test-node testing pending |
| TouchGUI v1.12 | Installed and visually checked on `pi4test`; matched main-screen activity behavior reported by user |
| TouchGUI v1.11 | Upgrade test: `node446900`; fresh install: `pi4test`; other test-node installs pending |

## Design principles

- Preserve David's official AllScan application and attribution.
- Make the smallest practical local changes.
- Never guess when upstream code is unexpected.
- Validate and back up before modifying live files.
- Keep installation repeatable and rollback transparent.
- Add no services, background processes, or statistics requests.

## Author

**KE2HNI**

AllScan is a separate open-source project created by **David Gleason, NR9V**. This package is not an official AllScan release and is not affiliated with or endorsed by the AllScan author.

## License

This project is licensed under GPL-3.0-only. See [LICENSE](LICENSE).

AllScan is a separate GPL-3.0-licensed project created by David Gleason, NR9V. This repository contains unofficial modifications and is not affiliated with or endorsed by the AllScan author.

<div align="center">

**KE2HNI · AllScan Mods**

</div>

<img width="1600" height="900" alt="Screenshot 2026-12-20 151110" src="https://github.com/user-attachments/assets/147a204b-0bfc-4c19-911d-c54aed6f4f6d" />
<img width="1600" height="900" alt="Screenshot 2026-12-20 151117" src="https://github.com/user-attachments/assets/e3e1dc3d-469a-4b79-9375-8696c8659c43" />
<img width="1600" height="900" alt="Screenshot 2026-12-20 151132" src="https://github.com/user-attachments/assets/84a7d9ea-796d-4fc4-8a40-aefa877fc9fb" />
<img width="1600" height="900" alt="Screenshot 2026-12-20 152258" src="https://github.com/user-attachments/assets/d30ebab0-9d6c-454d-aa60-cc3775d33ba7" />
<img width="1600" height="900" alt="Screenshot 2026-12-20 152508" src="https://github.com/user-attachments/assets/ed6ed5ab-820e-494c-afd7-0ea4deb74a21" />
