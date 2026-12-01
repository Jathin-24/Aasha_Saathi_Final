// Pre-generates Gnani TTS audio for every Aasha reply + the demo "elder" lines, saved to public/audio/cache so demos play real voices offline.
// Usage: put GNANI_API_KEY in .env, then: pnpm gen:demo
import fs from 'fs'; import { createRequire } from 'module';
const G = createRequire(import.meta.url)('../server/gnani.js');
if (!G.enabled()) { console.error('Set GNANI_API_KEY in .env first.'); process.exit(1); }
const idx = JSON.parse(fs.readFileSync('public/i18n/index.json', 'utf8')), demo = JSON.parse(fs.readFileSync('public/demo-script.json', 'utf8'));
const KEYS = ['greet','silence','lowconf','menu','slow','medAsk','medRepeat','medTaken','medMissed','moodGood','moodLow','moodUnwell','scamAsk','scamWarn','scamSafe','emergAsk','emergGo','emergCancel','another','chatStart','chatFallback','unknown','callDone','stopped'];
let n = 0;
for (const l of idx) {
  const S = JSON.parse(fs.readFileSync(`public/i18n/${l.code}.json`, 'utf8')).s;
  const jobs = [];
  for (const k of KEYS) for (const med of k.startsWith('med') && k !== 'medTaken' && k !== 'medMissed' ? ['BP', 'Sugar'] : ['BP'])
    jobs.push([S[k].replace('{name}', 'Amma').replace('{med}', med), 'aasha']);
  for (const d of demo) jobs.push([d[l.code] || d.en, 'elder']);
  for (const [text, role] of jobs) {
    try { const r = await G.tts(text, l.speech, role); console.log(r.cached ? 'cached' : 'new   ', l.code, role, text.slice(0, 40)); n++; if (!r.cached) await new Promise(r => setTimeout(r, 400)); }
    catch (e) { console.error('FAIL', l.code, text.slice(0, 30), e.message); }
  }
}
console.log('done', n, 'clips ->', 'public/audio/cache');
