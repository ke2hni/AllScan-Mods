// v3 | 2026-12-17T22:22:00-05:00 | Created by KE2HNI
// v2 | 2026-12-17T19:17:00-05:00 | Created by KE2HNI
// AllScan Mods v1 | 2026-12-17T18:52:00-05:00 | Created by KE2HNI
// One baseline per remote node. The rolling TX average can outlast a transmission.
const amKeyedSamples = new Map();
function amKeyedActivity(cell, s, index) {
    const node = String(s.node);
    const previous = amKeyedSamples.get(node);
    const raw = String(s.ktf ?? '-');
    cell.title = 'AllStarLink receiver time: ' + raw;
    cell.textContent = raw;
    const valid = v => /^\d+$/.test(String(v)) && Number.isSafeInteger(Number(v));
    const [stamp, lag, uptime, count, tx] = [s.time, s.timeAgo, s.uptime, s.keyups, s.txtime].map(Number);
    const clear = () => { index.style.backgroundColor = cell.style.backgroundColor = 'transparent'; };
    // Missing or stale reports cannot establish live activity.
    if (s.active != 1 || ![s.time, s.timeAgo, s.uptime].every(valid) ||
        stamp < 1 || uptime < 1 || lag > 180) {
        amKeyedSamples.delete(node);
        clear();
        return;
    }
    if (previous && stamp < previous.stamp) {
        clear();
        return;
    }
    const dt = previous ? stamp - previous.stamp : Infinity;
    let since = null;
    let evidence = '';
    const keyed = s.keyed == 1;
    // A fresh keyed flag is direct evidence at the report time. Counter changes
    // only bound an event to the interval between two consistent reports.
    const sample = {stamp, uptime, count:valid(s.keyups) ? count : null, tx:valid(s.txtime) ? tx : null};
    if (previous && dt <= 300 && uptime >= previous.uptime &&
        Math.abs(dt - (uptime - previous.uptime)) <= 10) {
        const counts = sample.count !== null && previous.count !== null;
        const times = sample.tx !== null && previous.tx !== null;
        const reset = (counts && count < previous.count) || (times && tx < previous.tx);
        if (!reset && (counts || times)) {
            since = previous.since;
            evidence = previous.evidence;
            if (dt > 0 && counts && count > previous.count) {
                since = previous.stamp;
                evidence = 'Keyup counter increased';
            } else if (dt > 0 && times && tx > previous.tx && tx - previous.tx <= 2 * dt) {
                since = previous.stamp;
                evidence = 'TX time increased';
            }
        }
    }
    if (keyed) {
        since = stamp;
        evidence = 'Keyed at latest report';
    }
    amKeyedSamples.set(node, {...sample, since, evidence});

    // Use one age for both cells. Keep the original time when it is more recent.
    let age = raw !== '-' && valid(s.keytime) ? Number(s.keytime) : Infinity;
    if (since !== null) {
        const bound = stamp + lag - since;
        const [unit, scale] = bound < 60 ? ['s',1] : bound < 3600 ? ['m',60] :
            bound < 86400 ? ['h',3600] : ['d',86400];
        const value = Math.ceil(bound / scale);
        if (value * scale < age) {
            age = value * scale;
            cell.textContent = '≤' + value + unit;
        }
        cell.title += ' | ' + evidence + ' within ' + bound + 's of poll. May include linked traffic.';
    }

    // Red for five minutes, then green for an online idle node and a fading history.
    const red = light => 'hsl(0,100%,' + light + '%)';
    if (keyed || age <= 300) {
        const light = keyed ? 29 : age <= 60 ? 24 : age <= 180 ? 18 : 15;
        index.style.backgroundColor = cell.style.backgroundColor = red(light);
    } else {
        index.style.backgroundColor = s.wt == 1 ? 'hsl(150,50%,20%)' : 'hsl(150,50%,15%)';
        cell.style.backgroundColor = age > 86400 ? 'transparent' :
            red(Math.round(15 - 10 * Math.log(age / 300) / Math.log(288)));
    }
}
