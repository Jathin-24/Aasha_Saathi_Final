// The single pipeline used by microphone, share intent, buttons and the demo panel:
// input -> confidence -> normalise -> safety -> intent -> confirm -> act -> store -> reply.
import { matches, buildDictionary, emergencyType, yesNo, detectMood, detectIntent, band } from './nlu.js';
import { analyzeMessage, redact } from './scam.js';
import { dayKey } from './store.js';

export const TIMING = {
  silence: 8000, reminderReply: 20000, emergencyReply: 10000, countdownStep: 1000,
  notYetRetry: 10 * 60000, scamRead: 30000, dueWindowMinutes: 30,
};
const CONFIRMABLE = new Set(['taken', 'not_taken', 'check', 'chalisa', 'gita', 'quran', 'music', 'greeting']);

export class Controller {
  /**
   * @param io {speak(text, lang) -> Promise, show(screen, view), listen(), stopListening(),
   *            play(trackId), stopAudio(), locate() -> Promise<string|null>, notify(title, body)}
   */
  constructor({ store, locales, io, timers = globalThis, timing = TIMING }) {
    Object.assign(this, { store, locales, io, timers, timing });
    this.dict = buildDictionary(locales);
    this.reset();
  }

  reset() {
    this.clearTimer();
    this.state = { name: 'idle' };
    this.fails = 0;
    this.chatTurn = 0;
    this.lastTrack = null;
    this.retries = new Map();
    this.epoch = 0;
  }

  get lang() { return this.store.profile?.language ?? 'en'; }

  t(key, vars = {}) {
    const text = this.locales[this.lang]?.strings[key] ?? this.locales.en.strings[key] ?? key;
    return text.replace(/\{(\w+)\}/g, (_, k) => vars[k] ?? '');
  }

  clearTimer() {
    if (this.timer !== undefined) this.timers.clearTimeout(this.timer);
    this.timer = undefined;
  }

  arm(ms, fn) {
    this.clearTimer();
    this.pendingTimeout = fn;
    this.extended = false;
    this.timer = this.timers.setTimeout(() => { this.timer = undefined; return fn(); }, ms);
  }

  /** The elder has started talking: give them time to finish, but only once per question. */
  heardSpeech() {
    if (this.timer === undefined || this.extended || this.state.name === 'countdown') return;
    const fn = this.pendingTimeout;
    this.arm(this.state.name === 'emergencyAsk' ? this.timing.emergencyReply : 15000, fn);
    this.extended = true;
  }

  /** Demo panel: act as if the current waiting time has run out. */
  expireTimer() {
    if (this.timer === undefined) return undefined;
    this.clearTimer();
    return this.pendingTimeout();
  }

  setState(name, extra = {}) {
    this.clearTimer();
    this.state = { name, ...extra };
    this.epoch += 1;
  }

  /** Caption + speech. Resolves false if the conversation moved on while speaking. */
  async say(key, vars) {
    const mine = this.epoch;
    const text = this.t(key, vars);
    this.store.add('voice', { who: 'aasha', text, key });
    await this.io.speak(text, this.lang);
    return mine === this.epoch;
  }

  /** Ask something, then open the mic and start the reply timer after speech ends. */
  async ask(key, vars, ms, onTimeout) {
    if (!(await this.say(key, vars))) return;
    this.arm(ms, onTimeout);
    this.io.listen();
  }

  /** Called when the app opens or the mic is tapped. */
  startListening() {
    this.io.listen();
    if (this.state.name === 'idle') this.arm(this.timing.silence, () => this.gentlePrompt());
  }

  async gentlePrompt() {
    this.io.stopListening();
    await this.say('silence'); // asked once; no timer is re-armed afterwards
  }

  async handle({ text, confidence = null, pace = null, source = 'voice' }) {
    if (!this.store.profile || !String(text ?? '').trim()) return;
    this.clearTimer();
    this.io.stopListening();
    const found = matches(text, this.dict);
    const level = band(confidence);
    const state = this.state;
    this.store.add('voice', { who: 'elder', text: redact(text), confidence, source });

    // Shared and pasted text is only ever scanned, never treated as a command.
    if (source === 'share' || source === 'paste') return this.checkMessage(text, source);
    if (state.name === 'emergencyAsk') return this.answerEmergency(found, level);
    if (state.name === 'countdown') {
      if (yesNo(found) === 'no' && level !== 'low') return this.cancelEmergency();
      return undefined; // anything else lets the countdown continue
    }

    const scam = analyzeMessage(text);
    // A message being read aloud must not trigger a symptom keyword such as "help".
    const readingMessage = state.name === 'awaitScam' || (found.has('check') && scam.flagged) || scam.risk === 'high';
    const danger = emergencyType(found);
    // Safety comes before the confidence gate: even unclear speech gets the question.
    if (danger && !(readingMessage && danger === 'em_help')) return this.beginEmergency(danger);

    if (level === 'low') return this.lowConfidence();
    this.fails = 0;

    if (state.name === 'awaitScam') return this.checkMessage(text, source);
    if (scam.flagged) return this.checkMessage(text, source);

    if (state.name === 'confirm') {
      const answer = yesNo(found);
      if (answer === 'yes') return this.run(state.intent, state.context, state.previous);
      if (answer === 'no') { this.setState('idle'); return this.say('cancelled'); }
      return this.ask('confirm', { what: this.t(`intent_${state.intent}`) }, this.timing.silence, () => this.gentlePrompt());
    }

    if (state.name === 'menu') {
      if (found.has('one')) return this.askMedicine();
      if (found.has('two')) return this.playTrack('bhajan');
      if (found.has('three')) return this.beginEmergency('em_help');
    }

    let intent = detectIntent(found);
    if (state.name === 'reminder') {
      const answer = yesNo(found);
      if (found.has('not_taken') || answer === 'no') intent = 'not_taken';
      else if (found.has('taken') || answer === 'yes') intent = 'taken';
    }
    if (state.name === 'offer' && !intent && yesNo(found) === 'yes') intent = 'music';
    if (state.name === 'another') {
      if (intent === 'another' || yesNo(found) === 'yes') return this.playTrack(this.nextTrack());
      if (yesNo(found) === 'no') return this.stopAudio();
    }

    const context = { found, pace, text };
    if (level === 'medium' && CONFIRMABLE.has(intent)) {
      this.setState('confirm', { intent, context, previous: state });
      return this.ask('confirm', { what: this.t(`intent_${intent}`) }, this.timing.silence, () => this.gentlePrompt());
    }
    return this.run(intent, context, state);
  }

  run(intent, context, previous) {
    const mood = detectMood(context.found, previous.name === 'awaitMood' ? context.pace : null);
    if (intent === 'taken') return this.markTaken(context.text, previous);
    if (intent === 'not_taken') return this.markNotYet(previous);
    if (intent === 'check') return this.startScamCheck();
    if (['chalisa', 'gita', 'quran'].includes(intent)) return this.playTrack(intent);
    if (intent === 'music') return this.playTrack('bhajan');
    if (intent === 'another') return this.playTrack(this.nextTrack());
    if (intent === 'stop_audio') return this.stopAudio();
    if (mood) return this.logMood(mood);
    if (intent === 'chat' || previous.name === 'chat' || previous.name === 'offer') return this.chat();
    if (intent === 'greeting') return this.greet();
    if (intent === 'med_word') return this.askMedicine();
    this.setState('idle');
    return this.say('fallbackHelp');
  }

  greet() {
    this.io.show('home');
    this.setState('awaitMood');
    return this.ask('greeting', { name: this.store.profile.name }, this.timing.silence, () => this.gentlePrompt());
  }

  logMood({ mood, source }) {
    this.store.add('mood', { mood, source });
    this.io.show('home');
    if (mood === 'low') {
      this.setState('offer');
      return this.ask('moodLow', {}, this.timing.silence, () => this.gentlePrompt());
    }
    this.setState('idle');
    return this.say(mood === 'good' ? 'moodGood' : 'moodUnwell');
  }

  chat() {
    this.setState('chat');
    const key = `chat${(this.chatTurn++ % 3) + 1}`;
    return this.ask(key, {}, this.timing.silence, () => this.gentlePrompt());
  }

  lowConfidence() {
    this.fails += 1;
    // A pending reminder keeps its own deadline so unclear audio cannot cancel it.
    if (this.state.name === 'reminder') {
      const { medicine, attempt } = this.state;
      this.arm(this.timing.reminderReply, () => this.reminderTimeout(medicine, attempt));
    }
    if (this.fails >= 2 && this.state.name !== 'reminder') {
      this.setState('menu');
      return this.ask('menu', {}, this.timing.silence, () => this.gentlePrompt());
    }
    return this.say('unclear').then(() => this.io.listen());
  }

  async noteSlow() {
    if (this.slowSaid) return;
    this.slowSaid = true;
    this.store.log('fallback', this.t('slow'));
  }

  // ---- medicine ----
  startReminder(medicine, attempt = 1) {
    this.setState('reminder', { medicine, attempt });
    this.store.setDose(medicine, 'pending');
    this.io.show('medicine', { medicine });
    this.io.notify(this.t('medicineTitle'), this.t('medReminder', { medicine: medicine.name }));
    return this.ask('medReminder', { medicine: medicine.name }, this.timing.reminderReply,
      () => this.reminderTimeout(medicine, attempt));
  }

  reminderTimeout(medicine, attempt) {
    if (attempt < 2) return this.startReminder(medicine, attempt + 1);
    return this.markMissed(medicine);
  }

  markMissed(medicine) {
    this.setState('idle');
    this.io.stopListening();
    this.store.setDose(medicine, 'missed');
    this.notifyGuardians('missed_dose', medicine.name);
    this.io.show('medicine', { medicine });
    return this.say('medMissed', { medicine: medicine.name });
  }

  openDoses() {
    return this.store.profile.medicines.filter((m) => this.store.doseStatus(m.id) !== 'taken');
  }

  markTaken(text, previous) {
    const open = this.openDoses();
    const named = open.find((m) => ` ${text.toLowerCase()} `.includes(m.name.toLowerCase()));
    const waiting = open.filter((m) => this.store.doseStatus(m.id));
    const medicine = previous.name === 'reminder' ? previous.medicine
      : named ?? (waiting.length === 1 ? waiting[0] : null);
    this.setState('idle');
    if (!medicine) return this.say('medNone');
    this.store.setDose(medicine, 'taken');
    this.io.show('medicine', { medicine });
    return this.say('medTaken', { medicine: medicine.name });
  }

  markNotYet(previous) {
    if (previous.name !== 'reminder') { this.setState('idle'); return this.say('medNone'); }
    const { medicine } = previous;
    this.setState('idle');
    const count = this.retries.get(medicine.id) ?? 0;
    if (count >= 1) return this.markMissed(medicine);
    this.retries.set(medicine.id, count + 1);
    this.store.setDose(medicine, 'not_yet');
    this.io.show('medicine', { medicine });
    return this.say('medNotYet');
  }

  askMedicine() {
    const medicine = this.openDoses()[0];
    if (medicine) return this.startReminder(medicine);
    this.setState('idle');
    return this.say('medNone');
  }

  /** Called every few seconds while the app is open. */
  tick() {
    // Only a live reminder or emergency blocks reminders; chat or music never does.
    if (!this.store.profile || ['reminder', 'emergencyAsk', 'countdown'].includes(this.state.name)) return undefined;
    const now = this.store.now();
    // Follow up any dose left open (said "not yet", changed subject, or app reloaded).
    const stale = this.store.profile.medicines.find((m) => {
      const row = this.store.list('medicine').find((e) => e.medicineId === m.id && e.day === dayKey(now));
      return row && ['pending', 'not_yet'].includes(row.status) && now - row.at >= this.timing.notYetRetry;
    });
    if (stale) return this.startReminder(stale, 2);
    const date = new Date(now);
    const minutes = date.getHours() * 60 + date.getMinutes();
    const due = this.store.profile.medicines.find((m) => {
      const [h, min] = m.time.split(':').map(Number);
      const late = minutes - (h * 60 + min);
      return late >= 0 && late <= this.timing.dueWindowMinutes && !this.store.doseStatus(m.id);
    });
    return due ? this.startReminder(due) : undefined;
  }

  // ---- scam ----
  startScamCheck() {
    this.setState('awaitScam');
    this.io.show('scam', {});
    return this.ask('scamAsk', {}, this.timing.scamRead, () => this.gentlePrompt());
  }

  checkMessage(text, source) {
    // Never interrupt an active emergency.
    if (this.state.name === 'emergencyAsk' || this.state.name === 'countdown') return undefined;
    const result = analyzeMessage(text);
    this.setState('idle');
    this.store.add('scam', { ...result, source, excerpt: redact(text), day: dayKey(this.store.now()) });
    if (result.flagged) this.notifyGuardians('scam_alert', result.reasons.join(', '));
    this.io.show('scam', { result, excerpt: redact(text) });
    return this.say(result.spokenKey);
  }

  // ---- emergency ----
  beginEmergency(type) {
    this.io.stopAudio();
    const row = this.store.add('emergency', { trigger: type, status: 'pending' });
    this.setState('emergencyAsk', { eventId: row.id });
    this.io.show('emergency', { phase: 'ask' });
    // Silence escalates only because a danger phrase was already heard.
    return this.ask('emAsk', {}, this.timing.emergencyReply, () => this.startCountdown('no_reply'));
  }

  answerEmergency(found, level) {
    const answer = yesNo(found);
    // Only a clearly heard "no" cancels. Anything doubtful goes to the cancellable countdown.
    if (answer === 'no' && level !== 'low' && level !== 'medium') return this.cancelEmergency();
    return this.startCountdown(answer === 'yes' ? 'confirmed' : 'unclear_reply');
  }

  startCountdown(reason) {
    if (this.state.name !== 'emergencyAsk') return undefined;
    const { eventId } = this.state;
    this.setState('countdown', { eventId, left: 5 });
    this.store.update('emergency', eventId, { reason });
    this.io.show('emergency', { phase: 'countdown', left: 5 });
    // The clock starts immediately; it does not wait for speech to finish.
    this.arm(this.timing.countdownStep, () => this.countdownStep());
    // Open the mic only after the prompt ends. The prompt itself says "no", so a
    // live mic would hear the app and cancel the alert.
    return this.say('emCountdown').then((current) => { if (current) this.io.listen(); });
  }

  countdownStep() {
    if (this.state.name !== 'countdown') return undefined;
    this.state.left -= 1;
    if (this.state.left <= 0) return this.sendAlert();
    this.io.show('emergency', { phase: 'countdown', left: this.state.left });
    this.arm(this.timing.countdownStep, () => this.countdownStep());
    return undefined;
  }

  async sendAlert() {
    const { eventId } = this.state;
    const { emergencyNumber, guardians } = this.store.profile;
    this.setState('idle');
    this.io.stopListening();
    this.store.update('emergency', eventId, { status: 'alerted' });
    this.store.log('call_simulated', `SIMULATED call to ${emergencyNumber}`);
    this.io.show('emergency', { phase: 'sent' });
    const location = await this.io.locate();
    guardians.forEach((phone) => this.store.log('alert_simulated',
      `SIMULATED emergency alert to ${phone}. Location: ${location ?? 'not available'}`));
    this.io.show('emergency', { phase: 'sent' });
    return this.say('emSent');
  }

  cancelEmergency() {
    if (!['emergencyAsk', 'countdown'].includes(this.state.name)) return undefined;
    this.store.update('emergency', this.state.eventId, { status: 'cancelled' });
    this.setState('idle');
    this.io.stopListening();
    this.io.show('home');
    return this.say('emCancelled');
  }

  notifyGuardians(kind, detail) {
    this.store.profile.guardians.forEach((phone) =>
      this.store.log(kind, `SIMULATED WhatsApp notice to ${phone}: ${detail}`));
  }

  /** Daily family summary, simulated as a WhatsApp message. */
  sendSummary() {
    const s = this.store.summary();
    const text = this.t('summaryLine', { ...s, mood: s.mood ? this.t(`mood_${s.mood}`) : '-' });
    this.notifyGuardians('daily_summary', text);
    return text;
  }

  // ---- spiritual ----
  nextTrack() {
    const order = ['bhajan', 'chalisa', 'gita'];
    // Stay within the Quran if that is what was chosen.
    if (this.lastTrack === 'quran') return 'quran';
    return order[(order.indexOf(this.lastTrack) + 1) % order.length];
  }

  playTrack(id) {
    this.io.stopAudio();
    this.lastTrack = id;
    this.setState('another');
    this.io.show('home', { track: id });
    return this.say('playing').then((current) => { if (current) this.io.play(id); });
  }

  stopAudio() {
    this.setState('idle');
    this.io.stopAudio();
    this.io.show('home');
    return this.say('stopped');
  }
}
