// VoiceProvider chain. listen(lang,ms)->{text,conf,dur}; speak(text,lang,role)->Promise; stop().
// Order: local cache (pre-generated Gnani audio) -> Gnani cloud -> on-device AI (optional) -> browser Web Speech.
const sleep = ms => new Promise(r => setTimeout(r, ms));
const LANGS = ['te-IN', 'hi-IN', 'en-IN'];

// ---- PCM recorder with simple silence detection; returns 16 kHz mono Float32 ----
async function recordPcm(maxMs, ctl) {
  const stream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true } });
  const ctx = new (window.AudioContext || window.webkitAudioContext)(), src = ctx.createMediaStreamSource(stream), proc = ctx.createScriptProcessor(4096, 1, 1);
  const chunks = []; let heard = false, last = Date.now(); const t0 = Date.now();
  return new Promise(res => {
    const finish = () => { proc.disconnect(); src.disconnect(); stream.getTracks().forEach(t => t.stop()); const rate = ctx.sampleRate; ctx.close();
      const n = chunks.reduce((a, c) => a + c.length, 0), all = new Float32Array(n); let o = 0; chunks.forEach(c => { all.set(c, o); o += c.length; });
      res(heard ? { pcm: down(all, rate), dur: Date.now() - t0 } : null); };
    ctl.abort = finish;
    proc.onaudioprocess = e => {
      const d = e.inputBuffer.getChannelData(0); chunks.push(new Float32Array(d));
      let s = 0; for (let i = 0; i < d.length; i++) s += d[i] * d[i]; const now = Date.now();
      if (Math.sqrt(s / d.length) > 0.02) { heard = true; last = now; }
      if ((heard && now - last > 1300) || now - t0 > maxMs) finish();
    };
    src.connect(proc); proc.connect(ctx.destination);
  });
}
function down(f, rate) { if (rate === 16000) return f; const r = rate / 16000, out = new Float32Array(Math.floor(f.length / r)); for (let i = 0; i < out.length; i++) out[i] = f[Math.floor(i * r)]; return out; }
function wav(f) {
  const b = new ArrayBuffer(44 + f.length * 2), v = new DataView(b), w = (o, s) => [...s].forEach((c, i) => v.setUint8(o + i, c.charCodeAt(0)));
  w(0, 'RIFF'); v.setUint32(4, 36 + f.length * 2, true); w(8, 'WAVEfmt '); v.setUint32(16, 16, true); v.setUint16(20, 1, true); v.setUint16(22, 1, true);
  v.setUint32(24, 16000, true); v.setUint32(28, 32000, true); v.setUint16(32, 2, true); v.setUint16(34, 16, true); w(36, 'data'); v.setUint32(40, f.length * 2, true);
  for (let i = 0; i < f.length; i++) v.setInt16(44 + i * 2, Math.max(-1, Math.min(1, f[i])) * 0x7fff, true);
  return new Blob([b], { type: 'audio/wav' });
}
const play = blob => new Promise(res => { const a = new Audio(URL.createObjectURL(blob)); a.onended = res; a.onerror = res; a.play().catch(res); });
const fetchT = async (url, opt, ms = 3000) => {
  const c = new AbortController(), t = setTimeout(() => c.abort(), ms);
  try { const r = await fetch(url, { ...opt, signal: c.signal }); if (r.status === 501) throw new Error('key-missing'); if (!r.ok) throw new Error('fail'); return r; }
  catch (e) { throw new Error(e.name === 'AbortError' ? 'slow' : e.message); } finally { clearTimeout(t); }
};

export class DeviceProvider {
  listen(lang) {
    return new Promise((res, rej) => {
      const SR = window.SpeechRecognition || window.webkitSpeechRecognition; if (!SR) return rej(new Error('no-stt'));
      const r = new SR(); this.r = r; r.lang = lang; r.interimResults = false; const t0 = Date.now();
      r.onresult = e => { const a = e.results[0][0]; res({ text: a.transcript, conf: a.confidence || 0.8, dur: Date.now() - t0 }); };
      r.onerror = e => rej(new Error(e.error)); r.onend = () => rej(new Error('end'));
      try { r.start(); } catch (e) { rej(e); }
    });
  }
  stop() { try { this.r?.abort(); } catch {} }
  speak(text, lang, role) {
    return new Promise(res => {
      if (!('speechSynthesis' in window)) return res(); speechSynthesis.cancel();
      const u = new SpeechSynthesisUtterance(text); u.lang = lang; u.rate = 0.9; if (role === 'elder') u.pitch = 0.6; // different timbre for the "elder" in demos
      const done = () => { clearTimeout(tm); res(); }, tm = setTimeout(done, 2500 + text.length * 120); u.onend = done; u.onerror = done; speechSynthesis.speak(u);
    });
  }
}

export class CloudProvider { // Gnani via our server (/api/stt, /api/tts)
  ctl = {};
  async listen(lang, ms) {
    const rec = await recordPcm(Math.min(ms, 12000), this.ctl); if (!rec) throw new Error('nospeech');
    const order = [lang, ...LANGS.filter(l => l !== lang)].join(',');
    const r = await fetchT('/api/stt?langs=' + order, { method: 'POST', body: wav(rec.pcm) }, 3000);
    const j = await r.json(); if (!j.text) throw new Error('nospeech'); return { text: j.text, conf: j.confidence, dur: rec.dur };
  }
  stop() { this.ctl.abort?.(); }
  async speak(text, lang, role = 'aasha') {
    const r = await fetchT('/api/tts', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ text, lang, role }) }, 3000);
    await play(await r.blob());
  }
}

// Optional in-browser models (downloaded once, then offline). Whisper-tiny for STT (weak on Telugu); Kokoro for English TTS. Unverified on real devices.
export class LocalProvider {
  ctl = {};
  async asr() { if (!this._asr) { const { pipeline } = await import('https://cdn.jsdelivr.net/npm/@huggingface/transformers@3.5.1'); this._asr = await pipeline('automatic-speech-recognition', 'Xenova/whisper-tiny'); } return this._asr; }
  async listen(lang, ms) {
    const asr = await this.asr(), rec = await recordPcm(Math.min(ms, 12000), this.ctl); if (!rec) throw new Error('nospeech');
    const l = { 'hi-IN': 'hindi', 'te-IN': 'telugu' }[lang] || 'english', o = await asr(rec.pcm, { language: l, task: 'transcribe' });
    const text = (o.text || '').trim(); if (!text) throw new Error('nospeech'); return { text, conf: 0.7, dur: rec.dur };
  }
  stop() { this.ctl.abort?.(); }
  async speak(text, lang) {
    if (!lang.startsWith('en')) throw new Error('local-tts-en-only');
    if (!this._tts) { const { KokoroTTS } = await import('https://cdn.jsdelivr.net/npm/kokoro-js@1.2.1/+esm'); this._tts = await KokoroTTS.from_pretrained('onnx-community/Kokoro-82M-v1.0-ONNX', { dtype: 'q8', device: 'wasm' }); }
    const a = await this._tts.generate(text, { voice: 'af_heart' }); await play(a.toBlob());
  }
}

export class Voice {
  constructor(onSlow, localOn) { this.dev = new DeviceProvider(); this.cloud = new CloudProvider(); this.local = new LocalProvider(); this.cloudOK = false; this.cache = {}; this.onSlow = onSlow; this.localOn = localOn || (() => false); this.slowSaid = false; this.last = 'device'; }
  async init() {
    try { const h = await (await fetch('/api/health')).json(); this.cloudOK = !!h.gnani; this.llm = !!h.llm; this.youtube = !!h.youtube; } catch {}
    try { this.cache = await (await fetch('audio/cache/index.json', { cache: 'no-store' })).json(); } catch {}
  }
  get provider() { return this.cloudOK && navigator.onLine ? 'Gnani' : this.localOn() ? 'On-device AI' : 'Device voice'; }
  chain(kind) {
    const c = []; if (this.cloudOK && navigator.onLine) c.push(['Gnani', this.cloud]); if (this.localOn()) c.push(['On-device AI', this.local]); c.push(['Device voice', this.dev]); return c;
  }
  async listen(lang, ms) {
    for (const [name, p] of this.chain()) {
      try { this.last = name; return await p.listen(lang, ms); }
      catch (e) {
        if (e.message === 'nospeech' || /not-allowed|service-not-allowed|no-speech|aborted/.test(e.message)) throw e;
        if (e.message === 'key-missing') this.cloudOK = false;
        if (e.message === 'slow' && !this.slowSaid) { this.slowSaid = true; this.onSlow?.(); } // switch silently, say it once
      }
    }
    throw new Error('no-stt');
  }
  async speak(text, lang, role = 'aasha') {
    const f = this.cache[`${lang}|${role}|${text}`];
    if (f) { try { this.last = 'Local audio'; const r = await fetch('audio/cache/' + f); return await play(await r.blob()); } catch {} }
    for (const [name, p] of this.chain()) {
      try { this.last = name; return await p.speak(text, lang, role); }
      catch (e) { if (e.message === 'slow' && !this.slowSaid) { this.slowSaid = true; this.onSlow?.(); } if (e.message === 'key-missing') this.cloudOK = false; }
    }
  }
  stop() { this.dev.stop(); this.cloud.stop(); this.local.stop(); }
}
