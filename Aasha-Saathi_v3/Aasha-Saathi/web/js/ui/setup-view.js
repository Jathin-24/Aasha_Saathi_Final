// First-run guardian setup, shown as an overlay (not a sixth screen).
import { el } from './dom.js';
import { validateProfile, sampleProfile } from '../core/setup.js';

export function setupView(locales, existing, onSave, onCancel) {
  const draft = existing ? structuredClone(existing)
    : { name: '', language: 'te', guardians: ['', ''], emergencyNumber: '112', medicines: [{ id: 'm1', name: '', category: '', time: '08:00' }], consent: false };
  const root = el('div', { class: 'overlay', role: 'dialog', 'aria-modal': 'true', id: 'setup' });
  let error = false;
  const render = () => {
    const L = locales[draft.language].strings;
    const field = (label, value, set, props = {}) => el('label', {}, label,
      el('input', { value, ...props, oninput: (e) => set(e.target.value) }));
    root.replaceChildren(el('form', { class: 'sheet', onsubmit: (e) => {
      e.preventDefault();
      const { sample, ...clean } = draft;
      // Editing sample data keeps its label until the name changes.
      if (sample && clean.name.includes('(sample)')) clean.sample = true;
      if (validateProfile(clean).length) { error = true; render(); return; }
      onSave(clean);
    } },
    el('h1', {}, L.setupTitle),
    el('label', {}, L.language, el('select', { id: 'f-lang', onchange: (e) => { draft.language = e.target.value; render(); } },
      Object.values(locales).map((l) => el('option', { value: l.meta.code, selected: l.meta.code === draft.language }, l.meta.name)))),
    el('button', { type: 'button', class: 'btn ok', id: 'btn-sample', onclick: () => onSave(sampleProfile(draft.language)) }, L.useDemo),
    field(L.elderName, draft.name, (v) => { draft.name = v; }, { id: 'f-name', autocomplete: 'off' }),
    el('h2', {}, L.medicines),
    draft.medicines.map((m, i) => el('fieldset', {},
      field(L.medName, m.name, (v) => { m.name = v; }, { class: 'f-med' }),
      field(L.category, m.category ?? '', (v) => { m.category = v; }),
      field('⏰', m.time, (v) => { m.time = v; }, { type: 'time', class: 'f-time' }),
      draft.medicines.length > 1 && el('button', { type: 'button', class: 'btn ghost small', onclick: () => { draft.medicines.splice(i, 1); render(); } }, L.remove))),
    el('button', { type: 'button', class: 'btn ghost', onclick: () => { draft.medicines.push({ id: `m${Date.now()}`, name: '', category: '', time: '20:00' }); render(); } }, L.addMedicine),
    field(L.guardian1, draft.guardians[0], (v) => { draft.guardians[0] = v; }, { type: 'tel', id: 'f-g1' }),
    field(L.guardian2, draft.guardians[1], (v) => { draft.guardians[1] = v; }, { type: 'tel', id: 'f-g2' }),
    field(L.emergencyNumber, draft.emergencyNumber, (v) => { draft.emergencyNumber = v; }, { type: 'tel', id: 'f-em' }),
    el('label', { class: 'check' }, el('input', { type: 'checkbox', id: 'f-consent', checked: draft.consent, onchange: (e) => { draft.consent = e.target.checked; } }), L.consent),
    error && el('p', { class: 'error', role: 'alert' }, L.setupError),
    el('button', { type: 'submit', class: 'btn', id: 'btn-save' }, L.save),
    existing && el('button', { type: 'button', class: 'btn ghost', onclick: onCancel }, L.home)));
  };
  render();
  return root;
}
