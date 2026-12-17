// v2.03 | 2026-12-17T11:27:00-05:00 | Created by KE2HNI
// AllScan Mods v2.01 | 2026-12-13T20:46:00-05:00 | Created by KE2HNI
// Keep the dashboard, event stream and statistics timers running during deletion.
(() => {
    'use strict';
    const form = document.getElementById('nodeForm');
    const table = document.getElementById('favs');
    const single = form?.querySelector('input[value="Delete Favorite"]');
    const file = form?.querySelector('[name="favsfile"]')?.value;
    const node = document.getElementById('node');
    const panel = document.getElementById('amPanel');
    if (!single || !file || !node || !panel || !table) return;
    const rows = () => Array.from(table.querySelectorAll('tbody tr')).filter(r => r.cells.length >= 3);
    const id = r => r.cells[1].textContent.trim();
    const name = r => r.cells[2].textContent.trim();
    const chosen = new Set();
    const controls = panel.querySelector('div');
    const [all, none, remove, cancel] = controls.querySelectorAll('input');
    const status = panel.querySelector('output');
    let busy = false;
    const manage = document.createElement('input');
    manage.type = 'button';
    manage.value = 'Manage Favorites';
    manage.className = 'small';
    single.after(' ', manage);
    single.type = 'button';
    single.removeAttribute('onclick');
    // Single clicks only affect one checkbox. Mode changes still refresh every row.
    function update(only) {
        const list = only ? [only] : rows();
        if (!only) rowCount = list.length;
        const active = !controls.hidden;
        manage.disabled = busy || active || !rowCount;
        single.disabled = busy || active || !rowCount;
        all.disabled = busy || chosen.size === rowCount;
        none.disabled = remove.disabled = busy || !chosen.size;
        cancel.disabled = busy;
        remove.value = 'Delete Selected (' + chosen.size + ')';
        for (const r of list) {
            const cell = r.cells[0];
            const checked = chosen.has(r);
            r.classList.toggle('amSelected', checked);
            if (active) {
                // Leave the original number in the DOM for AllScan's stats message and sort logic.
                cell.setAttribute('role', 'checkbox');
                cell.setAttribute('aria-label', 'Select ' + id(r) + ' ' + name(r));
                cell.setAttribute('aria-checked', String(checked));
                cell.tabIndex = 0;
            } else {
                for (const key of ['role','aria-label','aria-checked','tabindex']) cell.removeAttribute(key);
            }
        }
    }
    let rowCount = 0;
    function mode(on) {
        chosen.clear();
        controls.hidden = !on;
        table.classList.toggle('amManaging', on);
        update();
    }
    manage.onclick = () => { status.textContent = ''; mode(true); };
    cancel.onclick = () => { mode(false); manage.focus({preventScroll:true}); };
    all.onclick = () => { rows().forEach(r => chosen.add(r)); update(); };
    none.onclick = () => { chosen.clear(); update(); };
    function toggle(e) {
        const cell = e.target.closest('td[role="checkbox"]');
        if (!cell || busy || controls.hidden) return;
        e.preventDefault();
        const r = cell.parentElement;
        if (chosen.has(r)) chosen.delete(r); else chosen.add(r);
        update(r);
    }
    table.addEventListener('click', toggle);
    table.addEventListener('keydown', e => { if (e.key === ' ' || e.key === 'Enter') toggle(e); });
    async function save(batch) {
        if (busy || !batch.length) return;
        const ids = batch.map(id);
        const detail = batch.map(r => id(r) + '  ' + name(r)).join('\n');
        if (!confirm('Delete ' + batch.length + ' favorite(s) from ' + file.split('/').pop() +
            '?\nScheduled connections will remain active.\n\n' + detail)) return;
        busy = true;
        update();
        status.textContent = 'Saving…';
        try {
            const response = await fetch(form.action, {
                method:'POST', mode:'same-origin', credentials:'same-origin', redirect:'error',
                headers:{'X-AllScan-Favorites':'delete'},
                body:new URLSearchParams({amDelete:JSON.stringify(ids), favsfile:file, revision:panel.dataset.revision})
            });
            const result = await response.json();
            if (!response.ok || !result.ok) {
                status.textContent = result.message || 'Deletion failed. Refresh to check Favorites.';
                return;
            }
            panel.dataset.revision = result.revision;
            // Compact original file indices, keeping the current visual sort and surviving rows.
            // Binary search the deleted file indices independently of visual sort order.
            const positions = batch.map(r => Number(r.cells[0].textContent)).filter(Number.isInteger).sort((a,b) => a-b);
            batch.forEach(r => r.remove());
            for (const r of rows()) {
                const n = Number(r.cells[0].textContent);
                if (!Number.isInteger(n)) continue;
                let low = 0, high = positions.length;
                while (low < high) {
                    const mid = Math.floor((low + high) / 2);
                    if (positions[mid] < n) low = mid + 1;
                    else high = mid;
                }
                if (low) r.cells[0].textContent = n - low;
            }
            if (ids.includes(node.value.trim())) node.value = '';
            if (ids.includes(node.dataset.favoriteNode))
                for (const key of Object.keys(node.dataset)) if (key.startsWith('favorite')) delete node.dataset[key];
            // The finally block refreshes controls once after a successful save.
            chosen.clear();
            controls.hidden = true;
            table.classList.remove('amManaging');
            table.hidden = !rows().length;
            status.textContent = 'Deleted ' + ids.length + ' favorite(s).' + (table.hidden ? ' No favorites left.' : '');
            status.title = 'Backup: ' + result.backup;
        } catch {
            status.textContent = 'Could not confirm deletion. Refresh before retrying.';
        } finally {
            busy = false;
            update();
        }
    }
    single.onclick = () => {
        const matches = rows().filter(r => id(r) === node.value.trim());
        if (matches.length !== 1) { status.textContent = 'Select a favorite node first.'; return; }
        save(matches);
    };
    remove.onclick = () => save(Array.from(chosen));
    update();
})();
