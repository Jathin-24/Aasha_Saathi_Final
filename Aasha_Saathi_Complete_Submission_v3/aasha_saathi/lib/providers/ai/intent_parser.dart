import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/dose_statement.dart';
import 'package:aasha_saathi/providers/ai/intent.dart';
import 'package:aasha_saathi/services/emergency_detector.dart';
import 'package:aasha_saathi/services/scam_detector.dart';

/// Offline, deterministic understanding for Telugu, Hindi, English and common
/// romanised mixtures. It is the safety layer and the fallback, not a
/// replacement for the cloud model's open conversation.
class IntentParser {
  IntentParser({EmergencyDetector? emergency, ScamDetector? scam})
    : emergency = emergency ?? EmergencyDetector(),
      scam = scam ?? ScamDetector();

  final EmergencyDetector emergency;
  final ScamDetector scam;

  static RegExp _re(String p) => RegExp(p, caseSensitive: false, unicode: true);

  static final _medicineWord = _re(
    r'\b(medicines?|meds?|tablets?|pills?|capsules?|insulin|dawai|dawa|dava|davai|goli|goliyan|mandu\w*|mathra\w*|maathra\w*)\b|\b(bp|sugar|diabetes)\b|दवा|दवाई|गोली|మందు|మాత్ర|టాబ్లెట్',
  );
  static final _doseAdvice = _re(
    r'\b(double|extra|two|2|half|more|another|skip|stop|increase|reduce|change)\b.{0,25}\b(dose|tablets?|pills?|medicines?|insulin|dawai|goli|mandu)\b|\b(dose|tablet|medicine)\b.{0,20}\b(double|increase|reduce|skip|stop|change)\b|\b(should|can) i (take|have) (it|this|my (tablet|medicine)) (again|twice|now)\b|खुराक.{0,15}(बढ़|घटा|बदल)|दोबारा.{0,10}(लूँ|लू|खाऊँ)|మోతాదు',
  );
  static final _question = _re(
    r'\?|^\s*(did|have|has|do|is|was|when|what|which|should|can|could|shall|am)\b|\b(kya|kab|kaun ?si|kitne|eppudu|eppatiki|yeppudu)\b|क्या|कब|कौन|कितने|ఎప్పుడు|ఏ సమయ|\w+(naana|nana|aana)\s*\?*$|ఉన్నానా|తీసుకున్నానా|వేసుకున్నానా',
  );
  static final _negation = _re(
    r"\b(not|never|didn'?t|haven'?t|hasn'?t|don'?t|won'?t|can'?t|cannot|forgot|forget|yet to|no)\b|\b(nahi|nahin|nai|mat|bhool|bhul|ledu|ledhu|leni|marchipoy\w*|marchip\w*)\b|(teesuko|tisuko|vesuko|esuko)(ledu|ledhu|valedu)|नहीं|नही|भूल|లేదు|లేను|వేసుకోలేదు|తీసుకోలేదు|మర్చిపో|మరచిపో",
  );
  static final _later = _re(
    r"\b(will|going to|later|after|tomorrow|soon|want to|need to|have to|about to)\b|\b(lungi|lunga|leti hoon|leta hoon|khaungi|khaunga|baad|teesukunta|tisukunta|vesukunta|tarvata|taruvata)\b|लूँगी|लूंगा|लूँगा|खाऊँगी|खाऊंगा|बाद में|తీసుకుంటా|వేసుకుంటా|తర్వాత",
  );
  static final _tookIt = _re(
    r"\b(i('ve| have)? )?(already )?(took|taken|had|swallowed|finished)\b|\b(done|ho gaya)\b|\b(le ?li|le ?liya|li ?hai|liya|kha ?li|kha ?liya|le chuk\w+|kha chuk\w+)\b|\b((teesu?|tisu?|vesu?|esu)kunn?a+(nu)?|mingesa\w*)\b|ले ली|ले लिया|ली है|खा ली|खा लिया|ले चुक|खा चुक|తీసుకున్నా|వేసుకున్నా|మింగేశా|వేసేసుకున్నా",
  );
  static final _reminderRequest = _re(
    r"\b(remind|schedule|timings?|what time|when|which medicines?|list|yaad dil\w*|gurthu|gurtu)\b|याद|कब|समय|గుర్తు|సమయం|ఎప్పుడు",
  );
  static final _missedWord = _re(
    r"\b(miss|missed|pending|remaining|forgot\w*|chhoot\w*|chhut\w*|baaki|baki)\b|छूट|बाकी|తప్పిన|మిగిలిన",
  );

  static final _affirm = _re(
    r"^\s*(yes|yeah|yep|ok(ay)?|sure|please do|haan|han|haanji|ji haan|avunu|aunu|sare|sari|హా|అవును|సరే|हाँ|हां|जी हाँ)( (please|ji|amma|yes|i do|i need help|help|chahiye|kavali|चाहिए|కావాలి))*[\s.!]*$",
  );
  static final _deny = _re(
    r"^\s*(no|nope|cancel|stop|not now|i am (ok(ay)?|fine)|i'm (ok(ay)?|fine)|nahi|nahin|rehne do|vaddu|vaddhu|kaadu|kadu|ledu|वद्दు|వద్దు|కాదు|లేదు|नहीं|रद्द|मैं ठीक हूँ|నేను బాగున్నాను)( (thanks|thank you|ji|amma|i am (ok(ay)?|fine)))*[\s.!,]*$",
  );

  static final _scamTalk = _re(
    r"\b(scam|fraud|fake|suspicious|check (this|the|my) (message|sms|link))\b|\b(got|received|someone|somebody|caller|message|sms|whatsapp)\b.{0,60}\b(otp|kyc|lottery|prize|link|bank|password|pin)\b|धोखा|फ्रॉड|मोसम|మోసం",
  );
  static final _hanuman = _re(r"hanuman|chalisa|हनुमान|चालीसा|హనుమాన్|చాలీసా");
  static final _gita = _re(
    r"\b(gita|geeta|bhagavad|slokam?|shloka?)\b|गीता|श्लोक|భగవద్గీత|గీత |గీతా|శ్లోక",
  );
  static final _devotional = _re(
    r"\b(bhajan|devotional|prayer|spiritual|peaceful|calm|bhakti|paath|prarthana)\b|भजन|भक्ति|पाठ|प्रार्थना|शांति|భక్తి|ప్రార్థన|ప్రశాంత|పారాయణ",
  );
  static final _summary = _re(
    r"\b(summary|report|how was my day|today'?s update)\b|सार|सारांश|సారాంశం",
  );
  static final _contacts = _re(
    r"\b(contacts?|phone number|my (son|daughter)'?s number|guardians?|family number)\b|संपर्क|फ़ोन नंबर|ఫోన్ నంబర్|సంప్రదింపు",
  );

  static final _low = _re(
    r"\b(lonely|alone|sad|unhappy|depressed|low|bored|miss(ing)? (my|him|her|them)|worried|anxious|upset|not happy|not good)\b|\b(akela|akeli|akelapan|udaas|udas|dukhi|man nahi|mann nahi|pareshan)\b|\b(ontari\w*|ontariga|baadha\w*|badhaga|digulu\w*|bore koduthundi)\b|अकेल|उदास|दुखी|परेशान|ఒంటరి|బాధగా|దిగులు",
  );
  static final _unwell = _re(
    r"\b(unwell|sick|ill|fever|tired|headache|body pain|not (feeling )?well|pain|vomit\w*|cough|cold)\b|\b(tabiyat (kharab|theek nahi)|bukhar|dard|thakan|bimar)\b|\b(baagoledu|bagoledu|bagaledu|jwaram|noppi|neerasam)\b|तबीयत.{0,10}(खराब|ठीक नहीं)|बुखार|दर्द|थक|బాగోలేదు|జ్వరం|నొప్పి|నీరసం",
  );
  static final _good = _re(
    r"\b(i am|i'm|feeling|im)\b.{0,12}\b(good|fine|great|happy|well|better|ok(ay)?)\b|\b(accha|achha|badhiya|theek) (hoon|hu|hun|lag raha)\b|\b(baagunnanu|bagunnanu|santosham\w*|bagundi)\b|अच्छा हूँ|अच्छी हूँ|ठीक हूँ|खुश|బాగున్నాను|సంతోషంగా",
  );
  static final _greet = _re(
    r"^\s*(hi|hello|hey|good (morning|afternoon|evening)|namaste|namaskar\w*|suprabhat|shubhodayam|aasha)\b|नमस्ते|सुप्रभात|నమస్కారం|శుభోదయం",
  );
  static final _thanks = _re(
    r"\b(thank(s| you)|dhanyavad|shukriya|dhanyavaadalu)\b|धन्यवाद|शुक्रिया|ధన్యవాద",
  );

  ParsedIntent parse(String utterance) {
    final text = utterance.trim().replaceAll('’', "'");
    if (text.isEmpty) return const ParsedIntent(Intent.unknown);
    // The wake name carries no meaning.
    final body = text.replaceFirst(_re(r'^\s*(aasha|asha|आशा|ఆశా)[\s,!.:]+'), '');
    final t = body.toLowerCase();

    if (_affirm.hasMatch(t)) return const ParsedIntent(Intent.affirm);
    if (_deny.hasMatch(t)) return const ParsedIntent(Intent.deny);

    // A pasted scam may contain words like "emergency"; strong scam wording
    // from a message wins only when it contains a link or a code request.
    final looksPasted = scam.analyze(body).risk == ScamRisk.suspicious;

    final concern = emergency.detect(t);
    if (concern != null && !(looksPasted && concern == 'concern_help')) {
      return ParsedIntent(
        Intent.emergency,
        action: AppTool.createEmergencyEvent,
        entities: {'concern': concern},
      );
    }

    if (looksPasted || _scamTalk.hasMatch(t)) {
      return ParsedIntent(
        Intent.checkScam,
        action: AppTool.checkSuspiciousMessage,
        entities: {'message': body},
      );
    }

    final medicine = _medicine(t);
    if (medicine != null) return medicine;

    if (_hanuman.hasMatch(t)) return _reading('hanuman');
    if (_gita.hasMatch(t)) return _reading('gita');
    if (_devotional.hasMatch(t)) return _reading('preferred');
    if (_summary.hasMatch(t)) {
      return const ParsedIntent(Intent.dailySummary, action: AppTool.createDailySummary);
    }
    if (_contacts.hasMatch(t)) {
      return const ParsedIntent(Intent.contacts, action: AppTool.getGuardianContacts);
    }

    // Order matters: "not good" is low, "not feeling well" is unwell.
    final String? mood = _low.hasMatch(t)
        ? 'low'
        : _unwell.hasMatch(t)
        ? 'unwell'
        : _good.hasMatch(t)
        ? 'good'
        : null;
    if (mood != null) {
      return ParsedIntent(Intent.mood, action: AppTool.createMoodEvent, entities: {'mood': mood});
    }
    if (_thanks.hasMatch(t)) return const ParsedIntent(Intent.thanks);
    if (_greet.hasMatch(t) || t.isEmpty) return const ParsedIntent(Intent.greet);
    return const ParsedIntent(Intent.unknown);
  }

  ParsedIntent _reading(String kind) => ParsedIntent(
    Intent.spiritual,
    action: AppTool.retrieveSpiritualContent,
    entities: {'kind': kind},
  );

  ParsedIntent? _medicine(String t) {
    final mentionsMedicine = _medicineWord.hasMatch(t);
    final took = _tookIt.hasMatch(t);
    final entities = <String, String>{
      if (_re(r'\bbp\b|blood pressure|बीपी|బీపీ|బి\.?పి').hasMatch(t)) 'type': 'bp',
      if (_re(r'\b(sugar|diabetes|insulin)\b|शुगर|मधुमेह|షుగర్|మధుమేహ').hasMatch(t))
        'type': 'diabetes',
    };

    if (_doseAdvice.hasMatch(t)) return const ParsedIntent(Intent.doseAdvice);

    // "I have taken my breakfast" must never confirm a dose.
    final otherThing =
        !mentionsMedicine &&
        _re(
          r'\b(breakfast|lunch|dinner|food|tea|coffee|bath|rest|khana|nashta|chai|bhojanam|annam|tiffin)\b|खाना|नाश्ता|चाय|భోజనం|అన్నం|టీ |టిఫిన్',
        ).hasMatch(t);
    if (otherThing) return null;
    final bareTook = _re(
      r"^\s*(i('ve| have)? )?(already )?(took|taken|had) (it|that|them)\b|^\s*(maine )?(le ?li|le ?liya|kha ?li|kha ?liya)( hai)?[\s.!]*$|^\s*(मैंने )?(ले ली|ले लिया|खा ली|खा लिया)( है)?[\s.!।]*$|^\s*(నేను )?(తీసుకున్నాను|వేసుకున్నాను)[\s.!]*$|^\s*(nenu )?(teesukunnanu|vesukunnanu)[\s.!]*$",
    ).hasMatch(t);

    if (!mentionsMedicine && !bareTook) {
      if (_reminderRequest.hasMatch(t) && _re(r'\bremind(er)?s?\b').hasMatch(t)) {
        return const ParsedIntent(Intent.medicineSchedule, action: AppTool.getMedicineSchedule);
      }
      return null;
    }

    // Feeling unwell "after taking the tablet" is not a confirmation request.
    if (_missedWord.hasMatch(t) && !_negation.hasMatch(t.replaceAll(_missedWord, ' '))) {
      final saysForgot = _re(r'\bi (forgot|missed)\b|भूल ग|మర్చిపోయా').hasMatch(t);
      return saysForgot
          ? ParsedIntent(Intent.medicineNotTaken, entities: entities)
          : const ParsedIntent(Intent.missedMedicines, action: AppTool.getMissedMedicines);
    }
    if (_question.hasMatch(t)) {
      return took
          ? ParsedIntent(
              Intent.askMedicineTaken,
              action: AppTool.getMedicineSchedule,
              entities: entities,
            )
          : const ParsedIntent(Intent.medicineSchedule, action: AppTool.getMedicineSchedule);
    }
    if (_negation.hasMatch(t)) return ParsedIntent(Intent.medicineNotTaken, entities: entities);
    if (_later.hasMatch(t) && !_reminderRequest.hasMatch(t)) {
      return ParsedIntent(Intent.medicineNotTaken, entities: entities);
    }
    if (took || bareTook) {
      return ParsedIntent(
        Intent.confirmMedicine,
        action: AppTool.confirmMedicineTaken,
        entities: entities,
        // Anything short of a plain first-person statement is only a hint.
        requiresConfirmation: !DoseStatement.isExplicit(t),
      );
    }
    if (mentionsMedicine) {
      // "My sugar is low" or "headache, no medicine" is not a schedule request.
      final asksSchedule =
          _reminderRequest.hasMatch(t) ||
          _re(
            r'\b(medicines?|tablets?|pills?|dawai|goli|mandu\w*)\b|दवा|गोली|మందు|మాత్ర',
          ).hasMatch(t);
      if (asksSchedule) {
        return const ParsedIntent(Intent.medicineSchedule, action: AppTool.getMedicineSchedule);
      }
    }
    return null;
  }
}
