import test from 'node:test'; import assert from 'node:assert'; import fs from 'fs';
const { L } = await import('../public/js/i18n.js');
for (const c of ['en', 'hi', 'te']) L[c] = JSON.parse(fs.readFileSync(`public/i18n/${c}.json`, 'utf8'));
const N = await import('../public/js/nlu.js');
const cases = [['Aasha, naa BP tablet teesukunna','taken'],['chest pain','emergency'],['मुझे चक्कर आ रहे हैं','emergency'],['తల తిరుగుతోంది','emergency'],['main akela hoon','low'],['నాకు అలసటగా, ఒంటరిగా ఉంది','low'],
  ['check this message: x','scam'],['मैसेज चेक: x','scam'],['stop','stop'],['Aasha, good morning','greet'],['हाँ, खा ली','taken'],['అవును, వేసుకున్నాను','taken']];
for (const [t, i] of cases) test(`${i}: ${t}`, () => assert.ok(N.is(t, i)));
test('"I know" is not a no', () => assert.ok(!N.is('I know', 'no')));
test('scam rules', () => assert.deepEqual(N.scan('account blocked, KYC, bit.ly/x OTP').reasons.sort(), ['KYC','OTP','account blocked','short link'].sort()));
test('safe text', () => assert.ok(!N.scan('dinner at 8 tonight amma').flag));
test('all 3 languages have the same string keys', () => { const k = Object.keys(L.en.s).sort().join(); assert.equal(Object.keys(L.hi.s).sort().join(), k); assert.equal(Object.keys(L.te.s).sort().join(), k); });
