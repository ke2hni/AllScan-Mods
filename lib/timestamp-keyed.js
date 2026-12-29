// v5 | 2026-12-29T10:42:00-05:00 | Created by KE2HNI
// v4 | 2026-12-29T10:07:00-05:00 | Created by KE2HNI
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

// Local evidence is separate from the remote counter baseline. Keep it across
// view changes, but never restore a Received timer from another connection.
const amLocal = new Map(), amReports = new Map(), amLinks = new Map();
const amNow = () => Math.floor(Date.now() / 1000);
function amSeconds(value) {
    const m = /^(\d{1,6}):([0-5]\d):([0-5]\d)$/.exec(value);
    return m ? +m[1]*3600 + +m[2]*60 + +m[3] : null;
}
function amClock(age) {
    return [Math.floor(age/3600), Math.floor(age/60)%60, age%60]
        .map(n => String(n).padStart(2,'0')).join(':');
}
let amScope, amBus, amPaint;
function amShare(local, paint) {
    amPaint = paint;
    const key = 'allscan.rx.' + location.pathname.replace(/\/(simple\/)?(index\.php)?$/, '/') + ':' + local;
    if (amScope === key) return;
    if (amBus) amBus.close();
    amScope = key;
    amLocal.clear();
    amLinks.clear();
    const accept = ([id, at]) => {
        if (!/^\d{4,8}$/.test(id) || !Number.isSafeInteger(at) || at > amNow() ||
            at <= amNow()-86400 || at <= (amLocal.get(id) || 0)) return;
        amLocal.set(id, at);
        amPaint(id);
    };
    try {
        for (const row of JSON.parse(sessionStorage.getItem(key) || '[]')) accept(row);
    } catch {}
    // Same-origin tabs exchange observations, never authentication or connection state.
    try {
        amBus = new BroadcastChannel(key);
        amBus.onmessage = ({data}) => {
            if (data === 'sync') amBus.postMessage([...amLocal].slice(-500));
            else if (Array.isArray(data)) data.filter(Array.isArray).forEach(accept);
        };
        amBus.postMessage('sync');
    } catch { amBus = null; }
    window.addEventListener('pagehide', () => {
        if (key !== amScope) return;
        try { sessionStorage.setItem(key, JSON.stringify([...amLocal].slice(-500))); } catch {}
    }, {once:true});
}

// The nodes event supplies identity. Each following nodetimes event uses the
// same order until the next nodes event. Ignore obsolete trailing time rows.
function amBindRx(stream, local, paint) {
    amShare(String(local), paint);
    let rows = [];
    stream.addEventListener('nodes', e => {
        const group = JSON.parse(e.data)[local];
        if (!group) return;
        rows = Object.entries(group.remote_nodes || {}).filter(([,r]) =>
            /^\d{4,8}$/.test(r.node) && r.info !== 'NO CONNECTION' && String(r.node) !== String(local));
        const present = new Set(rows.map(([,r]) => String(r.node)));
        for (const id of amLinks.keys()) if (!present.has(id)) amLinks.delete(id);
    });
    stream.addEventListener('nodetimes', e => {
        const times = JSON.parse(e.data)[local]?.remote_nodes;
        if (!times) return;
        const now = amNow();
        for (const [i, row] of rows) {
            const t = times[i], id = String(row.node);
            if (!t) continue;
            const elapsed = amSeconds(t.elapsed);
            let link = amLinks.get(id);
            if (!link || (elapsed !== null && elapsed < link.elapsed)) link = {};
            if (elapsed !== null) link.elapsed = elapsed;
            const age = row.keyed === 'yes' ? 0 : amSeconds(t.last_keyed);
            if (age !== null) {
                const at = now - age;
                // Suppress one-second rounding jitter on a running timer.
                if (!link.at || at > link.at + 1 || age === 0) link.at = at;
                if (link.at > (amLocal.get(id) || 0)) {
                    amLocal.set(id, link.at);
                    if (amBus) amBus.postMessage([[id, link.at]]);
                }
            }
            amLinks.set(id, link);
            if (link.at) t.last_keyed = amClock(Math.max(0, now-link.at));
            if (amLocal.has(id) && link.painted !== now) {
                link.painted = now;
                paint(id);
            }
        }
        // Main's original listener consumes the corrected per-row values.
        amTimes.set(e, times);
    });
}
const amTimes = new WeakMap();
function amLocalDisplay(id, parrot) {
    const report = amReports.get(id);
    const at = amLocal.get(id);
    if (!at || parrot || at < (report?.tx.last || 0)) return null;
    const s = report ? {...report.s, timeAgo: +report.s.timeAgo + amNow()-report.when} : {node:id};
    return amHybridActivity(s, report?.tx || {age:null, txd:0, ttd:0}, false, true);
}

// Both views share one display policy. Round upper bounds outward, including across units.
const amHybridActivity = (s, tx, parrot, repaint=false) => {
    const id = String(s.node), localAt = amLocal.get(id);
    if (!repaint && amScope) amReports.set(id, {s, tx, when:amNow()});
    const localAge = localAt ? Math.max(0, amNow()-localAt) : null;
    // Prefer a newer link observation over an older remote timestamp or bound.
    if (localAt && localAt >= (tx.last || tx.at || 0))
        tx = {...tx, age:localAge, bound:false, stale:false, live:localAge===0, source:'Local Asterisk RX'};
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
        ...(localAt ? ['Local Asterisk RX: ' + amClock(localAge)] : []),
        'Report age: ' + secsToTimeUnits(s.timeAgo),
        'Activity: ' + ktf + ' (' + tx.source + (tx.bound ? ' (upper bound)' : '') + ')',
        'Keyup change: +' + tx.txd, 'TX time change: +' + tx.ttd + 's', 'May include linked traffic.'].join('\n');
    // Age the latest sample only on entry. No new poll or tracker update.
    const when = amNow();
    const snapshot = () => {
        const elapsed = Math.max(0, amNow() - when);
        if (!elapsed || parrot) return title;
        const current = {...s, timeAgo:s.timeAgo == null ? null : Number(s.timeAgo)+elapsed};
        return amHybridActivity(current, {...tx, age:valid ? age+elapsed : null}, parrot, true).title;
    };
    return {ktf, color, title, snapshot, live:recent, indexColor:recent ? color : indexColor('-', null, online, s.wt == 1)};
};

// One immutable, non-interactive popup for either view. Keep live data on
// the cell, separate from the text the user is currently reading.
const amCells = new WeakMap();
let amHover = null;
function amKeyedCell(cell, kt) {
    const previous = amCells.get(cell);
    if (!previous) {
        cell.addEventListener('pointerenter', amShowKeyed);
        cell.addEventListener('pointerleave', amLeaveKeyed);
        cell.addEventListener('pointercancel', amLeaveKeyed);
    }
    amCells.set(cell, kt);
    if (cell.textContent !== kt.ktf) cell.textContent = kt.ktf;
    if (!previous || previous.color !== kt.color)
        cell.style.backgroundColor = kt.color || (cell.tagName === 'TD' ? 'transparent' : '');
    if (amHover?.cell !== cell && previous?.title !== kt.title)
        cell.setAttribute('aria-label', kt.title);
}

function amLeaveKeyed(event) {
    if (event.currentTarget === amHover?.cell) amHideKeyed();
}
function amHideKeyed() {
    if (!amHover) return;
    const {cell, tip, observer, cleanup} = amHover;
    amHover = null;
    cleanup.abort();
    observer.disconnect();
    tip.remove();
    cell.setAttribute('aria-label', amCells.get(cell).title);
}
function amShowKeyed(event) {
    if (event.pointerType === 'touch') return;
    const cell = event.currentTarget;
    if (amHover?.cell === cell) return;
    amHideKeyed();
    const tip = document.createElement('div');
    tip.id = 'amKeyedSnapshot';
    tip.setAttribute('role', 'tooltip');
    tip.textContent = amCells.get(cell).snapshot();
    tip.style.cssText = 'position:fixed;z-index:2147483647;pointer-events:none;white-space:pre-wrap;' +
        'font:12px/1.35 Arial,sans-serif;color:#fff;background:#202020;border:1px solid #ccc;' +
        'padding:4px 6px;text-align:left;max-width:calc(100vw - 32px);overflow-wrap:anywhere';
    document.body.appendChild(tip);
    const x = event.clientX, y = event.clientY;
    tip.style.left = Math.max(4, Math.min(x+12, innerWidth-tip.offsetWidth-6)) + 'px';
    tip.style.top = Math.max(4, y+20+tip.offsetHeight < innerHeight ? y+18 : y-tip.offsetHeight-8) + 'px';
    // Sorting or rebuilding cards may remove the hovered node without a leave event.
    const observer = new MutationObserver(() => {
        if (!cell.isConnected || !cell.matches(':hover')) amHideKeyed();
    });
    observer.observe(cell.closest('tbody, #channelsGrid') || cell.parentNode, {childList:true});
    const cleanup = new AbortController();
    amHover = {cell, tip, observer, cleanup};
    const options = {signal:cleanup.signal, capture:true};
    for (const type of ['blur','pagehide','resize','scroll'])
        window.addEventListener(type, amHideKeyed, options);
    window.addEventListener('keydown', e => {
        if (e.key === 'Escape') amHideKeyed();
    }, options);
}
