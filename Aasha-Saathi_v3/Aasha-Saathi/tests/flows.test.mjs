import test from 'node:test';
import assert from 'node:assert/strict';
import { setup, locales } from './helpers.mjs';

test('greeting always replies in the chosen language', async () => {
  for (const lang of ['te', 'hi', 'en']) {
    const x = setup(lang);
    await x.say('Aasha, good morning');
    assert.equal(x.spoken.at(-1), x.lang.greeting.replace('{name}', x.store.profile.name));
  }
});

test('low mood is logged and music is offered', async () => {
  const x = setup('en');
  await x.say('good morning'); await x.say('I am tired and alone');
  assert.equal(x.store.summary().mood, 'low');
  assert.equal(x.spoken.at(-1), x.lang.moodLow);
  await x.say('yes');
  assert.deepEqual(x.played, ['bhajan']);
});

test('silence: 8 seconds, one gentle prompt, then quiet', async () => {
  const x = setup('en');
  x.controller.startListening();
  await x.clock.advance(7999); assert.equal(x.spoken.length, 0);
  await x.clock.advance(1); assert.deepEqual(x.spoken, [x.lang.silence]);
  await x.clock.advance(60000); assert.equal(x.spoken.length, 1);
});

test('reminder confirmed', async () => {
  const x = setup('hi');
  await x.controller.startReminder(x.store.profile.medicines[0]);
  await x.say('Yes, taken');
  assert.equal(x.store.doseStatus('m1'), 'taken');
  await x.clock.advance(60000);
  assert.equal(x.logs('missed_dose').length, 0);
});

test('no reply: repeat once at 20 s, missed at 40 s, both guardians noted', async () => {
  const x = setup('hi');
  await x.controller.startReminder(x.store.profile.medicines[0]);
  await x.clock.advance(20000);
  assert.equal(x.spoken.filter((t) => t.includes('BP')).length, 2);
  assert.equal(x.store.doseStatus('m1'), 'pending');
  await x.clock.advance(20000);
  assert.equal(x.store.doseStatus('m1'), 'missed');
  assert.equal(x.logs('missed_dose').length, 2);
});

test('mixed-language confirmation works without an active reminder', async () => {
  const x = setup('te');
  await x.say('Aasha, naa BP tablet teesukunna');
  assert.equal(x.store.doseStatus('m1'), 'taken');
  assert.equal(x.spoken.at(-1), x.lang.medTaken.replace('{medicine}', 'BP'));
});

test('scheduled tick fires due dose; an ignored subject change is followed up', async () => {
  const x = setup('en');
  await x.clock.advance(61 * 60000); // 08:01
  await x.controller.tick();
  assert.equal(x.controller.state.name, 'reminder');
  await x.say('play bhajan');
  await x.clock.advance(11 * 60000);
  await x.controller.tick();
  assert.equal(x.controller.state.name, 'reminder');
  await x.clock.advance(20000);
  assert.equal(x.store.doseStatus('m1'), 'missed');
});

test('"not yet" is asked again once, then recorded as missed', async () => {
  const x = setup('en');
  await x.controller.startReminder(x.store.profile.medicines[0]);
  await x.say('not yet');
  assert.equal(x.store.doseStatus('m1'), 'not_yet');
  await x.clock.advance(10 * 60000); await x.controller.tick();
  await x.say('not yet');
  assert.equal(x.store.doseStatus('m1'), 'missed');
});

test('low confidence asks to repeat, then offers the numbered menu', async () => {
  const x = setup('en');
  await x.say('mumble', { confidence: 0.3 });
  assert.equal(x.spoken.at(-1), x.lang.unclear);
  await x.say('mumble', { confidence: 0.2 });
  assert.equal(x.spoken.at(-1), x.lang.menu);
  await x.say('two');
  assert.deepEqual(x.played, ['bhajan']);
});

test('medium confidence confirms before acting; "no" does nothing', async () => {
  const x = setup('en');
  await x.say('play bhajan', { confidence: 0.6 });
  assert.equal(x.controller.state.name, 'confirm'); assert.deepEqual(x.played, []);
  await x.say('yes');
  assert.deepEqual(x.played, ['bhajan']);
  const y = setup('en');
  await y.say('naa BP tablet teesukunna', { confidence: 0.6 }); await y.say('no');
  assert.equal(y.store.doseStatus('m1'), null);
});

test('voice scam check and shared text warn and notify, without storing digits', async () => {
  const x = setup('te');
  await x.say('check this message');
  assert.equal(x.controller.state.name, 'awaitScam');
  await x.say('Your account is blocked, send OTP 123456 to help desk');
  assert.equal(x.spoken.at(-1), x.lang.scamWarn);
  assert.equal(x.logs('scam_alert').length, 2);
  assert.ok(!JSON.stringify(x.store.data).includes('123456'));
  assert.equal(x.store.list('emergency').length, 0);
  await x.say('I fell down. KYC', { source: 'share' });
  assert.equal(x.store.list('emergency').length, 0, 'shared text must never start an emergency');
});

test('emergency: yes gives a five-second countdown, then simulated call and two alerts', async () => {
  const x = setup('hi');
  await x.say('seene mein dard hai');
  assert.equal(x.spoken.at(-1), x.lang.emAsk);
  await x.say('हाँ');
  assert.equal(x.controller.state.left, 5);
  await x.clock.advance(4999); assert.equal(x.logs('call_simulated').length, 0);
  await x.clock.advance(1);
  assert.equal(x.logs('call_simulated').length, 1);
  assert.equal(x.logs('alert_simulated').length, 2);
  assert.match(x.logs('alert_simulated')[0].detail, /SIMULATED.*Location: not available/);
});

test('emergency: no reply for 10 s after a danger phrase starts the countdown', async () => {
  const x = setup('te');
  await x.say('naaku kallu tirugutunnayi');
  await x.clock.advance(9999); assert.equal(x.controller.state.name, 'emergencyAsk');
  await x.clock.advance(1); assert.equal(x.controller.state.name, 'countdown');
  await x.clock.advance(5000); assert.equal(x.logs('alert_simulated').length, 2);
});

test('emergency: silence alone never starts anything', async () => {
  const x = setup('en');
  x.controller.startListening(); await x.clock.advance(120000);
  assert.equal(x.store.list('emergency').length, 0);
});

test('emergency: clear no cancels; doubtful no does not; cancel works in countdown', async () => {
  const a = setup('en'); await a.say('chest pain'); await a.say('no');
  assert.equal(a.store.list('emergency')[0].status, 'cancelled');
  const b = setup('en'); await b.say('chest pain'); await b.say('no', { confidence: 0.4 });
  assert.equal(b.controller.state.name, 'countdown');
  await b.clock.advance(2000); await b.say('cancel'); await b.clock.advance(10000);
  assert.equal(b.logs('call_simulated').length, 0);
});

test('emergency: even unclear speech with a danger phrase gets the question', async () => {
  const x = setup('en'); await x.say('chest pain', { confidence: 0.2 });
  assert.equal(x.controller.state.name, 'emergencyAsk');
});

test('API failure and offline do not touch emergency detection (no network used)', async () => {
  const real = globalThis.fetch; globalThis.fetch = () => { throw new Error('network used'); };
  try { const x = setup('hi'); await x.say('मैं गिर गई'); assert.equal(x.controller.state.name, 'emergencyAsk'); } finally { globalThis.fetch = real; }
});

test('Quran has no audio and "another one" stays with the Quran', async () => {
  const x = setup('en'); await x.say('read a quran passage'); await x.say('another one');
  assert.deepEqual(x.played, ['quran', 'quran']);
});

test('end to end in each language: dashboard data comes from real events', async () => {
  for (const lang of ['te', 'hi', 'en']) {
    const x = setup(lang);
    await x.say('Aasha, good morning'); await x.say('I am fine');
    await x.controller.startReminder(x.store.profile.medicines[0]); await x.say('Yes, taken');
    await x.say('check this message KYC update bit.ly/x share OTP');
    await x.say('chest pain'); await x.say(locales[lang].keywords.yes[0]); await x.clock.advance(5000);
    const s = x.store.summary();
    assert.deepEqual([s.taken, s.missed, s.mood, s.scams, s.emergencies], [1, 0, 'good', 1, 1], lang);
    assert.ok(x.controller.sendSummary().length > 20);
  }
});

test('countdown: the mic stays closed while the app is speaking', async () => {
  const x = setup('te');
  let finish; let listens = 0;
  await x.say('chest pain');
  x.controller.io.speak = () => new Promise((resolve) => { finish = resolve; });
  x.controller.io.listen = () => { listens += 1; };
  const pending = x.controller.startCountdown('confirmed');
  assert.equal(listens, 0);
  finish(); await pending;
  assert.equal(listens, 1);
});

test('the countdown prompt contains no word that would cancel it', async () => {
  const { buildDictionary, matches, yesNo } = await import('../web/js/core/nlu.js');
  const dict = buildDictionary(locales);
  for (const lang of ['te', 'hi', 'en']) assert.notEqual(yesNo(matches(locales[lang].strings.emCountdown, dict)), 'no', lang);
});
