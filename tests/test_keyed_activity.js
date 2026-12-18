// v3 | 2026-12-17T22:23:00-05:00 | Created by KE2HNI
// v2 | 2026-12-17T19:18:00-05:00 | Created by KE2HNI
// v1 | 2026-12-17T18:54:00-05:00 | Created by KE2HNI
// Exercise the exact browser helper without a network or an AllScan installation.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(require.resolve('../lib/keyed-activity.js'), 'utf8');
const render = vm.runInNewContext(source + '\namKeyedActivity');
function check(offset, keyups, expected, changes = {}) {
    const data = Object.freeze({node:'672000', active:'1', time:1700000000 + offset,
        timeAgo:5, uptime:6000 + offset, keyups, keytime:259200, ktf:'3d', ...changes});
    const cell = {textContent:data.ktf, style:{backgroundColor:'native'}};
    const index = {style:{}};
    render(cell, data, index);
    if (expected.startsWith('≤')) {
        assert.match(cell.style.backgroundColor, /^hsl\(0,100%,/);
        assert.equal(index.style.backgroundColor, cell.style.backgroundColor);
    }
    assert.equal(cell.textContent, expected);
    assert.ok(cell.title.includes(data.ktf));
}
// Separate nodes, unchanged reports, zero baseline, elapsed time and native precedence.
check(0, '0', '3d');
check(30, '1', '≤35s');
check(30, 90, '3d', {node:'50241'});
check(30, 1, '≤45s', {timeAgo:15});
check(5, 0, '3d');
check(60, 1, '≤2m');
check(90, 2, '4s', {ktf:'4s', keytime:4});
check(120, 3, '≤35s', {ktf:'-', keytime:null});
// Counter reset, restart, inactive, missing, stale and long-gap samples.
check(150, 0, '3d');
check(180, 5, '3d', {uptime:2});
check(210, 6, '3d', {active:'0'});
check(240, 7, '3d');
check(270, null, '3d');
check(300, 9, '3d');
check(330, 10, '3d', {timeAgo:181});
check(360, 12, '3d');
check(700, 14, '3d');
check(730, 15, '≤35s');
// Verify both cells at every threshold and after a stale or offline report.
const cell = {style:{}}, index = {style:{}};
const base = {node:518071, active:1, keyed:0, time:1000, uptime:1000, keyups:4,
    txtime:20, timeAgo:0, ktf:'5d', keytime:432000};
const red = level => 'hsl(0,100%,' + level + '%)';
const green = 'hsl(150,50%,15%)';
function pair(extra, left, right = left) {
    render(cell, Object.freeze({...base, ...extra}), index);
    assert.equal(index.style.backgroundColor, left);
    assert.equal(cell.style.backgroundColor, right);
}
for (const [keytime, light] of [[1,24],[60,24],[61,18],[180,18],[181,15],[300,15]]) {
    pair({keytime, ktf:keytime+'s'}, red(light));
}
pair({keytime:301, ktf:'5m'}, green, red(15));
pair({keytime:86400, ktf:'1d'}, green, red(5));
pair({}, green, 'transparent');
pair({active:0, keyed:1}, 'transparent');
pair({timeAgo:181, keyed:1}, 'transparent');
// TX seconds alone identify recent activity. Repeated reports cannot renew it.
pair({}, green, 'transparent');
const sample = t => ({time:t, uptime:t, txtime:25});
pair(sample(1150), red(18));
assert.equal(cell.textContent, '≤3m');
assert.match(cell.title, /TX time increased/);
pair(sample(1150), red(18));
pair(sample(1300), red(15));
pair(sample(1360), green, red(15));
assert.equal(cell.textContent, '≤6m');
pair({...sample(1370), keyed:1}, red(29));
assert.equal(cell.textContent, '≤0s');
pair(sample(1410), red(24));
pair({...sample(1420), txtime:1}, green, 'transparent');
pair({...sample(1430), txtime:500}, green, 'transparent');
console.log('Keyed activity, TX evidence and synchronized color tests passed');
