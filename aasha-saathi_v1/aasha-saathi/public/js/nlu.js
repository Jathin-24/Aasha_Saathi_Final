// Offline rule-based NLU. Keywords from ALL languages are matched, so mixed-language speech works.
import { L } from './i18n.js';
const norm = s => ' ' + String(s).toLowerCase().normalize('NFC').replace(/[.,!?।:;"]/g, ' ').replace(/\s+/g, ' ') + ' ';
const latin = w => /^[a-z0-9' ]+$/i.test(w);
export function is(text, intent) {
  const n = norm(text);
  return Object.values(L).some(l => (l.kw?.[intent] || []).some(w => {
    w = w.toLowerCase();
    if (!latin(w)) return n.includes(w);
    return w.length <= 3 ? n.includes(' ' + w + ' ') : n.includes(' ' + w);
  }));
}
export const yes = t => is(t, 'yes') && !is(t, 'no');
export const no = t => is(t, 'no');
export function mood(text, u = {}) {
  let m = 'good';
  if (is(text, 'unwell')) m = 'unwell';
  else if (is(text, 'low')) m = 'low';
  else if (!is(text, 'good') && u.dur) {
    const words = text.trim().split(/\s+/).length, wps = words / (u.dur / 1000);
    if (words >= 3 && wps < 1.2) m = 'low'; // slow pace hints low mood
  }
  return m;
}
const SCAM = [[/\botp\b|ओटीपी|ఓటీపీ/i, 'OTP'], [/\bkyc\b|केवाईसी|కేవైసీ/i, 'KYC'], [/(account|खाता|ఖాతా).{0,25}(block|suspend|band|बंद|ब्लॉक|బ్లాక్)|blocked/i, 'account blocked'],
  [/lottery|jackpot|prize|winner|लॉटरी|इनाम|లాటరీ|బహుమతి/i, 'lottery'], [/bit\.ly|tinyurl|t\.co\/|goo\.gl|cutt\.ly|rb\.gy|is\.gd|shorturl/i, 'short link'],
  [/click (here|the link)|urgent|immediately|कृपया क्लिक|तुरंत|వెంటనే/i, 'urgency'], [/\b(pan|aadhaar|aadhar)\b.{0,20}(update|link|expire)/i, 'ID update']];
export const scan = t => { const r = SCAM.filter(([re]) => re.test(t)).map(x => x[1]); return { flag: r.length > 0, reasons: r }; };
