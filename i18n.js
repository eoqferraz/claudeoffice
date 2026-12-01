// t('key', args…) in the director's language; data-i18n, data-i18n-title, data-i18n-placeholder, data-i18n-aria-label on the elements
let dict = {}, all;
export const t = (k, ...a) => a.reduce((s, x, i) => s.replaceAll(`{${i}}`, x), dict[k] ?? k);
export async function start(lang) {
  all ??= await fetch('/i18n.json').then(r => r.json());
  lang = [lang, navigator.language?.slice(0, 2), 'en'].find(l => all[l]);
  dict = all[lang]; document.documentElement.lang = lang;
  for (const e of document.querySelectorAll('*')) for (const at of [...e.attributes]) {
    if (at.name === 'data-i18n') e.textContent = t(at.value);
    else if (at.name.startsWith('data-i18n-')) e.setAttribute(at.name.slice(10), t(at.value));
  }
  return lang;
}
