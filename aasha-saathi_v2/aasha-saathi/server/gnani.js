// Gnani (Vachana) REST adapter, written from https://docs.gnani.ai/api (STT /stt/v3, TTS /api/v1/tts/inference, LLM /v1/chat/completions).
require('./env');
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const E = process.env, BASE = (E.GNANI_BASE_URL || 'https://api.vachana.ai').replace(/\/$/, '');
const CACHE = path.join(__dirname, '..', 'public', 'audio', 'cache'), INDEX = path.join(CACHE, 'index.json');
const H = () => ({ 'X-API-Key-ID': E.GNANI_API_KEY });
const enabled = () => !!E.GNANI_API_KEY;
fs.mkdirSync(CACHE, { recursive: true });
let idx = {}; try { idx = JSON.parse(fs.readFileSync(INDEX, 'utf8')); } catch {}
const saveIdx = () => fs.writeFileSync(INDEX, JSON.stringify(idx, null, 1));

// Voices: Timbre v3.0 voices speak all 10 languages. Override per role via env.
const MODEL = E.GNANI_TTS_MODEL || 'timbre-v3.0';
const VOICE = { aasha: E.GNANI_VOICE_AASHA || 'Lakshmi', elder: E.GNANI_VOICE_ELDER || 'Avinash' };
const err = (code, msg) => Object.assign(new Error(msg || code), { code });

// STT: multipart WAV. The API returns no confidence score, so we derive one from the result (documented in README).
async function stt(buf, langs = 'te-IN,hi-IN,en-IN') {
  if (!enabled()) throw err('key-missing');
  const fd = new FormData();
  fd.append('audio_file', new Blob([buf], { type: 'audio/wav' }), 'speech.wav');
  fd.append('model', 'prisma-v3.0'); fd.append('language_code', langs); fd.append('format', 'codemix');
  const r = await fetch(BASE + '/stt/v3', { method: 'POST', headers: H(), body: fd, signal: AbortSignal.timeout(8000) });
  const j = await r.json().catch(() => ({}));
  if (!r.ok || j.success === false) throw err('upstream', `STT ${r.status} ${j.error?.type || j.detail?.error_code || ''}`);
  const text = (j.transcript || '').trim(); let confidence = 0.85;
  if (!text) confidence = 0; else if (text.length < 3) confidence = 0.4; else if (j.truncated) confidence = 0.6;
  return { text, confidence, lang: j.detected_language_code || '' };
}

const key = (lang, role, text) => `${lang}|${role}|${text}`;
async function tts(text, lang = 'auto', role = 'aasha') {
  const k = key(lang, role, text);
  if (idx[k] && fs.existsSync(path.join(CACHE, idx[k]))) return { file: idx[k], cached: true, buf: fs.readFileSync(path.join(CACHE, idx[k])) };
  if (!enabled()) throw err('key-missing');
  const r = await fetch(BASE + '/api/v1/tts/inference', {
    method: 'POST', headers: { ...H(), 'Content-Type': 'application/json' }, signal: AbortSignal.timeout(10000),
    body: JSON.stringify({ text, model: MODEL, voice: VOICE[role] || VOICE.aasha, language: lang, speed: role === 'elder' ? 0.9 : 0.95,
      audio_config: { sample_rate: 24000, num_channels: 1, sample_width: 2, container: 'mp3', bitrate: '64k' } })
  });
  if (!r.ok) throw err('upstream', 'TTS ' + r.status);
  const buf = Buffer.from(await r.arrayBuffer());
  const file = crypto.createHash('sha1').update(k).digest('hex').slice(0, 16) + '.mp3';
  fs.writeFileSync(path.join(CACHE, file), buf); idx[k] = file; saveIdx();
  return { file, cached: false, buf };
}

async function llm(text, langName) {
  if (!enabled()) throw err('key-missing');
  const r = await fetch(BASE + '/v1/chat/completions', {
    method: 'POST', headers: { ...H(), 'Content-Type': 'application/json' }, signal: AbortSignal.timeout(8000),
    body: JSON.stringify({ model: 'evon-v3.5', reasoning_effort: 'none', temperature: 0.5, max_tokens: 150,
      messages: [{ role: 'system', content: `You are Aasha, a warm companion for an elderly Indian person. Reply in ${langName} in at most 2 short, simple sentences. Never give medical diagnoses.` }, { role: 'user', content: text }] })
  });
  const j = await r.json(); if (!r.ok) throw err('upstream', 'LLM ' + r.status);
  return j.choices?.[0]?.message?.content || '';
}
module.exports = { enabled, stt, tts, llm, idx };
