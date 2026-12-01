// Keyword understanding across ALL loaded languages, so mixed sentences work.
export function normalize(text) {
  return String(text ?? '').normalize('NFC').toLowerCase()
    .replace(/[’‘]/g, "'").replace(/[‌‍]/g, '')
    .replace(/[^\p{L}\p{M}\p{N}' ]+/gu, ' ').replace(/\s+/g, ' ').trim();
}

// Short answers must be whole words. Longer Indic keywords may carry suffixes.
const WHOLE_WORD = new Set(['yes', 'no', 'one', 'two', 'three']);

export function buildDictionary(locales) {
  const dict = {};
  for (const loc of Object.values(locales)) {
    for (const [intent, words] of Object.entries(loc.keywords)) {
      (dict[intent] ??= []).push(...words.map(normalize));
    }
  }
  return dict;
}

function contains(padded, keyword, whole) {
  if (whole || /^[a-z0-9' ]+$/.test(keyword)) return padded.includes(` ${keyword} `);
  return padded.includes(` ${keyword}`);
}

export function matches(text, dict) {
  const padded = ` ${normalize(text)} `;
  const found = new Set();
  for (const [intent, words] of Object.entries(dict)) {
    if (words.some((w) => contains(padded, w, WHOLE_WORD.has(intent)))) found.add(intent);
  }
  // Extra words ("a lot of pain in my chest") must not hide a chest complaint.
  if (found.has('chest_part') && found.has('pain_word')) found.add('em_chest');
  // "Good morning" is a greeting, not a report of a good mood.
  if (found.has('greeting') && found.has('mood_good')) {
    let rest = padded;
    for (const g of dict.greeting) rest = rest.split(g).join(' ');
    if (!dict.mood_good.some((w) => contains(rest, w, false))) found.delete('mood_good');
  }
  return found;
}

export const EMERGENCY_KEYS = ['em_chest', 'em_dizzy', 'em_fall', 'em_breath', 'em_speech', 'em_help'];

export function emergencyType(found) {
  return EMERGENCY_KEYS.find((k) => found.has(k)) ?? null;
}

/** Answer to a yes/no question: 'yes', 'no' or 'unclear'. */
export function yesNo(found) {
  const yes = found.has('yes');
  const no = found.has('no') || found.has('not_taken');
  if (yes === no) return 'unclear';
  return yes ? 'yes' : 'no';
}

/** Mood from words first; slow speech is only a weak hint. Not a diagnosis. */
export function detectMood(found, pace) {
  if (found.has('mood_unwell')) return { mood: 'unwell', source: 'words' };
  if (found.has('mood_low')) return { mood: 'low', source: 'words' };
  if (found.has('mood_good')) return { mood: 'good', source: 'words' };
  if (pace && pace.words >= 3 && pace.words / pace.seconds < 1.0) return { mood: 'low', source: 'pace' };
  return null;
}

/** First match wins. Order matters: "not taken" must be checked before "taken". */
export function detectIntent(found) {
  const order = ['check', 'not_taken', 'taken', 'chalisa', 'gita', 'quran', 'another',
    'stop_audio', 'music', 'mood_unwell', 'mood_low', 'mood_good', 'chat', 'greeting', 'med_word'];
  return order.find((k) => found.has(k)) ?? null;
}

/** Confidence bands. null means the provider gave no score. */
export function band(confidence) {
  if (confidence === null || confidence === undefined) return 'unknown';
  if (confidence < 0.5) return 'low';
  if (confidence <= 0.75) return 'medium';
  return 'high';
}
