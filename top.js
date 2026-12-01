// the same header on every page: fills <header class="top">. Import it before start() so the texts are translated.
const TABS = [['/', 'office'], ['/terminals', 'terminals'], ['/terminals#kanban', 'kanban'], ['/wiki.html', 'wiki']];
const bar = document.querySelector('header.top'), el = (n, p = {}, ...f) => { const e = Object.assign(document.createElement(n), p); e.append(...f); return e; };
const i18n = (e, k, at = '') => { e.setAttribute('data-i18n' + at, k); return e; };
const nav = i18n(el('nav'), 'pages', '-aria-label');
for (const [href, k] of TABS) nav.append(i18n(el('a', { href }), k));
const go = (id, k, hash) => i18n(el('button', { id, type: 'button', onclick: () => location.href = '/' + hash }), k);   // the office page replaces these clicks with its own
const set = go('bSet', 'settings', '#settings'); set.className = 'end';
const down = el('span', { id: 'down' }); down.setAttribute('role', 'status');
bar.append(el('h1', {}, el('a', { href: '/', textContent: 'claudeoffice' })), nav, el('span', { id: 'mach' }), down, set, go('bNew', 'new_project', '#new'));
const here = () => { const p = location.pathname + (location.pathname === '/terminals' && location.hash === '#kanban' ? '#kanban' : ''); for (const a of nav.children) a.getAttribute('href') === p ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current'); };
here(); addEventListener('hashchange', here);
