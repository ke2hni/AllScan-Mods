// v3 | 2026-12-29T00:20:00-05:00 | Created by KE2HNI
// v2 | 2026-12-28T23:40:00-05:00 | Created by KE2HNI
// v1 | 2026-12-21T21:57:00-05:00 | Created by KE2HNI
// Extend the native tracker in report time. Cached polls cannot advance a counter.
// Save only observed times on navigation, never counter baselines. The cache
// is scoped to this tab and view, and unavailable storage is harmless.
function amSession(tracker) {
    tracker.restored = Object.create(null);
    if (typeof window === 'undefined') return;
    const key = 'allscan.keyed.v216:' + location.pathname;
    try {
        const rows = JSON.parse(sessionStorage.getItem(key) || '[]');
        for (const [id, at, bound] of rows) {
            if (/^\d+$/.test(id) && Number.isSafeInteger(at) && at > 0)
                tracker.restored[id] = {at, bound:!!bound, source:'Previous observation'};
        }
    } catch {}
    window.addEventListener('pagehide', () => {
        const rows = [];
        for (const [id, item] of Object.entries({...tracker.restored, ...tracker.last})) {
            if (item.at && (!item.seen || item.seen - item.at < 86400))
                rows.push([id, item.at, !!item.bound]);
        }
        try { sessionStorage.setItem(key, JSON.stringify(rows.slice(-500))); } catch {}
    });
}

function amTimestamp(tracker, node, s) {
    const stamp = Number(s.time), lag = Number(s.timeAgo), up = Number(s.uptime);
    if (!tracker.restored) amSession(tracker);
    const previous = tracker.tim[node];
    const saved = tracker.restored[node];
    if (saved && stamp > 0 && Number.isFinite(lag)) {
        const age = stamp + lag - saved.at;
        if (age >= 0 && age < 86400)
            tracker.last[node] = {...saved, seen:stamp + lag, stamp, raw:Number(s.keytime)};
        delete tracker.restored[node];
    }
    const prior = tracker.last[node];
    const raw = Number(s.keytime);
    const result = {txd:0, ttd:0, last:null, age:null, live:false, source:'Unavailable'};
    if (s.active != 1 || !(stamp > 0 && up > 0) || !/^\d+$/.test(String(s.timeAgo)) ||
        lag > 180 || (previous && stamp < previous)) {
        // Age the last observation without trusting stale counters or creating a keyup.
        // A late packet must not invalidate a newer counter baseline.
        result.stale = true;
        result.source = 'Offline, stale or incomplete report';
        if (prior) {
            if (!(stamp < previous)) prior.gap = true;
            if (prior.at) {
                const now = stamp > 0 && Number.isFinite(lag) && lag >= 0 ?
                    Math.max(stamp + lag, prior.seen) : Math.max(Date.now() / 1000, prior.seen);
                prior.seen = Math.floor(now);
                result.age = Math.max(0, prior.seen - prior.at);
                result.last = prior.at;
                result.bound = prior.bound;
                result.source = prior.source + ' (last known, stale report)';
            }
        }
        return result;
    }
    const dt = stamp - previous;
    const count = Number(s.keyups), total = Number(s.txtime);
    const counters = s.keyups != null && s.txtime != null && Number.isFinite(count) && Number.isFinite(total);
    const reset = !previous || !counters || up < prior.up ||
        count < tracker.cnt[node] || total < tracker.tt[node];
    // Keep David's sanity limits, measured between ASL reports instead of browser callbacks.
    if (!reset && dt > 0) {
        // Rebaseline after an interruption before using any new deltas.
        const keys = s.keyups - tracker.cnt[node], seconds = s.txtime - tracker.tt[node];
        if (!prior.gap && seconds <= 2 * dt && keys <= dt / 3) {
            result.txd = keys;
            result.ttd = seconds;
        }
    }
    // A counter rollback invalidates deltas, never the time we already observed.
    let event = prior;
    const observe = (at, source, bound) => {
        if (!event || at > event.at || (at === event.at && !bound))
            event = {at, source, bound, up};
    };
    // Native receiver age is relative to now. Anchor it only once per distinct report.
    if (stamp !== previous && raw > 0 && raw < stamp && s.keyed != 1)
        observe(stamp + lag - raw, 'Receiver', false);
    if (s.keyed == 1) observe(stamp, 'Keyed at report', true);
    else if (result.txd || result.ttd) {
        // Even after sleep, the previous report is the earliest defensible event time.
        const source = result.txd ? (result.ttd ? 'TX time and keyups' : 'Keyup counter') : 'TX time';
        observe(previous, source + (dt > KEYED_GAP_MAX ? ' after polling gap' : ''), true);
    }
    tracker.tim[node] = stamp;
    tracker.cnt[node] = counters ? count : NaN;
    tracker.tt[node] = counters ? total : NaN;
    tracker.last[node] = event || {at:0};
    tracker.last[node].gap = !!(prior && prior.gap && dt === 0 && !reset);
    tracker.last[node].seen = Math.max(stamp + lag, prior ? prior.seen : 0);
    tracker.last[node].up = up;
    if (event && event.at) {
        result.last = event.at;
        result.age = Math.max(0, tracker.last[node].seen - event.at);
        result.source = event.source;
        result.bound = event.bound;
        result.live = s.keyed == 1 && lag <= KEYED_STALE_SECS;
    }
    return result;
}

// Both views share one display policy. Round upper bounds outward, including across units.
const amHybridActivity = (s, tx, parrot) => {
    const age = tx.age, valid = age !== null && !parrot;
    const recent = !tx.stale && valid && age <= 300;
    let ktf = parrot ? '-' : secsToTimeUnits(valid ? age : Number(s.keytime) || null);
    if (valid && tx.bound) {
        const unit = KEYTIME_UNITS.find(u => age >= u.secs);
        ktf = '≤' + (unit ? Math.ceil(age / unit.secs) + unit.u : age + 's');
    }
    const light = tx.stale ? 0 : recent ? (tx.live ? 29 : age <= 60 ? 24 : age <= 180 ? 18 : 15) :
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
