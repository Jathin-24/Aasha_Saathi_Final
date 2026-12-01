import { Store } from './store.js';
import { initI18n, L, t, cur } from './i18n.js';
import * as N from './nlu.js';
import { Voice } from './voice.js';
import { playMusic, stopMusic } from './music.js';

const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)];
const sleep = ms => new Promise(r => setTimeout(r, ms));
const S = () => Store.d.settings, sp = () => cur().speech;
let voice, waiter = null, busy = false, fails = 0, cancelled = false;
const fired = new Set();

// ---------- UI ----------
function show(id) { $$('.screen').forEach(e => e.classList.toggle('active', e.id === id)); if (id === 'guardian') renderGuardian(); if (id === 'medicine') renderMeds(); }
function applyI18n() { $$('[data-i]').forEach(e => e.textContent = t(e.dataset.i)); $('#scamtext').placeholder = t('scamPh'); document.documentElement.lang = S().lang; setStatus(t('tapSpeak')); chip(); }
function chip() { $('#chip').textContent = (navigator.onLine ? '' : '📴 ') + (voice?.provider || ''); }
const setStatus = s => $('#status').textContent = s;
const setMic = on => { $('#mic').classList.toggle('on', on); setStatus(on ? t('listening') : t('tapSpeak')); };
async function say(key, v) { return sayRaw(t(key, v)); }
async function sayRaw(txt, lang = sp(), role = 'aasha') { $('#caption').textContent = txt; await voice.speak(txt, lang, role); chip(); }

// ---------- Input plumbing: mic and demo panel both feed deliver() ----------
function ask(ms) {
  return new Promise(res => {
    const done = u => { clearTimeout(tm); waiter = null; voice.stop(); setMic(false); res(u); };
    const tm = setTimeout(() => done(null), ms); waiter = done; setMic(true);
    const loop = () => voice.listen(sp(), ms).then(u => waiter && waiter(u)).catch(e => { if (waiter && !/not-allowed|service-not-allowed|no-stt/.test(e.message)) setTimeout(loop, 300); });
    if (!demoRun) loop();
  });
}
let inEm = false;
function deliver(u) {
  if (!inEm && N.is(u.text, 'emergency')) return emergencyFlow(); // emergency always preempts
  if (waiter) return waiter(u);
  if (!busy) run(() => handle(u));
}
async function run(fn) { const was = busy; busy = true; try { await fn(); } finally { busy = was; setMic(false); } }
const inject = (text, o = {}) => deliver({ text, conf: 1, ...o });

async function converse() {
  if (busy) return; 
  await run(async () => {
    let u = await ask(8000);
    if (!u) { await say('silence'); u = await ask(8000); if (!u) return; } // ask once, then stay quiet
    await handle(u);
  });
}

// ---------- Dialogue ----------
async function handle(u) {
  if (N.is(u.text, 'emergency')) return emergencyFlow(); // emergencies bypass confidence checks: err toward alerting
  if (u.conf < 0.5) {
    if (++fails >= 2) { fails = 0; await say('menu'); const m = await ask(8000); return m && handle({ ...m, conf: 1, menu: true }); }
    await say('lowconf'); const r = await ask(8000); return r && handle(r);
  }
  fails = 0;
  if (u.conf < 0.75) { await say('confirm', { text: u.text }); const a = await ask(8000); if (!a || !N.yes(a.text)) return; }
  return act(u);
}
async function act(u) {
  const x = u.text;
  if (u.menu && N.is(x, 'n1')) return medStatus();
  if (u.menu && N.is(x, 'n2')) return playQuery('devotional bhajan');
  if (u.menu && N.is(x, 'n3')) return emergencyFlow();
  if (N.is(x, 'stop')) { stopMusic($('#player')); return say('stopped'); }
  const pm = x.match(/^\s*(?:aasha[, ]+)?(?:play|chalao|chala|sunao|bajao|vinipinchu|play chey)\s+(.{3,})$/i);
  if (pm && !N.is(x, 'gita')) return playQuery(pm[1]);
  if (N.is(x, 'scam')) return scamFlow(x.includes(':') ? x.split(':').slice(1).join(':') : '');
  if (N.is(x, 'call')) return callFlow();
  if (N.is(x, 'taken')) return markTaken(x);
  if (N.is(x, 'summary')) { show('guardian'); return sayRaw(summaryText()); }
  if (N.is(x, 'gita')) return music(0, 'gita');
  if (N.is(x, 'music')) return playQuery(/chalisa|चालीसा|చాలీసా/i.test(x) ? 'Hanuman Chalisa' : /bhajan|भजन|భజన/i.test(x) ? 'devotional bhajan ' + cur().label : x.replace(/aasha|play/gi, '').trim() || 'devotional bhajan');
  if (N.is(x, 'chat')) return chatFlow();
  if (N.is(x, 'greet')) { await say('greet', { name: S().name }); const a = await ask(10000); return a && moodFlow(a); }
  const m = N.mood(x, u);
  if (m !== 'good' || N.is(x, 'good')) return moodFlow(u);
  await say('unknown');
}

async function moodFlow(u) {
  const m = N.mood(u.text, u); Store.log('mood', m);
  if (m === 'good') return say('moodGood');
  if (m === 'unwell') { notify('Elder feels unwell: ' + u.text); return say('moodUnwell'); }
  await say('moodLow'); const a = await ask(10000);
  if (!a) return;
  if (N.is(a.text, 'chat')) return chatFlow();
  if (N.is(a.text, 'music') || N.yes(a.text)) return playQuery('devotional bhajan');
}

// ---------- Medicine ----------
function renderMeds() {
  $('#medlist').innerHTML = S().meds.map(m => { const st = Store.medStatus(m.id); return `<li><span>${m.name} ${m.time}</span><b class="${st}">${t(st)}</b></li>`; }).join('');
}
function setMed(id, status) { Store.log('med', `${S().meds.find(m => m.id === id)?.name}: ${status}`, { id, status }); renderMeds(); }
async function markTaken(x) {
  const meds = S().meds, low = x.toLowerCase();
  const med = meds.find(m => low.includes(m.name.toLowerCase())) || meds.find(m => Store.medStatus(m.id) === 'pending') || meds[0];
  if (med) setMed(med.id, 'taken'); await say('medTaken');
}
async function medStatus() { const a = S().meds.filter(m => Store.medStatus(m.id) === 'taken').length; show('medicine'); await say('medStatus', { a, b: S().meds.length }); }
async function reminderFlow(med) {
  while (busy) await sleep(500);
  await run(async () => {
    show('home');
    for (let i = 0; i < 2; i++) { // 20s window, one repeat, then missed
      await say(i ? 'medRepeat' : 'medAsk', { name: S().name, med: med.name });
      const u = await ask(20000);
      if (u && (N.is(u.text, 'taken') || N.yes(u.text))) { setMed(med.id, 'taken'); return say('medTaken'); }
    }
    setMed(med.id, 'missed'); notify(`Missed medicine: ${med.name}`); await say('medMissed');
  });
}
setInterval(() => {
  const now = new Date().toTimeString().slice(0, 5), key = Store.day() + now;
  S().meds.filter(m => m.time === now && !fired.has(key + m.id) && Store.medStatus(m.id) === 'pending').forEach(m => { fired.add(key + m.id); reminderFlow(m); });
}, 15000);

// ---------- Scam ----------
async function scamFlow(text) {
  show('scam');
  if (!text.trim()) { await say('scamAsk'); const u = await ask(25000); text = u?.text || ''; }
  if (!text.trim()) return;
  $('#scamtext').value = text; const r = N.scan(text);
  $('#scamres').innerHTML = `<div class="${r.flag ? 'bad' : 'ok'}">${t(r.flag ? 'scamWarn' : 'scamSafe')}${r.flag ? '<br><small>' + r.reasons.join(', ') + '</small>' : ''}</div>`;
  if (r.flag) { Store.log('scam', r.reasons.join(', ')); notify('Scam message flagged: ' + r.reasons.join(', ')); }
  await say(r.flag ? 'scamWarn' : 'scamSafe');
}

// ---------- Emergency ----------
async function emergencyFlow() {
  if (inEm) return; inEm = true;
  await run(async () => { try {
    Store.log('emergency-detected', 'trigger word heard'); waiter?.(null);
    await say('emergAsk'); const a = await ask(10000);
    if (a && N.no(a.text) && !N.yes(a.text)) { Store.log('emergency-cancelled', 'elder said no'); return say('emergCancel'); }
    show('emergency'); cancelled = false; $('#emlog').innerHTML = '';
    for (let n = 5; n > 0 && !cancelled; n--) { $('#count').textContent = t('calling', { n }); await sleep(1000); }
    if (cancelled) { show('home'); return say('emergCancel'); }
    $('#count').textContent = '🚨 ' + t('sent'); Store.log('emergency', 'Emergency triggered');
    sim(`📞 SIMULATED CALL to ${S().emergency}`);
    const loc = await getLoc(); S().guardians.filter(Boolean).forEach(g => sim(`💬 SIMULATED WhatsApp to ${g}: EMERGENCY! ${S().name} needs help. Location: ${loc}`));
    renderEmLog(); await say('emergGo');
  } finally { inEm = false; } });
}
$('#cancel').onclick = () => { cancelled = true; };
const getLoc = () => new Promise(r => navigator.geolocation ? navigator.geolocation.getCurrentPosition(p => r(`${p.coords.latitude.toFixed(4)},${p.coords.longitude.toFixed(4)}`), () => r('unavailable'), { timeout: 2000 }) : r('unavailable'));
function renderEmLog() { $('#emlog').innerHTML = Store.today().filter(l => l.type === 'sim').slice(-4).map(l => `<li>${l.detail}</li>`).join(''); }

// ---------- Notify / Demo-mode simulation ----------
function sim(d) { Store.log('sim', d); }
function notify(msg) { S().guardians.filter(Boolean).forEach(g => sim(`💬 SIMULATED WhatsApp to ${g}: ${msg}`)); }

// ---------- Call (confirm first) ----------
async function callFlow() {
  const who = S().guardians[0]; await say('callConfirm', { who }); const a = await ask(8000);
  if (a && N.yes(a.text)) { sim(`📞 SIMULATED CALL to ${who}`); await say('callDone'); }
}

// ---------- Music (YouTube / YT Music / Spotify) & Gita ----------
async function playQuery(q) {
  const r = await playMusic(q, S().musicApp || 'youtube', voice.youtube, $('#player')); show('home');
  Store.log('music', `${q} via ${r.mode}`);
  await say(r.mode === 'embed' ? 'musicPlaying' : 'musicLink', { q });
}
async function music(i, kind) { // Gita verses: read aloud (Sanskrit in hi-IN voice, then meaning in the elder's language)
  const list = cur().gita || L.en.gita, item = list[i % list.length];
  $('#caption').textContent = item.v + '\n' + item.m; await voice.speak(item.v, 'hi-IN'); await voice.speak(item.m, sp());
  await say('another'); const a = await ask(8000);
  if (a && N.yes(a.text)) return music(i + 1, kind);
}

// ---------- Chat (LLM optional, canned fallback) ----------
async function chatFlow() {
  await say('chatStart'); const u = await ask(10000); if (!u) return;
  let reply = t('chatFallback');
  if (voice.llm && navigator.onLine) try { const c = new AbortController(); setTimeout(() => c.abort(), 3000);
    const r = await fetch('/api/chat', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ text: u.text, lang: cur().label }), signal: c.signal });
    const j = await r.json(); if (j.reply) reply = j.reply; } catch {}
  await sayRaw(reply);
}

// ---------- Guardian dashboard ----------
function summaryText() {
  const d = Store.today(), meds = S().meds, a = meds.filter(m => Store.medStatus(m.id) === 'taken').length;
  const mood = d.filter(l => l.type === 'mood').pop()?.detail;
  return t('summary', { a, b: meds.length, m: mood ? t(mood) : t('none'), s: d.filter(l => l.type === 'scam').length, e: d.filter(l => l.type === 'emergency').length });
}
function renderGuardian() {
  $('#summary').textContent = summaryText();
  $('#actlog').innerHTML = Store.d.logs.slice(-30).reverse().map(l => `<li>${new Date(l.ts).toTimeString().slice(0, 5)} · <b>${l.type}</b> ${l.detail}</li>`).join('');
  const s = S(); $('#fName').value = s.name; $('#fLang').value = s.lang; $('#fMeds').value = s.meds.map(m => `${m.name},${m.time}`).join('\n');
  $('#fMusic').value = s.musicApp || 'youtube'; $('#fLocal').checked = !!s.localAI; $('#fG1').value = s.guardians[0] || ''; $('#fG2').value = s.guardians[1] || ''; $('#fEm').value = s.emergency;
}
$('#fSave').onclick = () => {
  const s = S(); s.name = $('#fName').value; s.lang = $('#fLang').value; s.emergency = $('#fEm').value; s.musicApp = $('#fMusic').value; s.localAI = $('#fLocal').checked; s.guardians = [$('#fG1').value, $('#fG2').value];
  s.meds = $('#fMeds').value.split('\n').map((l, i) => { const [n, tm] = l.split(','); return n && tm ? { id: 'm' + (i + 1), name: n.trim(), time: tm.trim() } : null; }).filter(Boolean);
  Store.save(); applyI18n(); renderGuardian();
};

// ---------- Demo panel (long-press logo) ----------
const until = async (f, ms = 40000) => { const t0 = Date.now(); while (!f() && Date.now() - t0 < ms) await sleep(150); };
let demoRun = false;
async function runDemo() { // plays BOTH voices: "elder" clip (local cache / Gnani / device voice) then Aasha's reply; mic is muted so nothing is heard twice
  const lg = S().lang, steps = await (await fetch('demo-script.json')).json(), line = id => { const s = steps.find(x => x.id === id); return s[lg] || s.en; };
  const elder = async id => { const tx = line(id); $('#caption').textContent = '👵 ' + tx; await voice.speak(tx, sp(), 'elder'); inject(tx); };
  $('#demo').hidden = true; show('home'); demoRun = true;
  try {
    inject(line('greet')); await until(() => waiter); await elder('mood'); await until(() => waiter); await elder('no'); await until(() => !busy);
    reminderFlow(S().meds[0]); await until(() => waiter); await elder('taken'); await until(() => !busy);
    await elder('scam'); await until(() => !busy);
    await elder('chest'); await until(() => waiter); await elder('yes'); await until(() => !busy, 25000);
    show('guardian');
  } finally { demoRun = false; }
}
const DEMOS = [['Good morning', 'Aasha, good morning'], ['Mixed: BP tablet', 'Aasha, naa BP tablet teesukunna'], ['Yes, taken', 'Yes, taken'], ['I feel tired/alone', 'main bahut akela aur tired feel kar rahi hoon'],
  ['Hanuman Chalisa', 'Play Hanuman Chalisa'], ['Gita verse', 'Read a Gita verse'], ['Scam message', 'check this message: URGENT your account blocked, update KYC at bit.ly/abc, share OTP'],
  ['Safe message', 'check this message: Hi amma, dinner at 8 tonight'], ['Chest pain', 'chest pain'], ['Telugu emergency', 'తల తిరుగుతోంది'], ['Hindi emergency', 'मुझे चक्कर आ रहे हैं'],
  ['Yes', 'yes'], ['No', 'no'], ['Call my son', 'call my son'], ['Evening summary', 'evening summary'], ['Stop music', 'stop'], ['Play on app', 'play Hanuman Chalisa']];
function initDemo() {
  const b = $('#demoBtns'); b.innerHTML = '';
  DEMOS.forEach(([l, tx]) => { const e = document.createElement('button'); e.textContent = l; e.onclick = () => inject(tx); b.append(e); });
  [['🔉 Low confidence (0.3)', () => inject('hello', { conf: 0.3 })], ['🔉 Medium confidence (0.6)', () => inject('Play Hanuman Chalisa', { conf: 0.6 })], ['⏰ Trigger reminder now', () => reminderFlow(S().meds[0])],
    ['▶ Run full demo', runDemo], ['🗑 Reset data', () => { localStorage.clear(); location.reload(); }]].forEach(([l, f]) => { const e = document.createElement('button'); e.textContent = l; e.onclick = f; b.append(e); });
}
let lp; const logo = $('#logo');
logo.onpointerdown = () => lp = setTimeout(() => { initDemo(); $('#demo').hidden = false; }, 800); logo.onpointerup = logo.onpointerleave = () => clearTimeout(lp);
$('#demoClose').onclick = () => $('#demo').hidden = true;

// ---------- Boot ----------
(async function boot() {
  const idx = await initI18n();
  $('#fLang').innerHTML = idx.map(l => `<option value="${l.code}">${l.label}</option>`).join('');
  voice = new Voice(() => { setStatus(t('slow')); sayRaw(t('slow')); }, () => !!S().localAI); await voice.init(); applyI18n();
  $$('[data-go]').forEach(b => b.onclick = () => { show(b.dataset.go); if (b.dataset.go === 'emergency') emergencyFlow(); });
  $('#mic').onclick = converse; $('#scamgo').onclick = () => scamFlow($('#scamtext').value || '');
  $('#caption').textContent = t('greet', { name: S().name });
  addEventListener('online', chip); addEventListener('offline', chip);
  if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js').catch(() => {});
  const shared = new URLSearchParams(location.search).get('text'); // Android Share-to-Aasha
  if (shared) { history.replaceState({}, '', '/'); scamFlow(shared); } else converse(); // listens on opening
})();
