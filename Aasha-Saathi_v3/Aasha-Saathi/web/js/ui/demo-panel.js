// Hidden testing tool. Samples go through the same VoiceProvider callback as real speech.
import { el } from './dom.js';

export const SAMPLES = [
  ['Telugu greeting', 'ఆశా, శుభోదయం'],
  ['Hindi greeting', 'आशा, सुप्रभात'],
  ['English greeting', 'Aasha, good morning'],
  ['Medicine taken (mixed)', 'Aasha, naa BP tablet teesukunna'],
  ['Medicine: not yet', 'अभी नहीं ली'],
  ['Low mood', 'I am feeling tired and alone'],
  ['Spiritual request', 'Aasha, Hanuman Chalisa sunao'],
  ['Scam message', 'check this message: Dear customer your account will be blocked today. Update KYC at bit.ly/x1 and share OTP'],
  ['Emergency phrase', 'Aasha, seene mein dard hai'],
  ['Emergency: yes', 'हाँ'],
];

export function demoPanel(c) {
  const btn = (label, fn, id) => el('button', { type: 'button', class: 'btn small', id, onclick: fn }, label);
  return el('aside', { class: 'demo-panel', id: 'demo-panel', 'aria-label': 'Testing tool' },
    el('h2', {}, 'Demo panel (testing tool)'),
    el('p', {}, 'Injects sample sentences into the same pipeline as the microphone.'),
    SAMPLES.map(([label, text], i) => btn(label, () => c.inject(text), `demo-${i}`)),
    btn('Start medicine reminder', () => c.startDemoReminder(), 'demo-reminder'),
    btn('No reply: skip the wait', () => c.controller.expireTimer(), 'demo-skip'),
    btn('Low speech confidence (0.3)', () => c.inject('mmm bp ta…', { confidence: 0.3 }), 'demo-lowconf'),
    btn('Medium confidence (0.6)', () => c.inject('play bhajan', { confidence: 0.6 }), 'demo-medconf'),
    btn('Simulate API failure', () => c.simulateFailure(), 'demo-apifail'),
    btn('Toggle offline simulation', () => c.toggleOffline(), 'demo-offline'),
    el('p', {}, 'Reply language: ', ['te', 'hi', 'en'].map((l) => btn(l, () => c.setLanguage(l), `demo-lang-${l}`))),
    btn('Close', () => c.toggleDemo(false), 'demo-close'));
}
