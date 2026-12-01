import { Store, memoryBackend } from './core/store.js';
import { Controller } from './core/controller.js';
import { LocalVoiceProvider, GnaniVoiceProvider, DemoVoiceProvider, VoiceRouter } from './voice/providers.js';
import { el } from './ui/dom.js';
import { screens } from './ui/screens.js';
import { setupView } from './ui/setup-view.js';
import { demoPanel } from './ui/demo-panel.js';

const $ = (id) => document.getElementById(id);
const json = async (url) => (await fetch(url)).json();

function storageBackend() {
  try { localStorage.setItem('aasha.probe', '1'); localStorage.removeItem('aasha.probe'); return localStorage; } catch { return memoryBackend(); }
}

async function boot() {
  const codes = await json('assets/locales/index.json');
  const locales = Object.fromEntries(await Promise.all(codes.map(async (c) => [c, await json(`assets/locales/${c}.json`)])));
  const content = await json('assets/content.json');
  const store = new Store(storageBackend());
  const ui = { screen: 'home', view: {}, mic: 'idle', offlineSim: false, caption: '' };
  const audio = new Audio();
  const demo = new DemoVoiceProvider();
  const isOnline = () => navigator.onLine && !ui.offlineSim;
  let controller;
  const router = new VoiceRouter({
    gnani: new GnaniVoiceProvider(window),
    local: new LocalVoiceProvider(window),
    isOnline,
    onFallback: async () => {
      if (controller.slowSaid) return;
      await controller.noteSlow();
      setCaption(controller.t('slow'));
      await router.local.speak(controller.t('slow'), speechLang());
    },
  });

  const speechLang = () => locales[controller.lang].meta.speech;
  const setCaption = (text) => { ui.caption = text; $('caption').textContent = text; };
  const setMic = (mic) => { ui.mic = mic; render(); };

  const voiceCallbacks = {
    onSpeech: () => controller.heardSpeech(),
    onResult: (result) => { setMic('idle'); return controller.handle(result); },
    onSilence: () => setMic('idle'), // the controller's 8 s timer decides what to say
    onRetry: async () => { setCaption(controller.t('unclear')); await router.local.speak(ui.caption, speechLang()); listen(); },
    onError: (code) => {
      setMic('idle');
      if (code !== 'aborted') $('hint').textContent = controller.t('noMic');
    },
  };

  function listen() {
    demo.listen(speechLang(), voiceCallbacks);
    if (ui.demoOpen || document.hidden) return; // demo panel open: no microphone needed
    ui.mic = 'listening';
    render();
    router.listen(speechLang(), voiceCallbacks);
  }

  const io = {
    async speak(text) {
      router.stop();
      ui.mic = 'speaking';
      setCaption(text);
      render();
      await router.speak(text, speechLang());
      if (ui.mic === 'speaking') setMic('idle');
    },
    show(screen, view = {}) { ui.screen = screen; ui.view = view; render(); window.scrollTo(0, 0); },
    listen,
    stopListening() { router.stop(); if (ui.mic === 'listening') setMic('idle'); },
    play(id) { const src = content[id].audio; if (src) { audio.src = src; audio.play().catch(() => {}); } },
    stopAudio() { audio.pause(); audio.currentTime = 0; },
    locate: () => new Promise((resolve) => {
      if (!navigator.geolocation) return resolve(null);
      const limit = setTimeout(() => resolve(null), 3000);
      navigator.geolocation.getCurrentPosition(
        (p) => { clearTimeout(limit); resolve(`${p.coords.latitude.toFixed(4)}, ${p.coords.longitude.toFixed(4)}`); },
        () => { clearTimeout(limit); resolve(null); }, { timeout: 2500, maximumAge: 300000 });
      return undefined;
    }),
    notify(title, body) {
      if (globalThis.Notification?.permission !== 'granted') return;
      navigator.serviceWorker?.ready.then((r) => r.showNotification(title, { body, icon: 'assets/icons/icon-192.png' })).catch(() => {});
    },
  };
  controller = new Controller({ store, locales, io });

  const context = {
    store, controller, locales, content, audio, ui, speechLang,
    t: (key, vars) => controller.t(key, vars),
    go(screen) { router.stop(); ui.mic = 'idle'; io.show(screen); },
    tapMic() { router.cancelSpeech(); $('hint').textContent = ''; controller.startListening(); },
    stopListening() { controller.clearTimer(); io.stopListening(); if (controller.state.name === 'emergencyAsk') controller.startCountdown('no_reply'); },
    micButton() {
      const on = ui.mic === 'listening';
      return el('button', { type: 'button', class: `btn mic-small ${on ? 'on' : ''}`, onclick: () => (on ? context.stopListening() : context.tapMic()) },
        `🎤 ${controller.t(on ? 'stopListening' : 'tapToSpeak')}`);
    },
    answer(intent, medicine) {
      if (controller.state.name !== 'reminder') controller.setState('reminder', { medicine, attempt: 1 });
      controller.run(intent, { found: new Set(), text: '' }, controller.state);
    },
    openSetup: () => openSetup(store.profile),
    clearData() {
      if (!confirm(controller.t('clearData'))) return;
      controller.reset(); store.clear(); router.stop(); audio.pause(); setCaption(''); openSetup(null);
    },
    inject(text, extra) { router.stop(); router.cancelSpeech(); ui.mic = 'idle'; demo.listen(speechLang(), voiceCallbacks); return demo.inject(text, extra); },
    startDemoReminder() {
      const meds = store.profile.medicines;
      return controller.startReminder(meds.find((m) => store.doseStatus(m.id) !== 'taken') ?? meds[0]);
    },
    simulateFailure() { controller.slowSaid = false; router.simulateFailure = true; return io.speak(controller.t('silence')); },
    toggleOffline() { ui.offlineSim = !ui.offlineSim; render(); },
    setLanguage(code) { controller.reset(); store.saveProfile({ ...store.profile, language: code }); setCaption(''); io.show('home'); },
    toggleDemo(open = !ui.demoOpen) {
      ui.demoOpen = open;
      if (open) io.stopListening();
      $('demo-root').replaceChildren(...(open ? [demoPanel(context)] : []));
      document.body.classList.toggle('demo-open', open);
    },
  };

  function render() {
    if (!store.profile) return;
    const keepPaste = $('paste')?.value;
    $('screen').replaceChildren(...screens[ui.screen](context, ui.view).filter(Boolean));
    if (keepPaste && $('paste')) $('paste').value = keepPaste;
    $('screen').dataset.screen = ui.screen;
    document.documentElement.lang = controller.lang;
    $('brand').textContent = controller.t('appName');
    $('demo-tag').textContent = controller.t('demoMode');
    $('status').textContent = ui.mic === 'idle' ? '' : controller.t(ui.mic);
    const notes = [];
    if (!isOnline()) notes.push(controller.t('offline'));
    if (!router.gnaniConfigured) notes.push(controller.t('keyMissing'));
    $('banner').textContent = notes.join(' ');
  }

  function openSetup(existing) {
    controller.clearTimer();
    router.stop();
    $('setup-root').replaceChildren(setupView(locales, existing, (profile) => {
      controller.reset();
      store.saveProfile(profile);
      $('setup-root').replaceChildren();
      io.show('home');
      controller.greet();
    }, () => $('setup-root').replaceChildren()));
  }

  // Long-press the logo (or press Enter on it twice quickly) to open the demo panel.
  let press;
  const logo = $('logo');
  logo.addEventListener('pointerdown', () => { press = setTimeout(() => context.toggleDemo(), 700); });
  ['pointerup', 'pointerleave', 'pointercancel'].forEach((e) => logo.addEventListener(e, () => clearTimeout(press)));
  logo.addEventListener('contextmenu', (e) => e.preventDefault());
  logo.addEventListener('dblclick', () => context.toggleDemo());

  window.addEventListener('online', render);
  window.addEventListener('offline', render);
  document.addEventListener('visibilitychange', () => { if (document.hidden) io.stopListening(); });
  setInterval(() => { if (!$('setup-root').childElementCount) controller.tick(); }, 10000);
  navigator.wakeLock?.request('screen').catch(() => {});
  navigator.serviceWorker?.register('sw.js').catch(() => {});

  const params = new URLSearchParams(location.search);
  const shared = [params.get('title'), params.get('text'), params.get('url')].filter(Boolean).join(' ');
  if (shared) history.replaceState(null, '', location.pathname);

  try { router.gnaniConfigured = Boolean((await json('/api/config')).gnani_configured); } catch { router.gnaniConfigured = false; }

  if (params.has('demo')) context.toggleDemo(true);
  if (!store.profile) openSetup(null);
  else if (shared) { render(); controller.checkMessage(shared, 'share'); }
  else { render(); controller.greet(); }
  document.body.dataset.ready = 'true';
}

boot().catch((err) => {
  console.error(err);
  document.getElementById('caption').textContent = 'Aasha Saathi could not start. Please reload.';
});
