// On-device storage (localStorage). Swap for Supabase/Neon sync later via a SyncAdapter.
const K = 'aasha_v1';
const def = { settings: { name: 'Amma', lang: 'en', meds: [{ id: 'm1', name: 'BP', time: '08:00' }, { id: 'm2', name: 'Sugar', time: '20:00' }], guardians: ['+91 90000 00001', '+91 90000 00002'], emergency: '108' }, logs: [] };
const load = () => { try { return { ...def, ...JSON.parse(localStorage.getItem(K)) }; } catch { return structuredClone(def); } };
export const Store = {
  d: load(),
  save() { try { localStorage.setItem(K, JSON.stringify(this.d)); } catch {} },
  day: () => new Date().toISOString().slice(0, 10),
  log(type, detail, extra = {}) { this.d.logs.push({ ts: Date.now(), day: this.day(), type, detail, ...extra }); this.d.logs = this.d.logs.slice(-300); this.save(); },
  today() { return this.d.logs.filter(l => l.day === this.day()); },
  medStatus(id) { const l = this.today().filter(x => x.type === 'med' && x.id === id).pop(); return l ? l.status : 'pending'; }
};
