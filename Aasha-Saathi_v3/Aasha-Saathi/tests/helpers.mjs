import { readFileSync } from 'node:fs';
import { Store, memoryBackend } from '../web/js/core/store.js';
import { Controller } from '../web/js/core/controller.js';
import { sampleProfile } from '../web/js/core/setup.js';

export const locales = Object.fromEntries(['en', 'te', 'hi'].map((c) =>
  [c, JSON.parse(readFileSync(new URL(`../web/assets/locales/${c}.json`, import.meta.url), 'utf8'))]));

export function fakeClock(start = new Date(2026, 10, 30, 7, 0).getTime()) {
  let now = start; let id = 0; const jobs = new Map();
  return {
    now: () => now,
    setTimeout: (fn, ms) => { jobs.set(++id, { fn, due: now + ms }); return id; },
    clearTimeout: (i) => jobs.delete(i),
    async advance(ms) {
      const end = now + ms;
      for (;;) {
        await flush();
        const next = [...jobs].filter(([, j]) => j.due <= end).sort((a, b) => a[1].due - b[1].due)[0];
        if (!next) break;
        jobs.delete(next[0]); now = next[1].due; next[1].fn();
      }
      now = end; await flush();
    },
  };
}
const flush = () => new Promise((r) => setImmediate(r));

export function setup(language = 'te') {
  const clock = fakeClock();
  const backend = memoryBackend();
  const store = new Store(backend, clock.now);
  store.saveProfile(sampleProfile(language));
  const spoken = []; const screens = []; const played = [];
  const io = {
    speak: async (text) => { spoken.push(text); }, show: (s, v) => screens.push({ s, v }), listen() {}, stopListening() {},
    play: (t) => played.push(t), stopAudio() {}, locate: async () => null, notify() {},
  };
  const controller = new Controller({ store, locales, io, timers: clock });
  const say = (text, extra = {}) => controller.handle({ text, confidence: 0.95, ...extra });
  const logs = (kind) => store.list('activity').filter((a) => a.kind === kind);
  return { clock, backend, store, controller, spoken, screens, played, say, logs, lang: locales[language].strings };
}
