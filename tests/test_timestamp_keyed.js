// v3 | 2026-12-28T13:45:23-05:00 | Created by KE2HNI
// v2 | 2026-12-27T22:53:00-05:00 | Created by KE2HNI
// v1 | 2026-12-21T21:59:00-05:00 | Created by KE2HNI
// Run the installed v1.16, v1.18 or v1.19 tracker and renderer in isolation against real upstream JS.
const assert = require('node:assert/strict');
const fs = require('node:fs'), path = require('node:path'), vm = require('node:vm');
const {execFileSync} = require('node:child_process');
const source = process.argv[2];
if (!source) throw Error('Pass a clean AllScan v1.16, v1.18 or v1.19 directory');
const root = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'keyed-'));
try {
    const config = fs.readFileSync(path.join(source, 'include/common.php'), 'utf8');
    const api19 = config.includes('v1.19');
    const api18 = api19 || config.includes('v1.18');
    const files = ['include/common.php', 'js/common.js', 'js/main.js', 'js/simple.js'];
    if (api18) files.push('stats/stats.php');
    for (const file of files) {
        fs.mkdirSync(path.join(root, path.dirname(file)), {recursive:true});
        fs.copyFileSync(path.join(source, file), path.join(root, file));
    }
    const patch = path.join(__dirname, '../lib/hybrid-keyed.py');
    execFileSync('python3', [patch, root]);
    const code = fs.readFileSync(path.join(root, 'js/common.js'), 'utf8');
    const [tracker, render] = vm.runInNewContext(code + '\n[new TxTracker(), amHybridActivity]');
    function sample(node, dt, extra = {}, parrot = false) {
        const s = {node, time:1700000000 + dt, uptime:1000 + dt, timeAgo:5, keytime:259200,
            active:1, keyed:0, keyups:1, txtime:10, ...extra};
        return render(s, tracker.update(node, s), parrot);
    }
    assert.equal(sample(1, 0).ktf, '3d');
    const tx = sample(1, 150, {txtime:13});
    assert.equal(tx.ktf, '≤3m');
    assert.match(tx.title, /TX time \(upper bound\)/);
    assert.equal(tx.color, sample(2, 0, {keytime:180}).color);
    assert.equal(tx.color, tx.indexColor);
    assert.equal(sample(1, 150, {txtime:13, timeAgo:45}).ktf, '≤4m');
    assert.equal(sample(1, 151, {uptime:1, txtime:0}).ktf, '3d');
    assert.equal(sample(3, 0, {keytime:0}).ktf, '-');
    assert.equal(sample(3, 61, {keytime:0, keyups:2}).ktf, '≤2m');
    assert.equal(sample(3, 1000, {keyups:3}).ktf, '≤16m');
    assert.equal(sample(3, 1001, {keyed:1, timeAgo:181}).color, null);
    assert.equal(sample(3, 1010, {keyups:4}).ktf, '3d');
    assert.equal(sample(4, 0, {keyed:1}, true).ktf, '-');
    assert.equal(sample(5, 0, {keyed:1}).ktf, '≤5s');
    assert.equal(sample(5, 0, {keyed:1,timeAgo:61}).color, 'hsl(0,100%,18%)');
    assert.equal(sample(6, 0, {keytime:301}).indexColor, 'hsl(150,50%,15%)');
    assert.equal(sample(7, 0, {active:0}).indexColor, 'transparent');
    // Conflicting clocks must favor the absolute lastkeyup, without double-counting lag.
    if (api18) {
        const exact = sample(8, 0, {lastkeyup:'1699999975', keytime:3600});
        assert.equal(exact.ktf, '30s');
        assert.match(exact.title, /lastkeyup/);
        assert.equal(sample(8, 0, {lastkeyup:1699999975, timeAgo:15}).ktf, '40s');
        for (const lastkeyup of [0, null, 'bad', 1700001000, 1700000000000])
            assert.equal(sample(9, 0, {lastkeyup, keytime:120}).ktf, '2m');
        assert.equal(sample(10, 0, {lastkeyup:1699999975, timeAgo:181}).color, null);
        assert.equal(sample(11, 0, {lastkeyup:1699999975}, true).ktf, '-');
        assert.equal(sample(12, 0, {lastkeyup:1699999975, keytime:null}).ktf, '30s');
        assert.equal(sample(12, 150, {lastkeyup:1699999975, keyups:2}).ktf, '≤3m');
    }
    if (api19) {
        sample(99, 0);
        tracker.markGap(1700000100);
        sample(99, 0, {timeAgo:105});
        assert.equal(sample(99, 150, {keyups:3}).ktf, '3d');
        assert.equal(sample(99, 210, {keyups:4}).ktf, '≤2m');
    }
    console.log(api19 ? 'v1.19' : api18 ? 'v1.18' : 'v1.16', 'timestamps, colors, lag, reset, Parrot and sleep PASS');
} finally {
    fs.rmSync(root, {recursive:true, force:true});
}
