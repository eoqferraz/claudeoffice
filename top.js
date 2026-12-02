import { t } from '/i18n.js';
// the same header on every page: fills <header class="top">. Import it before start() so the texts are translated.
const TABS = [['/', 'office'], ['/terminals', 'terminals'], ['/terminals#kanban', 'kanban'], ['/wiki.html', 'wiki']];
const bar = document.querySelector('header.top'), el = (n, p = {}, ...f) => { const e = Object.assign(document.createElement(n), p); e.append(...f); return e; };
const i18n = (e, k, at = '') => { e.setAttribute('data-i18n' + at, k); return e; };
const nav = i18n(el('nav'), 'pages', '-aria-label');
for (const [href, k] of TABS) nav.append(i18n(el('a', { href }), k));
const go = (id, k, hash) => i18n(el('button', { id, type: 'button', onclick: () => location.href = '/' + hash }), k);   // the office page replaces these clicks with its own
const set = go('bSet', 'settings', '#settings'); 
const down = el('span', { id: 'down' }); down.setAttribute('role', 'status');
// theme: automatic follows the computer
const pick = i18n(el('select', { id: 'theme', className: 'end' }), 'theme', '-aria-label'), dark = matchMedia('(prefers-color-scheme: dark)');
for (const v of ['', 'light', 'dark']) pick.append(i18n(el('option', { value: v }), 'theme_' + (v || 'auto')));
try { pick.value = localStorage.theme || ''; } catch {}
const paint = () => { document.documentElement.dataset.theme = pick.value || (dark.matches ? 'dark' : 'light'); };
pick.onchange = () => { try { pick.value ? localStorage.theme = pick.value : localStorage.removeItem('theme'); } catch {} paint(); };
dark.onchange = paint; addEventListener('storage', e => { if (e.key === 'theme') { pick.value = e.newValue || ''; paint(); } });
bar.append(el('h1', {}, el('a', { href: '/', textContent: 'claudeoffice' })), nav, el('span', { id: 'mach' }), down, ...(location.pathname === '/' ? [] : [Object.assign(go('bStop', 'panic_btn', '#panic'), { className: 'stop' })]), pick, set, go('bNew', 'new_project', '#new'));
const here = () => { const p = location.pathname + (location.pathname === '/terminals' && location.hash === '#kanban' ? '#kanban' : ''); for (const a of nav.children) a.getAttribute('href') === p ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current'); };
here(); addEventListener('hashchange', here);
// the terminals are a technical screen: shown only to who asked for it in Settings > Advanced
const tech = async () => { try { const a = (await (await fetch('/api/config')).json()).advanced; nav.children[1].hidden = nav.children[3].hidden = !a; } catch {} };
nav.children[1].hidden = nav.children[3].hidden = true; tech(); addEventListener('settings', tech);

// a click outside a window closes it, unless something was typed there and not sent
let pressed = null;
document.addEventListener('pointerdown', e => { pressed = e.target; }, true);
document.addEventListener('input', e => { if (e.target.matches?.('textarea, input:not([type=checkbox]):not([type=radio]):not([type=range])')) { const d = e.target.closest('dialog'); if (d) d.dataset.typed = '1'; } }, true);
for (const k of ['submit', 'close']) document.addEventListener(k, e => { const d = e.target.closest?.('dialog'); if (d) delete d.dataset.typed; }, true);
document.addEventListener('click', e => {
  const d = e.target; if (d.tagName !== 'DIALOG' || pressed !== d || !d.open || d.dataset.typed) return;
  const r = d.getBoundingClientRect(); if (e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom) return;
  if (d.dispatchEvent(new Event('cancel', { cancelable: true }))) d.close();
});

// "are you sure?" and notices in the office's own style, readable on a phone; in place of the browser's boxes
const ask_ = (text, yes) => new Promise(ok => {
  const d = document.createElement('dialog'), p = document.createElement('p'), row = document.createElement('div'), b = (k, v, soft) => { const x = document.createElement('button'); x.type = 'button'; x.textContent = t(k); if (soft) x.className = 'soft'; x.onclick = () => { d.close(); ok(v); }; return x; };
  p.textContent = text; row.className = 'row'; row.append(...(yes ? [b('yes', true), b('no_', false, true)] : [b('ok_', true)])); d.className = 'sure'; d.append(p, row); d.setAttribute('aria-label', text);
  d.onclose = () => { d.remove(); ok(false); }; document.body.append(d); d.showModal(); row.lastChild.focus();   // an Enter by mistake says no
});
window.sure = text => ask_(text, true); window.say = text => ask_(text, false);
