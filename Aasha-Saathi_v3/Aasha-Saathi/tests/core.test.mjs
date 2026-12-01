import test from 'node:test';
import assert from 'node:assert/strict';
import { buildDictionary, matches, emergencyType, detectIntent, detectMood, yesNo, band } from '../web/js/core/nlu.js';
import { analyzeMessage, redact } from '../web/js/core/scam.js';
import { Store } from '../web/js/core/store.js';
import { validateProfile, sampleProfile } from '../web/js/core/setup.js';
import { locales } from './helpers.mjs';

const dict = buildDictionary(locales);
const intent = (t) => detectIntent(matches(t, dict));

test('localization: every language has the same keys and placeholders', () => {
  const holes = (s) => (s.match(/\{\w+\}/g) ?? []).sort().join();
  for (const lang of ['te', 'hi']) {
    assert.deepEqual(Object.keys(locales[lang].strings).sort(), Object.keys(locales.en.strings).sort());
    assert.deepEqual(Object.keys(locales[lang].keywords).sort(), Object.keys(locales.en.keywords).sort());
  }
  // The Telugu and Hindi greeting and reminder use "amma" instead of a name.
  for (const [key, en] of Object.entries(locales.en.strings)) {
    if (key === 'greeting') continue;
    for (const lang of ['te', 'hi']) assert.equal(holes(locales[lang].strings[key]), holes(en), `${lang}.${key}`);
  }
});

test('intents work in three languages and mixed sentences', () => {
  for (const [text, expected] of [
    ['Aasha, good morning.', 'greeting'], ['ఆశా, శుభోదయం', 'greeting'], ['आशा, सुप्रभात', 'greeting'],
    ['Aasha, naa BP tablet teesukunna', 'taken'], ['Yes, taken', 'taken'], ['हाँ ले ली', 'taken'], ['అవును వేసుకున్నాను', 'taken'],
    ['I have not taken it', 'not_taken'], ['nenu tablet teesukoledu', 'not_taken'], ['अभी नहीं ली', 'not_taken'],
    ['Play Hanuman Chalisa', 'chalisa'], ['Aasha, Hanuman Chalisa sunao', 'chalisa'], ['Read a Gita verse', 'gita'],
    ['खुरान नहीं, कुरान पढ़ो', 'quran'], ['భజన పెట్టు', 'music'], ['stop music', 'stop_audio'], ['check this message', 'check'],
  ]) assert.equal(intent(text), expected, text);
});

test('emergency phrases in all three languages', () => {
  for (const text of ['I have chest pain', 'I am feeling dizzy', 'I fell down', "I can't breathe", 'my speech is slurred speech',
    'ఛాతీ నొప్పి వస్తోంది', 'naaku gunde noppi', 'కళ్ళు తిరుగుతున్నాయి', 'पडिपోయాను padipoyanu', 'సహాయం',
    'सीने में दर्द है', 'seene mein dard', 'मुझे चक्कर आ रहे हैं', 'मैं गिर गई', 'साँस लेने में तकलीफ़', 'मदद करो']) {
    assert.ok(emergencyType(matches(text, dict)), text);
  }
  for (const text of ['सीने में बहुत दर्द हो रहा है', 'ఛాతీలో చాలా నొప్పిగా ఉంది', 'my chest is really hurting', 'seene mein bahut tez dard']) {
    assert.equal(emergencyType(matches(text, dict)), 'em_chest', text);
  }
  for (const text of ['I fell asleep early', 'good morning', 'play music', 'naa BP tablet teesukunna']) assert.equal(emergencyType(matches(text, dict)), null, text);
});

test('yes, no, unclear, mood and confidence bands', () => {
  for (const [t, a] of [['हाँ', 'yes'], ['అవును', 'yes'], ['नहीं', 'no'], ['వద్దు', 'no'], ['no', 'no'], ['yes no', 'unclear'], ['hmm', 'unclear']]) {
    assert.equal(yesNo(matches(t, dict)), a, t);
  }
  assert.equal(detectMood(matches('I am not feeling well, not well', dict)).mood, 'unwell');
  assert.equal(detectMood(matches('I feel alone', dict)).mood, 'low');
  assert.equal(detectMood(matches('बढ़िया', dict)).mood, 'good');
  assert.equal(detectMood(matches('well it is that', dict), { words: 4, seconds: 8 }).source, 'pace');
  assert.deepEqual([null, 0.49, 0.5, 0.75, 0.76].map(band), ['unknown', 'low', 'medium', 'medium', 'high']);
});

test('scam rules', () => {
  for (const [text, reason] of [['Share your OTP now', 'otp'], ['Update KYC today', 'kyc'], ['Your account will be blocked', 'blocked'],
    ['You have won a lottery', 'lottery'], ['click bit.ly/abc', 'shortlink'], ['enter your ATM PIN', 'credentials'],
    ['send money immediately', 'payment'], ['install AnyDesk', 'remote'], ['మీ ఖాతా బ్లాక్ అవుతుంది', 'blocked'], ['आपका खाता बंद हो जाएगा', 'blocked'],
    ['लॉटरी लगी है', 'lottery'], ['ఓటీపీ చెప్పండి', 'otp']]) {
    assert.ok(analyzeMessage(text).reasons.includes(reason), text);
  }
  const clean = analyzeMessage('Amma, I will reach home at 6. See https://example.com');
  assert.equal(clean.risk, 'unknown');
  assert.equal(clean.spokenKey, 'scamUnsure');
  assert.equal(redact('OTP 482 913 card 4111-1111-1111-1111'), 'OTP •••• card ••••');
});

test('setup validation and persistence across restarts', () => {
  assert.deepEqual(validateProfile(sampleProfile('hi')), []);
  const bad = { ...sampleProfile(), name: '', guardians: ['1', '2'], consent: false };
  assert.deepEqual(validateProfile(bad), ['name', 'guardian1', 'guardian2', 'consent']);
  const map = new Map();
  const backend = { getItem: (k) => map.get(k) ?? null, setItem: (k, v) => map.set(k, v), removeItem: (k) => map.delete(k) };
  const first = new Store(backend);
  first.saveProfile(sampleProfile('hi'));
  first.add('mood', { mood: 'low' });
  const second = new Store(backend);
  assert.equal(second.profile.language, 'hi');
  assert.equal(second.summary().mood, 'low');
  second.clear();
  assert.equal(new Store(backend).profile, null);
});

test('corrupt or blocked storage does not crash the app', () => {
  const store = new Store({ getItem: () => '{bad', setItem: () => { throw new Error('quota'); }, removeItem() {} });
  store.add('mood', { mood: 'good' });
  assert.equal(store.persistent, false);
});
