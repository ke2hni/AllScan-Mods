// v1 | 2026-12-20T11:58:00-05:00 | Created by KE2HNI
// One calculation shared by AllScan v1.15 dashboard and TouchGUI. No extra polling.
const amHybridActivity = (() => {
    const samples = new Map();
    const number = v => /^\d+$/.test(String(v)) && Number.isSafeInteger(Number(v)) ? Number(v) : null;
    const red = light => hsl(0, 100, light);
    // Round up observed bounds so a 61-second interval cannot be shown as ≤1m.
    function boundText(age) {
        for (const unit of KEYTIME_UNITS) {
            if (age >= unit.secs) return '≤' + Math.ceil(age / unit.secs) + unit.u;
        }
        return '≤' + age + 's';
    }
    return function activity(s, tx) {
        const id = String(s.node);
        const prev = samples.get(id);
        const stamp = number(s.time), lag = number(s.timeAgo), uptime = number(s.uptime);
        const count = number(s.keyups), total = number(s.txtime);
        const avg = Math.min(100, number(tx.avg) || 0);
        const reported = number(s.keytime) || null; // v1.15 treats zero as unavailable.
        const raw = secsToTimeUnits(reported);
        const info = ['Node ' + id, 'AllStarLink receiver: ' + raw, 'Report age: ' + secsToTimeUnits(lag)];
        const inactive = {ktf:raw, indexColor:'transparent', color:null, live:false};
        if (s.active != 1 || !stamp || lag === null || lag > 180 || !uptime) {
            samples.delete(id);
            return {...inactive, title:info.concat('Offline, stale or incomplete report').join('\n')};
        }
        if (prev && stamp <= prev.stamp) {
            // Ignore late replies. Cached data may get older but cannot create another event.
            if (stamp < prev.stamp || lag <= prev.lag) return prev.result;
        }
        const dt = prev ? stamp - prev.stamp : 0;
        const diff = (a,b) => a === null || b == null ? null : a - b;
        const keys = diff(count, prev?.count), seconds = diff(total, prev?.total);
        const continuous = prev && dt <= 300 && uptime >= prev.uptime &&
            Math.abs(uptime - prev.uptime - dt) <= 10 && keys >= 0 && seconds >= 0;
        const live = s.keyed == 1;
        let since = continuous ? prev.since : null;
        let source = continuous ? prev.source : '';
        let estimate = continuous ? prev.estimate : null;
        // Use raw counter deltas even when the rolling TxTracker starts at zero.
        const moreKeys = continuous && dt > 0 && keys > 0;
        const moreTx = continuous && dt > 0 && seconds > 0 && seconds <= 2 * dt;
        if (live || moreKeys || moreTx) {
            since = live ? stamp : prev.stamp;
            source = live ? 'Keyed at report' : moreKeys && moreTx ? 'TX time and keyups' :
                moreKeys ? 'Keyup counter' : 'TX time';
            estimate = null;
        }
        // Use David's formula only without observed timing. Anchor once, then let it age.
        // A restart, counter reset or polling gap requires a clean baseline.
        if (continuous && dt > 0 && since === null && estimate === null &&
            avg > 0 && (!reported || reported > KEYTIME_MAX) && !tx.ttd &&
            (seconds === null || seconds === 0)) {
            const guess = adjustKeytime(s, tx).keytime;
            if (guess > 0) estimate = stamp - guess;
        }
        let age = reported ?? Infinity;
        let ktf = raw, reason = reported ? 'Receiver' : 'Unavailable';
        if (since !== null && (live || stamp + lag - since < age)) {
            age = stamp + lag - since;
            ktf = boundText(age);
            reason = source + ' (upper bound)';
        } else if (since === null && estimate !== null && avg > 0 &&
                   (!reported || reported > KEYTIME_MAX) && stamp + lag - estimate < age) {
            age = stamp + lag - estimate;
            ktf = '~' + secsToTimeUnits(age);
            reason = 'Rolling TX estimate';
        }
        // Match the v2.06 scale. Use one age for both cells in either view.
        const recent = live || age <= 300;
        const color = recent ? red(live ? 29 : age <= 60 ? 24 : age <= 180 ? 18 : 15) :
            age > 86400 ? null : red(Math.round(15 - 10 * Math.log(age / 300) / Math.log(288)));
        const index = recent ? color : indexColor(0, true, s.wt == 1);
        info.push('Activity: ' + ktf + ' (' + reason + ')', 'Rolling TX: ' + avg + '%');
        if (continuous && dt > 0) {
            if (keys !== null) info.push('Keyup change: +' + keys);
            if (seconds !== null) info.push('TX time change: +' + seconds + 's');
        }
        info.push('May include linked traffic.');
        const result = {ktf, color, indexColor:index, live, title:info.join('\n')};
        samples.set(id, {stamp, lag, uptime, count, total, since, source, estimate, result});
        return result;
    };
})();
