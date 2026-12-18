// v2 | 2026-12-17T19:17:00-05:00 | Created by KE2HNI
// AllScan Mods v1 | 2026-12-17T18:52:00-05:00 | Created by KE2HNI
// One baseline per remote node for this page. Never change the upstream stats object.
const amKeyedSamples = new Map();
function amKeyedActivity(cell, s, txAverage, range) {
    const node = String(s.node);
    const previous = amKeyedSamples.get(node);
    const raw = String(s.ktf ?? '-');
    cell.title = 'AllStarLink receiver time: ' + raw;
    const fields = [s.time, s.timeAgo, s.uptime, s.keyups];
    const [stamp, lag, uptime, count] = fields.map(Number);
    // Reject missing, inactive and stale samples. A reset needs a new baseline.
    if (s.active != 1 || !fields.every(v => /^\d+$/.test(String(v)) && Number.isSafeInteger(Number(v))) ||
        stamp < 1 || uptime < 1 || lag > 180) {
        amKeyedSamples.delete(node);
        return;
    }
    if (previous && stamp < previous.stamp) return;
    let since = null;
    if (previous && stamp - previous.stamp <= 300 &&
        uptime >= previous.uptime && count >= previous.count &&
        Math.abs((stamp - previous.stamp) - (uptime - previous.uptime)) <= 10) {
        // A repeated report cannot create a new event or move an event forward.
        if (stamp === previous.stamp && count !== previous.count) return;
        since = count > previous.count ? previous.stamp : previous.since;
    }
    amKeyedSamples.set(node, {stamp, uptime, count, since});
    if (since === null) return;
    // The event occurred after the previous report. Round the upper bound up.
    const age = stamp + lag - since;
    const [unit, scale] = age < 60 ? ['s',1] : age < 3600 ? ['m',60] :
        age < 86400 ? ['h',3600] : ['d',86400];
    const value = Math.ceil(age / scale);
    if (raw !== '-' && !(Number(s.keytime) > value * scale)) return;
    cell.textContent = '≤' + value + unit;
    // Match a native cell with the same displayed age. The v1.09 range helper is closure-local.
    const seconds = value * scale;
    if (typeof keyedColor === 'function') {
        cell.style.backgroundColor = keyedColor(cell.textContent, seconds, txAverage) || 'transparent';
    } else {
        // v1.08 and v1.09 calculate the red scale inline.
        const light = range(100 - 9 * Math.log(seconds), 5, 29);
        cell.style.backgroundColor = seconds > 600 && txAverage > 10
            ? 'transparent' : 'hsl(0,100%,' + light + '%)';
    }
    cell.title += ' | Keyup counter increased within ' + age +
        's of the latest poll. This may include linked traffic.';
}
