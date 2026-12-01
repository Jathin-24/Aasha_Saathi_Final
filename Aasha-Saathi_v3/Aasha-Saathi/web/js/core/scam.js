// Transparent rule-based scam detector. It never opens links and never says "safe".
const RULES = [
  { id: 'otp', weight: 2, re: /\botp\b|one[ -]time[ -]password|ఓటీపీ|ఓటిపి|ओटीपी|ओ टी पी/i },
  { id: 'kyc', weight: 2, re: /\bk\.?y\.?c\b|కేవైసీ|కేవైసి|केवाईसी|के वाई सी/i },
  { id: 'blocked', weight: 2, re: /(account|a\/c|card|sim)[^.!?]{0,40}(block|suspend|frozen|freez|deactivat)|(block|suspend)(ed)?[^.!?]{0,20}(account|card|sim)|(ఖాతా|అకౌంట్|account)[^.!?]{0,40}(బ్లాక్|నిలిపి|block)|(खाता|अकाउंट|khata|account)[^.!?]{0,40}(बंद|ब्लॉक|band ho|block)/i },
  { id: 'lottery', weight: 2, re: /lottery|jackpot|lucky draw|you (have )?won|win a prize|లాటరీ|బహుమతి గెలిచ|लॉटरी|इनाम जीत|laatri/i },
  { id: 'shortlink', weight: 2, re: /\b(bit\.ly|tinyurl(\.com)?|t\.co|goo\.gl|cutt\.ly|is\.gd|rb\.gy|shorturl\.at|ow\.ly|tiny\.cc)(\/|\b)/i },
  { id: 'credentials', weight: 2, re: /\bcvv\b|\b(atm|upi) ?pin\b|(share|send|enter|update|verify)[^.!?]{0,30}(password|\bpin\b|card (number|details)|bank details)|పాస్‌?వర్డ్|పిన్ నంబర్|पासवर्ड|पिन नंबर|बैंक (विवरण|डिटेल)/i },
  { id: 'payment', weight: 1, re: /(pay|send|transfer)[^.!?]{0,30}(immediately|urgent|now|today|₹|rs\.?\s?\d|rupees|money)|(urgent|immediately)[^.!?]{0,30}(pay|transfer|money)|వెంటనే[^.!?]{0,30}(డబ్బు|చెల్లించ)|तुरंत[^.!?]{0,30}(पैसे|भुगतान)/i },
  { id: 'remote', weight: 2, re: /any ?desk|team ?viewer|quick ?support|rustdesk|screen[ -]?shar|\.apk\b/i },
];

export function analyzeMessage(text) {
  const clean = String(text ?? '').normalize('NFC').replace(/[​‍]/g, '');
  const hits = RULES.filter((r) => r.re.test(clean));
  const score = hits.reduce((sum, r) => sum + r.weight, 0);
  const risk = score >= 2 ? 'high' : score === 1 ? 'medium' : 'unknown';
  return {
    risk,
    reasons: hits.map((r) => r.id),
    flagged: risk !== 'unknown',
    spokenKey: risk === 'unknown' ? 'scamUnsure' : 'scamWarn',
  };
}

/** Hide long digit runs (OTP, card, account numbers) before anything is stored. */
export function redact(text) {
  return String(text ?? '').replace(/\d(?:[ -]?\d){3,}/g, '••••').slice(0, 160);
}
