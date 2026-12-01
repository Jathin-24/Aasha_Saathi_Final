import 'package:aasha_saathi/models/models.dart';

class ScamAnalysis {
  const ScamAnalysis(this.risk, this.reasonKeys);
  final ScamRisk risk;
  final List<String> reasonKeys;
}

class _Rule {
  _Rule(this.key, this.weight, List<String> patterns)
    : patterns = patterns.map((p) => RegExp(p, caseSensitive: false, unicode: true)).toList();
  final String key;
  final int weight;
  final List<RegExp> patterns;
  bool matches(String text) => patterns.any((p) => p.hasMatch(text));
}

/// Offline rule engine. It flags warning signs; it can never prove that a
/// message is genuine.
class ScamDetector {
  static final _rules = <_Rule>[
    _Rule('scam_otp_request', 3, [
      r'\b(share|send|tell|give|forward|provide|reply with|confirm)\b[^.!?\n]{0,30}\b(otp|one[ -]?time (password|pin|code)|verification code)\b',
      r'\b(otp|verification code)\b[^.!?\n]{0,25}\b(share|send|tell|bhej|bhejo|bhejiye|batao|bataiye|batayein|cheppandi|cheppu|pampandi|pampu)',
      r'(ओटीपी|OTP)[^।.!?\n]{0,30}(भेज|बता|साझा|शेयर)',
      r'(ఓటీపీ|ఓటిపి|OTP)[^.!?\n]{0,30}(చెప్ప|పంప|షేర్)',
    ]),
    _Rule('scam_kyc', 3, [
      r'\b(kyc|e-?kyc|pan card|aadhaa?r)\b[^\n]{0,60}\b(update|verify|expir\w*|pending|suspend\w*|block\w*|complete)\b',
      r'\b(update|verify|complete)\b[^\n]{0,30}\b(kyc|e-?kyc|pan card|aadhaa?r)\b',
      r'(केवाईसी|KYC)[^\n]{0,40}(अपडेट|वेरिफाई|समाप्त|बंद|पूरा)',
      r'(కేవైసీ|కెవైసి|KYC)[^\n]{0,40}(అప్‌?డేట్|ధృవీకర|ముగి|పూర్తి)',
    ]),
    _Rule('scam_account_block', 2, [
      r'\b(account|a/c|card|sim|number|upi|wallet|electricity|power|connection)\b[^\n]{0,45}\b(block\w*|suspend\w*|deactivat\w*|frozen|freeze|disconnect\w*|clos(e|ed|ing)|band)\b',
      r'(खाता|अकाउंट|कार्ड|सिम|बिजली)[^\n]{0,40}(बंद|ब्लॉक|कट)',
      r'(ఖాతా|అకౌంట్|కార్డ్|సిమ్|కరెంట్)[^\n]{0,40}(బ్లాక్|నిలిపి|బంద్|కట్|మూసి)',
    ]),
    _Rule('scam_prize', 3, [
      r'\b(lottery|jackpot|lucky draw|kbc)\b',
      r'\b(you(\x27ve| have)? ?(won|win)|winner|congratulations)\b[^\n]{0,60}\b(prize|reward|cash|rs\.?|inr|lakh|crore|gift|car|iphone)\b',
      r'\b(claim|collect)\b[^\n]{0,30}\b(prize|reward|gift|winnings)\b',
      r'(लॉटरी|इनाम|पुरस्कार)',
      r'(లాటరీ|బహుమతి|ప్రైజ్)',
    ]),
    _Rule('scam_credentials', 3, [
      r'\b(share|send|tell|give|enter|provide|confirm|verify|update)\b[^.!?\n]{0,30}\b(password|passcode|upi pin|atm pin|pin number|cvv|card number|card details|bank details|login)\b',
      r'(पासवर्ड|पिन|सीवीवी)[^।.\n]{0,30}(भेज|बता|डाल|साझा)',
      r'(పాస్‌?వర్డ్|పిన్|సీవీవీ)[^.\n]{0,30}(చెప్ప|పంప|ఎంటర్)',
    ]),
    _Rule('scam_remote_app', 3, [
      r'\b(anydesk|any desk|teamviewer|team viewer|quicksupport|rustdesk|screen ?shar\w+ app)\b',
      r'https?://\S+\.apk\b|\b(install|download)\b[^\n]{0,30}\bapk\b',
    ]),
    _Rule('scam_threat', 3, [
      r'\bdigital(ly)? arrest(ed)?\b',
      r'\b(police|cbi|customs|narcotics|court)\b[^\n]{0,60}\b(arrest|warrant|parcel|case against)\b',
      r'डिजिटल अरेस्ट|డిజిటల్ అరెస్ట్',
    ]),
    _Rule('scam_urgent_payment', 3, [
      r'\b(pay|send|transfer|deposit)\b[^\n]{0,40}\b(now|immediately|urgent\w*|today|within)\b',
      r'\b(urgent\w*|immediately)\b[^\n]{0,40}\b(pay|send|transfer|deposit|money|amount)\b',
      r'\b(processing|registration|release|customs|clearance) (fee|charge)s?\b',
      r'(तुरंत|अभी)[^\n]{0,30}(पैसे|भुगतान|जमा)|(पैसे|रुपये)[^\n]{0,20}(तुरंत|अभी) भेज',
      r'(వెంటనే|ఇప్పుడే)[^\n]{0,30}(డబ్బు|చెల్లించ)|(డబ్బు)[^\n]{0,20}(వెంటనే|ఇప్పుడే)',
    ]),
    _Rule('scam_payment_link', 3, [
      r'upi://pay',
      r'\b(pay|payment|refund|cashback|collect)\b[^\n]{0,60}(https?://|www\.)',
      r'(https?://|www\.)\S*(pay|refund|cashback|reward)\S*',
      r'\b(scan)\b[^\n]{0,30}\bqr\b[^\n]{0,30}\b(receive|refund|get)\b',
    ]),
    _Rule('scam_short_url', 2, [
      r'\b(bit\.ly|tinyurl\.com|t\.co|goo\.gl|is\.gd|cutt\.ly|rb\.gy|ow\.ly|shorturl\.at|tiny\.cc|rebrand\.ly)/\S+',
      r'https?://(\d{1,3}\.){3}\d{1,3}',
    ]),
    _Rule('scam_code_request', 3, [
      r'\b(tell|send|share|give)\b[^.!?\n]{0,30}\b(\d[ -]?digit )?(code|pin)\b',
      r'\b\d[ -]?digit code\b[^\n]{0,80}\b(send|tell|share|back)\b',
      r'\b(otp|atm pin|upi pin|code)\b[^.!?\n]{0,20}\b(bata\w*|bhej\w*|cheppandi|pampandi)',
      r'(कोड|पिन|OTP)[^।.\n]{0,20}(बता|भेज)',
      r'(కోడ్|పిన్|నంబర్)[^.\n]{0,10}చెప్పండి',
    ]),
    _Rule('scam_family_money', 3, [
      r'\b(new number|accident|in trouble|arrested|hospital|phone (is )?broke)\b[\s\S]{0,120}\b(send|pay|gpay|transfer|need)\b[^\n]{0,30}(\d{3,}|money|rupees|lakh)',
      r'\b(send|pay|gpay|transfer|need)\b[^\n]{0,60}\b(do not|don\x27?t) tell (any ?one|anybody)\b',
      r'(किसी को (न|मत) (बता|बताना|बताएं))[^\n]{0,40}(पैसे|भेज)|(पैसे|रुपये)[^\n]{0,20}भेज[^\n]{0,40}किसी को (न|मत)',
      r'\b(pay|send)\b[^\n]{0,30}\b(release)\b',
    ]),
    _Rule('scam_fake_official', 3, [
      r'\b(parcel|courier|fedex|package)\b[^\n]{0,80}\b(drugs?|illegal|seized)\b',
      r'\b(video call|skype)\b[^\n]{0,60}\b(police|crime|customs|officer)\b|\b(police|crime branch|customs|officer)\b[^\n]{0,60}\b(video call|skype)\b',
      r'\bpension\b[^\n]{0,60}\b(stop\w*|block\w*)\b',
      r'\b(electricity|power)\b[^\n]{0,100}\b(disconnect\w*|cut)\b[\s\S]{0,100}(\d{10}|\b(officer|call|contact)\b)',
    ]),
    _Rule('scam_easy_money', 3, [
      r'\b(work from home|part[ -]?time job)\b[^\n]{0,80}\b(earn|per day|daily)\b',
      r'\bguaranteed returns?\b|\binvest\b[^\n]{0,60}\b(get|earn|double)\b',
      r'\b(approve|accept)\b[^\n]{0,25}\bcollect request\b',
    ]),
    _Rule('scam_cutoff_threat', 3, [
      r'\b(khata|account|bijli|current|connection|sim)\b[^\n]{0,30}\b(band ho|kat ja|cut avut|block avut)[\s\S]{0,60}\b(call|number|link)\b',
    ]),
    _Rule('scam_login_link', 3, [
      r'\b[a-z0-9-]+\.(xyz|top|click|buzz|icu|cc|tk)\b(/\S*)?',
      r'\b[a-z0-9-]+\.[a-z]{2,}/(login|verify|kyc|update)\b',
    ]),
    _Rule('scam_urgency', 1, [
      r'\b(urgent\w*|immediately|within \d+ ?(hours?|hrs?|minutes?|mins?)|expires? today|last chance|act now|final warning|turant|jaldi|ventane)\b',
      r'तुरंत|जल्दी|आज ही|వెంటనే|త్వరగా',
    ]),
    _Rule('scam_any_link', 1, [r'(https?://|www\.)\S+']),
    _Rule('scam_mentions_otp', 1, [
      r'\b(otp|one[ -]?time (password|pin|code)|verification code)\b',
      r'ओटीपी|ఓటీపీ|ఓటిపి',
    ]),
    _Rule('scam_mentions_money', 1, [
      r'(₹|\brs\.? ?\d|\binr ?\d|\b(bank|account|payment|upi|loan|kyc)\b)',
      r'बैंक|खाता|పైసలు|బ్యాంక్|ఖాతా|డబ్బు',
    ]),
  ];

  /// Standard "never share your OTP" wording must not count as a request. Only
  /// the warning clause about a secret is removed, and it stops at a comma or
  /// at words that turn it into a request ("except", "but", "just").
  static const _clause = r'(?:(?!\b(?:except|but|just|only|unless)\b)[^.!?,;\n])';
  static final _warnings = RegExp(
    '(?:\\bbank (?:staff )?never asks?(?: you)? (?:to share|for)\\b$_clause*\\b(?:otp|pin|password|cvv)\\b)'
    '|(?:\\b(?:do not|don\\x27t|never) (?:share|tell|send|disclose|give)\\b$_clause{0,30}?\\b(?:otp|pin|password|cvv|it|this code)\\b(?: with (?:anyone|anybody|others))?(?=\\s*(?:[.!?;\\n]|\$)))'
    '|(?:(?:OTP|ओटीपी|पिन)[^।.,\\n]{0,20}किसी (?:को|के साथ)[^।.,\\n]{0,20}(?:न|ना|नहीं|मत)\\s?(?:बताएं|बतायें|बताएँ|दें|करें))'
    '|(?:(?:OTP|ఓటీపీ|పిన్)[^.,\\n]{0,20}ఎవరికీ[^.,\\n]{0,20}(?:చెప్పకండి|చెప్పవద్దు|పంచుకోవద్దు))',
    caseSensitive: false,
    unicode: true,
  );

  ScamAnalysis analyze(String message) {
    final text = message.trim();
    if (text.isEmpty) return const ScamAnalysis(ScamRisk.needsVerification, ['scam_empty']);

    final withoutWarnings = text.replaceAll(_warnings, ' ');
    final hits = _rules.where((r) => r.matches(withoutWarnings)).toList();
    // The weak "mentions OTP" signal still applies to warning-only messages.
    final otp = _rules.firstWhere((r) => r.key == 'scam_mentions_otp');
    if (otp.matches(text) && !hits.contains(otp)) hits.add(otp);

    final score = hits.fold(0, (sum, r) => sum + r.weight);
    final strong = hits.any((r) => r.weight >= 3);
    final risk = strong || score >= 4
        ? ScamRisk.suspicious
        : score >= 1
        ? ScamRisk.needsVerification
        : ScamRisk.safeLooking;
    final keys = hits.map((r) => r.key).toList();
    return ScamAnalysis(risk, keys.isEmpty ? const ['scam_no_signs'] : keys);
  }

  /// Masks digits, links and e-mail addresses before anything is stored.
  static String redact(String message) {
    var t = message
        .replaceAll(RegExp(r'(https?://|www\.|upi://)\S+'), '[link]')
        .replaceAll(RegExp(r'\S+@\S+'), '[id]')
        .replaceAll(
          RegExp(r'\b(password|passcode|pin|cvv)\b\s*(is|:|=)?\s*\S+', caseSensitive: false),
          '[secret]',
        )
        .replaceAll(RegExp(r'\d(?:[ .-]?\d){2,}'), '[number]');
    if (t.length > 120) t = '${t.substring(0, 120)}…';
    return t;
  }
}
