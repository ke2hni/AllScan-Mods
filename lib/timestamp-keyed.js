// v1 | 2026-12-21T21:57:00-05:00 | Created by KE2HNI
// Extend the native tracker in report time. Cached polls cannot advance a counter.
function amTimestamp(tracker, node, s) {
    const stamp = Number(s.time), lag = Number(s.timeAgo), up = Number(s.uptime);
    const previous = tracker.tim[node], prior = tracker.last[node];
    const raw = Number(s.keytime);
    const result = {txd:0, ttd:0, last:null, age:null, live:false, source:'Unavailable'};
    if (s.active != 1 || !(stamp > 0 && up > 0) || !/^\d+$/.test(String(s.timeAgo)) ||
        lag > 180 || (previous && stamp < previous)) {
        if (!(stamp < previous)) {
            delete tracker.tim[node];
            delete tracker.last[node];
        }
        result.stale = true;
        result.source = 'Offline, stale or incomplete report';
        return result;
    }
    const dt = stamp - previous;
    const reset = !previous || up < prior.up || +s.keyups < tracker.cnt[node] || +s.txtime < tracker.tt[node];
    // Keep David's sanity limits, measured between ASL reports instead of browser callbacks.
    if (!reset && dt > 0) {
        const keys = s.keyups - tracker.cnt[node], seconds = s.txtime - tracker.tt[node];
        if (seconds <= 2 * dt && keys <= dt / 3) {
            result.txd = keys;
            result.ttd = seconds;
        }
    }
    let event = reset ? null : prior;
    const observe = (at, source, bound) => {
        if (!event || at > event.at || (at === event.at && !bound))
            event = {at, source, bound, up};
    };
    // Native receiver age is relative to now. Anchor it only once per distinct report.
    if (stamp !== previous && raw > 0 && raw < stamp && s.keyed != 1)
        observe(stamp + lag - raw, 'Receiver', false);
    if (s.keyed == 1) event = {at:stamp, source:'Keyed at report', bound:true, up};
    else if (result.txd || result.ttd) {
        // Even after sleep, the previous report is the earliest defensible event time.
        const source = result.txd ? (result.ttd ? 'TX time and keyups' : 'Keyup counter') : 'TX time';
        observe(previous, source + (dt > KEYED_GAP_MAX ? ' after polling gap' : ''), true);
    }
    tracker.tim[node] = stamp;
    tracker.cnt[node] = Number(s.keyups);
    tracker.tt[node] = Number(s.txtime);
    tracker.last[node] = event || {at:0};
    tracker.last[node].up = up;
    if (event && event.at) {
        result.last = event.at;
        result.age = Math.max(0, stamp + lag - event.at);
        result.source = event.source;
        result.bound = event.bound;
        result.live = s.keyed == 1 && lag <= KEYED_STALE_SECS;
    }
    return result;
}

// Both views share one display policy. Round upper bounds outward, including across units.
const amHybridActivity = (s, tx, parrot) => {
    const age = tx.age, valid = age !== null && !parrot;
    const recent = valid && age <= 300;
    let ktf = parrot ? '-' : secsToTimeUnits(valid ? age : Number(s.keytime) || null);
    if (valid && tx.bound) {
        const unit = KEYTIME_UNITS.find(u => age >= u.secs);
        ktf = '≤' + (unit ? Math.ceil(age / unit.secs) + unit.u : age + 's');
    }
    const light = recent ? (tx.live ? 29 : age <= 60 ? 24 : age <= 180 ? 18 : 15) :
        valid && age <= 86400 ? Math.round(15 - 10 * Math.log(age / 300) / Math.log(288)) : 0;
    const color = light ? hsl(0, 100, light) : null;
    const online = !tx.stale;
    const title = parrot ? 'Parrot echo test' : ['Node ' + s.node,
        'AllStarLink receiver: ' + secsToTimeUnits(Number(s.keytime) || null),
        'Report age: ' + secsToTimeUnits(s.timeAgo),
        'Activity: ' + ktf + ' (' + tx.source + (tx.bound ? ' (upper bound)' : '') + ')',
        'Keyup change: +' + tx.txd, 'TX time change: +' + tx.ttd + 's', 'May include linked traffic.'].join('\n');
    return {ktf, color, title, live:recent, indexColor:recent ? color : indexColor('-', null, online, s.wt == 1)};
};
