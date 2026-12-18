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
    render(cell, data, 0, (v, min, max) => Math.round(Math.max(0, Math.min(100,v))*(max-min)/100+min));
    if (expected.startsWith('≤')) assert.match(cell.style.backgroundColor, /^hsl\(0,100%,/);
    else assert.equal(cell.style.backgroundColor, 'native');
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
// Check the rounded display age, native suppression and exact legacy red scale.
const base = {node:2001, active:1, time:1000, uptime:1000, keyups:0, timeAgo:5, ktf:'3d', keytime:259200};
const cell = {style:{}};
const callbacks = [];
const modern = vm.runInNewContext(source + '\namKeyedActivity', {
    keyedColor: (...args) => { callbacks.push(args); return null; }
});
const later = {...base, time:1150, uptime:1150, keyups:1};
modern(cell, base, 20);
modern(cell, later, 20);
assert.deepEqual(callbacks, [['≤3m',180,20]]);
assert.equal(cell.style.backgroundColor, 'transparent');
const range = (v,a,b) => Math.round(v*(b-a)/100+a);
render(cell, base, 0, range);
render(cell, later, 0, range);
assert.equal(cell.style.backgroundColor, 'hsl(0,100%,18%)');
for (const time of [1400,1650]) render(cell, {...later,time,uptime:time}, 20, range);
assert.equal(cell.style.backgroundColor, 'transparent');
console.log('Keyed activity tests passed');
