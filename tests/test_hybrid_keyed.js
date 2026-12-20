// v1 | 2026-12-20T12:01:00-05:00 | Created by KE2HNI
// Run against a clean v1.15 tree to exercise David's actual estimate and time formats.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
if (!process.argv[2]) throw Error('Pass a clean AllScan v1.15 directory');
const common = fs.readFileSync(path.join(process.argv[2], 'js/common.js'), 'utf8');
const helper = fs.readFileSync(path.join(__dirname, '../lib/hybrid-keyed.js'), 'utf8');
const render = vm.runInNewContext(common + '\n' + helper + '\namHybridActivity');
function sample(node, offset, values = {}, avg = 0, ttd = 0) {
    const s = Object.freeze({node, time:1700000000+offset, timeAgo:5, uptime:6000+offset,
        active:1, keyed:0, keyups:0, txtime:20, keytime:259200, ...values});
    return render(s, {avg, ttd});
}
function recent(result, text, light) {
    assert.equal(result.ktf, text);
    assert.equal(result.color, 'hsl(0,100%,' + light + '%)');
    assert.equal(result.indexColor, result.color);
}
// Reported ages, direct keyed flags, zero counter and missing receiver age.
assert.equal(sample(1,0).ktf, '3d');
recent(sample(1,30,{keyups:1}), '≤35s', 24);
recent(sample(1,60,{keyups:1,keytime:12}), '12s', 24);
recent(sample(2,0,{keyed:'1',keytime:0}), '≤5s', 29);
assert.equal(sample(3,0,{keytime:'0'}).ktf, '-');
assert.equal(sample(4,0,{keytime:null}).ktf, '-');
// A TX change alone must survive an unchanged count. A delayed report cannot reset the age.
sample(5,0);
const tx = sample(5,150,{txtime:36},10,16);
recent(tx,'≤3m',18);
assert.match(tx.title,/TX time change: \+16s/);
assert.match(tx.title,/receiver: 3d/);
assert.equal(sample(5,60),tx);
assert.equal(sample(5,150,{txtime:36,timeAgo:50}).ktf, '≤4m');
assert.equal(sample(5,300,{txtime:36},5).ktf, '≤6m');
assert.equal(sample(5,330,{txtime:0},4).ktf, '3d');
// Math-only evidence is approximate. It cannot renew itself or override recent RX.
sample(6,0);
assert.equal(sample(6,30,{},25).ktf,'~2m');
assert.equal(sample(6,90,{},100).ktf,'~3m');
assert.equal(sample(6,110,{keytime:60},60).ktf,'1m');
assert.equal(sample(6,140,{keyups:1},50).ktf,'≤35s');
assert.equal(sample(6,170,{keyups:0},30).ktf,'3d');
assert.equal(sample(6,200,{uptime:2, keyups:20},40).ktf,'3d');
assert.equal(sample(6,550,{keyups:25},30).ktf,'3d');
for (const values of [{active:0},{timeAgo:181},{time:null}]) {
    const result = sample(7,0,{keyed:1,...values});
    assert.equal(result.color,null);
    assert.equal(result.indexColor,'transparent');
}
for (const [seconds, light] of [[60,24],[61,18],[180,18],[181,15],[300,15]]) {
    const r=sample(seconds,0,{keytime:seconds});
    recent(r,r.ktf,light);
}
const idle=sample(8,0,{keytime:301});
assert.equal(idle.indexColor,'hsl(150,50%,15%)');
assert.ok(idle.color);
assert.equal(sample(9,0,{keytime:86401}).color,null);
console.log('Hybrid Keyed activity, estimates, reset protection and colors PASS');
