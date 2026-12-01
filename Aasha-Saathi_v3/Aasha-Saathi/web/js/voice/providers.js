// VoiceProvider interface:
//   id, canListen(), listen(lang, {onSpeech, onResult, onSilence, onError}), stop(),
//   speak(text, lang) -> Promise, cancelSpeech()
export const API_TIMEOUT_MS = 3000;

export class LocalVoiceProvider {
  constructor(win = globalThis) { this.win = win; this.id = 'device'; this.rec = null; }

  get Recognition() { return this.win.SpeechRecognition || this.win.webkitSpeechRecognition; }

  canListen() { return Boolean(this.Recognition); }

  listen(lang, cb) {
    this.stop();
    const rec = new this.Recognition();
    this.rec = rec;
    rec.lang = lang;
    rec.interimResults = false;
    rec.continuous = false; // one utterance, never left recording
    let started = null;
    let done = false;
    rec.onspeechstart = () => { started = Date.now(); cb.onSpeech?.(); };
    rec.onresult = (e) => {
      done = true;
      const best = e.results[0][0];
      const seconds = started ? (Date.now() - started) / 1000 : 0;
      cb.onResult({
        text: best.transcript,
        // Some Android browsers report 0 when they have no score.
        confidence: best.confidence > 0 ? best.confidence : null,
        pace: seconds > 0.5 ? { words: best.transcript.trim().split(/\s+/).length, seconds } : null,
        source: 'voice',
      });
    };
    rec.onerror = (e) => {
      done = true;
      if (e.error === 'no-speech') cb.onSilence?.();
      else if (e.error !== 'aborted') cb.onError?.(e.error);
    };
    rec.onend = () => { if (this.rec === rec) this.rec = null; if (!done) cb.onSilence?.(); };
    try { rec.start(); } catch (err) { cb.onError?.(err.message); }
  }

  stop() {
    const rec = this.rec;
    this.rec = null;
    if (rec) { rec.onend = null; rec.onresult = null; rec.onerror = null; rec.abort(); }
  }

  speak(text, lang) {
    const synth = this.win.speechSynthesis;
    if (!synth) return Promise.resolve();
    synth.cancel();
    return new Promise((resolve) => {
      const u = new this.win.SpeechSynthesisUtterance(text);
      u.lang = lang;
      u.rate = 0.9;
      const voice = synth.getVoices().find((v) => v.lang.replace('_', '-').startsWith(lang.slice(0, 2)));
      if (voice) u.voice = voice;
      // Some browsers never fire onend, so a length-based limit is the backstop.
      const limit = setTimeout(resolve, Math.min(15000, 1500 + text.length * 90));
      u.onend = u.onerror = () => { clearTimeout(limit); resolve(); };
      synth.speak(u);
    });
  }

  cancelSpeech() { this.win.speechSynthesis?.cancel(); }
}

/** Mono 16-bit WAV, one of the formats Gnani's STT accepts. */
export function encodeWav(samples, sampleRate) {
  const buf = new ArrayBuffer(44 + samples.length * 2);
  const view = new DataView(buf);
  const str = (o, s) => [...s].forEach((c, i) => view.setUint8(o + i, c.charCodeAt(0)));
  str(0, 'RIFF'); view.setUint32(4, 36 + samples.length * 2, true); str(8, 'WAVE'); str(12, 'fmt ');
  view.setUint32(16, 16, true); view.setUint16(20, 1, true); view.setUint16(22, 1, true);
  view.setUint32(24, sampleRate, true); view.setUint32(28, sampleRate * 2, true);
  view.setUint16(32, 2, true); view.setUint16(34, 16, true); str(36, 'data');
  view.setUint32(40, samples.length * 2, true);
  samples.forEach((s, i) => view.setInt16(44 + i * 2, Math.max(-1, Math.min(1, s)) * 32767, true));
  return buf;
}

async function fetchBlobOrJson(fetchFn, url, options, kind, timeout = API_TIMEOUT_MS) {
  const abort = new AbortController();
  const timer = setTimeout(() => abort.abort(), timeout);
  try {
    const res = await fetchFn(url, { ...options, signal: abort.signal });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return await res[kind]();
  } finally {
    clearTimeout(timer);
  }
}

/** Talks only to our backend; the Gnani key never reaches the browser. */
export class GnaniVoiceProvider {
  constructor(win = globalThis, fetchFn = (...a) => globalThis.fetch(...a)) {
    Object.assign(this, { win, fetchFn, id: 'gnani', session: null, audio: null });
  }

  canListen() {
    return Boolean(this.win.navigator?.mediaDevices?.getUserMedia && this.win.AudioContext);
  }

  async listen(lang, cb) {
    this.stop();
    const session = { cancelled: false };
    this.session = session;
    try {
      session.stream = await this.win.navigator.mediaDevices.getUserMedia({ audio: { channelCount: 1, noiseSuppression: true } });
      if (session.cancelled) return this.#release(session);
      session.ctx = new this.win.AudioContext({ sampleRate: 16000 });
      const node = session.ctx.createScriptProcessor(4096, 1, 1);
      const chunks = [];
      let speechAt = null;
      let lastLoud = 0;
      const began = Date.now();
      node.onaudioprocess = (e) => {
        const data = e.inputBuffer.getChannelData(0);
        chunks.push(Float32Array.from(data));
        const rms = Math.sqrt(data.reduce((s, v) => s + v * v, 0) / data.length);
        const now = Date.now();
        if (rms > 0.02) { lastLoud = now; if (!speechAt) { speechAt = now; cb.onSpeech?.(); } }
        if (!speechAt && now - began > 8000) { this.stop(); cb.onSilence?.(); }
        else if (speechAt && (now - lastLoud > 1500 || now - began > 20000)) {
          const rate = session.ctx.sampleRate;
          this.#release(session);
          this.#transcribe(chunks, rate, lang, (lastLoud - speechAt) / 1000, session, cb);
        }
      };
      session.ctx.createMediaStreamSource(session.stream).connect(node);
      node.connect(session.ctx.destination);
    } catch (err) {
      this.#release(session);
      cb.onError?.(err.name || err.message);
    }
    return undefined;
  }

  async #transcribe(chunks, rate, lang, seconds, session, cb) {
    const samples = new Float32Array(chunks.reduce((n, c) => n + c.length, 0));
    chunks.reduce((offset, c) => { samples.set(c, offset); return offset + c.length; }, 0);
    const form = new FormData();
    form.append('audio', new Blob([encodeWav(samples, rate)], { type: 'audio/wav' }), 'speech.wav');
    form.append('language', lang);
    try {
      const out = await fetchBlobOrJson(this.fetchFn, '/api/stt', { method: 'POST', body: form }, 'json');
      if (session.cancelled) return;
      const text = out.transcript?.trim() ?? '';
      if (!text) cb.onResult({ text: '…', confidence: 0, source: 'voice' });
      else cb.onResult({ text, confidence: out.confidence ?? null,
        pace: seconds > 0.5 ? { words: text.split(/\s+/).length, seconds } : null, source: 'voice' });
    } catch (err) {
      if (!session.cancelled) cb.onError?.('api', err.message);
    }
  }

  #release(session) {
    session.stream?.getTracks().forEach((t) => t.stop());
    if (session.ctx && session.ctx.state !== 'closed') session.ctx.close();
  }

  stop() {
    if (!this.session) return;
    this.session.cancelled = true;
    this.#release(this.session);
    this.session = null;
  }

  async speak(text, lang) {
    const blob = await fetchBlobOrJson(this.fetchFn, '/api/tts', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ text, language: lang }),
    }, 'blob');
    this.cancelSpeech();
    const url = URL.createObjectURL(blob);
    const audio = new this.win.Audio(url);
    this.audio = audio;
    try {
      await new Promise((resolve, reject) => {
        audio.onended = audio.onpause = resolve;
        audio.onerror = reject;
        audio.play().catch(reject);
      });
    } finally {
      URL.revokeObjectURL(url);
    }
  }

  cancelSpeech() { this.audio?.pause(); this.audio = null; }
}

/** Deterministic provider: no microphone, network or key. Used by the demo panel and tests. */
export class DemoVoiceProvider {
  constructor() { this.id = 'demo'; this.callbacks = null; this.spoken = []; }
  canListen() { return true; }
  listen(lang, cb) { this.callbacks = cb; }
  stop() {}
  inject(text, extra = {}) { return this.callbacks?.onResult({ text, confidence: 0.95, source: 'demo', ...extra }); }
  speak(text, lang) { this.spoken.push({ text, lang }); return Promise.resolve(); }
  cancelSpeech() {}
}

/** Chooses Gnani when it is configured and reachable, otherwise the device. */
export class VoiceRouter {
  constructor({ gnani, local, isOnline, onFallback }) {
    Object.assign(this, { gnani, local, isOnline, onFallback });
    this.gnaniConfigured = false;
    this.preference = 'auto'; // 'auto' | 'device'
    this.failedUntil = 0;
    this.simulateFailure = false;
    this.speakTicket = 0;
  }

  useGnani() {
    if (this.simulateFailure) return true;
    return this.preference === 'auto' && this.gnaniConfigured && this.isOnline() && Date.now() >= this.failedUntil;
  }

  get active() { return this.useGnani() && this.gnani.canListen() ? this.gnani : this.local; }

  fail(reason) {
    this.simulateFailure = false;
    this.failedUntil = Date.now() + 60000; // retry Gnani after a minute
    return this.onFallback?.(reason);
  }

  listen(lang, cb) {
    this.stop();
    const provider = this.active;
    if (!provider.canListen()) return cb.onError?.('unsupported');
    return provider.listen(lang, {
      ...cb,
      onError: async (code, detail) => {
        if (provider === this.gnani && code === 'api') {
          await this.fail(detail);
          // The recording cannot be replayed into the device recogniser; ask again.
          return cb.onRetry?.();
        }
        return cb.onError?.(code);
      },
    });
  }

  stop() { this.gnani.stop(); this.local.stop(); }

  async speak(text, lang) {
    const ticket = ++this.speakTicket;
    this.cancelSpeech();
    if (this.useGnani()) {
      try {
        if (this.simulateFailure) throw new Error('simulated API failure');
        return await this.gnani.speak(text, lang);
      } catch (err) {
        await this.fail(err.message);
        if (ticket !== this.speakTicket) return undefined; // a newer reply replaced this one
      }
    }
    return this.local.speak(text, lang);
  }

  cancelSpeech() { this.gnani.cancelSpeech(); this.local.cancelSpeech(); }
}
