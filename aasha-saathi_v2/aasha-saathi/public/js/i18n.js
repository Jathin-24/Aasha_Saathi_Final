// One JSON per language in /i18n. Add a language = add file + entry in index.json. No code change.
import { Store } from './store.js';
export const L = {};
export async function initI18n() {
  const idx = await (await fetch('i18n/index.json')).json();
  for (const l of idx) L[l.code] = { ...(await (await fetch(`i18n/${l.code}.json`)).json()), ...l };
  return idx;
}
export const cur = () => L[Store.d.settings.lang] || L.en;
export const t = (k, v = {}) => (cur().s[k] ?? L.en.s[k] ?? k).replace(/\{(\w+)\}/g, (_, x) => v[x] ?? '');
