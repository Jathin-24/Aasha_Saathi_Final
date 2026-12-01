// VoiceProvider interface: listen(langCode, ms) -> {text, conf, dur} ; speak(text, langCode) -> Promise ; stop()
export class DeviceProvider {
  name = 'device';
  listen(lang) {
    return new Promise((res, rej) => {
      const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
      if (!SR) return rej(new Error('no-stt'));
      const r = new SR(); this.r = r; r.lang = lang; r.interimResults = false; const t0 = Date.now();
      r.onresult = e => { const a = e.results[0][0]; res({ text: a.transcript, conf: a.confidence || 0.8, dur: Date.now() - t0 }); };
      r.onerror = e => rej(new Error(e.error)); r.onend = () => rej(new Error('end'));
      try { r.start(); } catch (e) { rej(e); }
    });
  }
  stop() { try { this.r?.abort(); } catch {} }
  speak(text, lang) {
    return new Promise(res => {
      if (!('speechSynthesis' in window)) return res();
      speechSynthesis.cancel();
      const u = new SpeechSynthesisUtterance(text); u.lang = lang; u.rate = 0.9;
      const done = () => { clearTimeout(tm); res(); }, tm = setTimeout(done, 2500 + text.length * 120);
      u.onend = done; u.onerror = done; speechSynthesis.speak(u);
    });
  }
}
// Cloud provider (Gnani via server proxy). Throws 'key-missing' / 'slow' / 'fail' so the manager can fall back.
export class CloudProvider {
  name = 'gnani';
  async fetchT(url, opt, ms = 3000) {
    const c = new AbortController(), t = setTimeout(() => c.abort(), ms);
    try { const r = await fetch(url, { ...opt, signal: c.signal }); if (r.status === 501) throw new Error('key-missing'); if (!r.ok) throw new Error('fail'); return r; }
    catch (e) { throw new Error(e.name === 'AbortError' ? 'slow' : e.message); } finally { clearTimeout(t); }
  }
  async listen(lang, ms) {
    const s = await navigator.mediaDevices.getUserMedia({ audio: true }); const rec = new MediaRecorder(s), ch = []; const t0 = Date.now();
    rec.ondataavailable = e => ch.push(e.data); const stopped = new Promise(r => rec.onstop = r);
    rec.start(); this.rec = rec; setTimeout(() => rec.state !== 'inactive' && rec.stop(), Math.min(ms, 6000)); await stopped; s.getTracks().forEach(x => x.stop());
    const r = await this.fetchT('/api/stt?lang=' + lang, { method: 'POST', headers: { 'Content-Type': 'audio/webm' }, body: new Blob(ch, { type: 'audio/webm' }) });
    const j = await r.json(); if (!j.text) throw new Error('fail'); return { text: j.text, conf: j.confidence, dur: Date.now() - t0 };
  }
  stop() { try { this.rec?.state !== 'inactive' && this.rec.stop(); } catch {} }
  async speak(text, lang) {
    const r = await this.fetchT('/api/tts?lang=' + lang, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ text }) });
    const a = new Audio(URL.createObjectURL(await r.blob())); await new Promise(res => { a.onended = res; a.onerror = res; a.play().catch(res); });
  }
}
export class Voice {
  constructor(onSlow) { this.dev = new DeviceProvider(); this.cloud = new CloudProvider(); this.cloudOK = false; this.onSlow = onSlow; this.slowSaid = false; this.active = this.dev; }
  async init() { try { const h = await (await fetch('/api/health')).json(); this.cloudOK = !!h.gnani; this.llm = !!h.llm; } catch { this.cloudOK = false; } }
  get provider() { return this.cloudOK && navigator.onLine ? 'gnani' : 'device'; }
  async via(fn, ...a) {
    if (this.cloudOK && navigator.onLine) {
      try { this.active = this.cloud; return await this.cloud[fn](...a); }
      catch (e) { if (e.message === 'key-missing') this.cloudOK = false; else if (e.message === 'slow' && !this.slowSaid) { this.slowSaid = true; this.onSlow?.(); } }
    }
    this.active = this.dev; return this.dev[fn](...a);
  }
  listen(lang, ms) { return this.via('listen', lang, ms); }
  speak(text, lang) { return this.via('speak', text, lang); }
  stop() { this.dev.stop(); this.cloud.stop(); }
}
