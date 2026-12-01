import test from 'node:test';
import assert from 'node:assert/strict';
import { DemoVoiceProvider, GnaniVoiceProvider, VoiceRouter, encodeWav, API_TIMEOUT_MS } from '../web/js/voice/providers.js';

const local = () => ({ spoken: [], canListen: () => true, listen() {}, stop() {}, cancelSpeech() {}, async speak(t) { this.spoken.push(t); } });

test('demo provider delivers injected sentences through the same callback', () => {
  const demo = new DemoVoiceProvider(); let got;
  demo.listen('te-IN', { onResult: (r) => { got = r; } }); demo.inject('chest pain');
  assert.deepEqual([got.text, got.source], ['chest pain', 'demo']);
});

test('API error falls back to the device voice', async () => {
  const device = local(); let reason;
  const gnani = { cancelSpeech() {}, stop() {}, speak: async () => { throw new Error('HTTP 503'); } };
  const router = new VoiceRouter({ gnani, local: device, isOnline: () => true, onFallback: (r) => { reason = r; } });
  router.gnaniConfigured = true;
  await router.speak('hello', 'en-IN');
  assert.deepEqual([device.spoken, reason], [['hello'], 'HTTP 503']);
  assert.equal(router.useGnani(), false, 'stays on device for a while');
});

test('missing key and offline go straight to the device', () => {
  const router = new VoiceRouter({ gnani: {}, local: {}, isOnline: () => true });
  assert.equal(router.useGnani(), false);
  router.gnaniConfigured = true; assert.equal(router.useGnani(), true);
  router.isOnline = () => false; assert.equal(router.useGnani(), false);
});

test('a slow API is abandoned after three seconds', async () => {
  const slow = (url, { signal }) => new Promise((_, reject) => signal.addEventListener('abort', () => reject(new Error('aborted'))));
  const started = Date.now();
  await assert.rejects(new GnaniVoiceProvider({}, slow).speak('hi', 'hi-IN'), /aborted/);
  const took = Date.now() - started;
  assert.ok(took >= API_TIMEOUT_MS - 50 && took < API_TIMEOUT_MS + 1000, String(took));
});

test('WAV header is valid 16 kHz mono', () => {
  const view = new DataView(encodeWav(new Float32Array(160), 16000));
  assert.equal(view.byteLength, 44 + 320);
  assert.deepEqual([view.getUint32(24, true), view.getUint16(22, true), view.getUint16(34, true)], [16000, 1, 16]);
});
