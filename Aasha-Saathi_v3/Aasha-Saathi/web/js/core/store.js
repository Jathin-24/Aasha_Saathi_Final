// Repository over a key-value backend (localStorage in the browser, memory in tests).
// Swap this class to move to a cloud database; callers do not change.
const KEY = 'aasha.v1';
const EVENT_TYPES = ['medicine', 'mood', 'scam', 'emergency', 'voice', 'activity'];

export function memoryBackend(seed = {}) {
  const map = new Map(Object.entries(seed));
  return { getItem: (k) => map.get(k) ?? null, setItem: (k, v) => map.set(k, v), removeItem: (k) => map.delete(k) };
}

export function dayKey(ms) {
  const d = new Date(ms);
  const p = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
}

export class Store {
  constructor(backend, now = () => Date.now()) {
    this.backend = backend;
    this.now = now;
    this.persistent = true;
    this.data = this.#load();
  }

  #empty() {
    return { profile: null, events: Object.fromEntries(EVENT_TYPES.map((t) => [t, []])) };
  }

  #load() {
    try {
      const raw = this.backend.getItem(KEY);
      return raw ? { ...this.#empty(), ...JSON.parse(raw) } : this.#empty();
    } catch {
      return this.#empty();
    }
  }

  #save() {
    try { this.backend.setItem(KEY, JSON.stringify(this.data)); } catch { this.persistent = false; }
  }

  get profile() { return this.data.profile; }

  saveProfile(profile) { this.data.profile = profile; this.#save(); }

  add(type, event) {
    const row = { id: `${type}-${this.now()}-${Math.random().toString(36).slice(2, 7)}`, at: this.now(), ...event };
    const list = (this.data.events[type] ??= []);
    list.push(row);
    if (list.length > 200) list.shift();
    this.#save();
    return row;
  }

  list(type) { return this.data.events[type] ?? []; }

  log(kind, detail) { return this.add('activity', { kind, detail }); }

  /** One record per medicine per day; later calls update it. */
  setDose(medicine, status) {
    const day = dayKey(this.now());
    let row = this.list('medicine').find((e) => e.medicineId === medicine.id && e.day === day);
    if (!row) return this.add('medicine', { medicineId: medicine.id, name: medicine.name, time: medicine.time, day, status });
    row.status = status;
    row.at = this.now();
    this.#save();
    return row;
  }

  doseStatus(medicineId) {
    const day = dayKey(this.now());
    return this.list('medicine').find((e) => e.medicineId === medicineId && e.day === day)?.status ?? null;
  }

  update(type, id, patch) {
    const row = this.list(type).find((e) => e.id === id);
    if (row) { Object.assign(row, patch); this.#save(); }
    return row;
  }

  clear() {
    this.data = this.#empty();
    try { this.backend.removeItem(KEY); } catch { this.persistent = false; }
  }

  /** Daily summary computed only from stored records. */
  summary() {
    const today = dayKey(this.now());
    const todays = (type) => this.list(type).filter((e) => dayKey(e.at) === today);
    const doses = todays('medicine');
    const all = EVENT_TYPES.flatMap((t) => this.list(t));
    return {
      taken: doses.filter((d) => d.status === 'taken').length,
      missed: doses.filter((d) => d.status === 'missed').length,
      mood: todays('mood').at(-1)?.mood ?? null,
      scams: todays('scam').filter((s) => s.flagged).length,
      emergencies: todays('emergency').filter((e) => e.status === 'alerted').length,
      lastActivity: all.reduce((max, e) => Math.max(max, e.at), 0) || null,
    };
  }
}
