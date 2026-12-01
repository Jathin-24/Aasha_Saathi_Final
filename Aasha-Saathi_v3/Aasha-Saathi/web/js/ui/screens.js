// The five screens. Each is a pure render of (context, view).
import { el } from './dom.js';
import { dayKey } from '../core/store.js';

const button = (label, onclick, cls = '', id) => el('button', { type: 'button', class: `btn ${cls}`, onclick, id }, label);
const homeButton = (c) => button(c.t('home'), () => c.go('home'), 'ghost', 'btn-home');

function player(c, trackId) {
  const track = c.content[trackId];
  return el('section', { class: 'card', id: 'player' },
    el('h2', {}, track.title),
    el('div', { lang: track.lang, dir: track.dir }, track.lines.map((l) => el('p', { class: 'verse' }, l))),
    el('p', { class: 'note' }, c.t(track.note)),
    el('div', { class: 'row' },
      track.audio && button(c.t('playBtn'), () => c.audio.play()),
      track.audio && button(c.t('pauseBtn'), () => c.audio.pause()),
      button(c.t('stopBtn'), () => c.controller.stopAudio(), 'ghost')));
}

export function home(c, view) {
  const listening = c.ui.mic === 'listening';
  return [
    view.track && player(c, view.track),
    el('button', { type: 'button', id: 'mic', class: `mic ${listening ? 'on' : ''}`, 'aria-label': c.t(listening ? 'stopListening' : 'tapToSpeak'),
      onclick: () => (listening ? c.stopListening() : c.tapMic()) }, el('span', { 'aria-hidden': 'true' }, listening ? '■' : '🎤')),
    el('p', { class: 'mic-label' }, c.t(listening ? 'stopListening' : 'tapToSpeak')),
    button(c.t('dashboardTitle'), () => c.go('dashboard'), 'ghost small', 'btn-dashboard'),
  ];
}

export function medicine(c, view) {
  const meds = c.store.profile.medicines;
  const focus = view.medicine ?? meds[0];
  const status = c.store.doseStatus(focus.id);
  return [
    el('h1', {}, c.t('medicineTitle')),
    el('section', { class: 'card center' },
      el('p', { class: 'huge' }, focus.name), el('p', { class: 'big' }, focus.time),
      focus.category && el('p', {}, focus.category),
      status && el('p', { class: `badge s-${status}`, id: 'dose-status' }, c.t(`status_${status}`))),
    el('div', { class: 'row' },
      button(c.t('takenBtn'), () => c.answer('taken', focus), 'ok', 'btn-taken'),
      button(c.t('notYetBtn'), () => c.answer('not_taken', focus), 'warn', 'btn-notyet')),
    c.micButton(), homeButton(c),
  ];
}

export function scam(c, view) {
  const input = el('textarea', { id: 'paste', rows: 3, 'aria-label': c.t('pasteHint'), placeholder: c.t('pasteHint') });
  const r = view.result;
  return [
    el('h1', {}, c.t('scamTitle')),
    r && el('section', { class: `card risk-${r.risk}`, id: 'scam-result' },
      el('p', { class: 'huge' }, c.t(`risk_${r.risk}`)),
      el('ul', {}, r.reasons.map((id) => el('li', {}, c.t(`reason_${id}`)))),
      el('p', { class: 'excerpt' }, view.excerpt)),
    input,
    button(c.t('checkBtn'), () => input.value.trim() && c.controller.handle({ text: input.value, source: 'paste' }), 'ok', 'btn-check'),
    c.micButton(), homeButton(c),
  ];
}

export function emergency(c, view) {
  const call = el('a', { class: 'btn danger', href: 'tel:112' }, c.t('call112'));
  if (view.phase === 'sent') {
    const sent = c.store.list('activity').filter((a) => /^(call|alert)_simulated$/.test(a.kind)).slice(-3);
    return [el('h1', {}, c.t('emergencyTitle')), el('p', { class: 'demo-tag' }, c.t('demoMode')),
      el('ul', { class: 'card', id: 'sim-actions' }, sent.map((a) => el('li', {}, a.detail))), call, homeButton(c)];
  }
  return [
    el('h1', {}, c.t('emergencyTitle')),
    view.phase === 'countdown'
      ? el('p', { class: 'count', id: 'countdown', role: 'timer' }, String(view.left))
      : el('div', { class: 'row' },
        button(c.t('yes'), () => c.controller.startCountdown('confirmed'), 'danger', 'btn-em-yes'),
        button(c.t('no'), () => c.controller.cancelEmergency(), 'ok', 'btn-em-no')),
    view.phase === 'countdown' && button(c.t('cancel'), () => c.controller.cancelEmergency(), 'ok tall', 'btn-cancel'),
    c.micButton(), call,
  ];
}

export function dashboard(c) {
  const { store } = c;
  const p = store.profile;
  const s = store.summary();
  const when = (ms) => new Date(ms).toLocaleString(c.speechLang(), { dateStyle: 'short', timeStyle: 'short' });
  const section = (title, rows, id) => el('section', { class: 'card', id }, el('h2', {}, title),
    rows.length ? el('ul', {}, rows.slice(-20).reverse().map((r) => el('li', {}, r))) : el('p', {}, c.t('none')));
  const summaryText = c.t('summaryLine', { ...s, mood: s.mood ? c.t(`mood_${s.mood}`) : '-' });
  return [
    el('h1', {}, c.t('dashboardTitle')),
    el('p', {}, `${p.name} · ${c.locales[p.language].meta.name}`),
    p.sample && el('p', { class: 'badge' }, c.t('sampleBadge')),
    el('p', {}, `${c.t('lastActivity')}: ${s.lastActivity ? when(s.lastActivity) : '-'}`),
    el('section', { class: 'card', id: 'summary' }, el('h2', {}, `${c.t('summary')} (${dayKey(store.now())})`), el('p', {}, summaryText),
      button('WhatsApp (Demo)', () => { c.controller.sendSummary(); c.go('dashboard'); }, 'small', 'btn-summary')),
    section(c.t('schedule'), p.medicines.map((m) => el('span', {}, `${m.time} · ${m.name} · ${c.t(`status_${store.doseStatus(m.id) ?? 'pending'}`)} `,
      button(c.t('testReminder'), () => c.controller.startReminder(m), 'small'))).reverse(), 'd-schedule'),
    section(c.t('doses'), store.list('medicine').map((d) => `${d.day} ${d.time} · ${d.name} · ${c.t(`status_${d.status}`)}`), 'd-doses'),
    section(c.t('moods'), store.list('mood').map((m) => `${when(m.at)} · ${c.t(`mood_${m.mood}`)}`), 'd-moods'),
    section(c.t('scams'), store.list('scam').filter((x) => x.flagged).map((x) => `${when(x.at)} · ${c.t(`risk_${x.risk}`)} · ${x.reasons.map((r) => c.t(`reason_${r}`)).join(', ')}`), 'd-scams'),
    section(c.t('emergencies'), store.list('emergency').map((e) => `${when(e.at)} · ${c.t(`status_${e.status}`)}`), 'd-emergencies'),
    section(c.t('activity'), store.list('activity').map((a) => `${when(a.at)} · ${a.detail}`), 'd-activity'),
    el('div', { class: 'row' },
      button(c.t('editSetup'), () => c.openSetup(), 'ghost', 'btn-edit'),
      button(c.t('allowNotify'), () => globalThis.Notification?.requestPermission(), 'ghost'),
      button(c.t('clearData'), () => c.clearData(), 'ghost')),
    homeButton(c),
  ];
}

export const screens = { home, medicine, scam, emergency, dashboard };
