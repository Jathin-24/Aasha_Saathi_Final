/// Offline keyword screen for descriptions that may need help. It errs toward
/// asking: a match only opens a confirmation question, never an alert.
class EmergencyDetector {
  static final Map<String, List<RegExp>> _patterns = {
    // Checked first: needs its own supportive reply and helpline.
    'concern_distress': _compile([
      r'\b(want|wish) to die\b|\bwant to end (my life|it all)\b|\bkill myself\b|\bdon\x27?t want to live\b|\bsuicid\w*',
      r'\b(marna chaht[ai]|jeena nahi chaht[ai]|jeene ka mann nahi|chanipovalani|bratakalani ledu)\b',
      r'मरना चाहत|जीना नहीं चाहत|जीने का मन नहीं',
      r'చనిపోవాలని|బ్రతకాలని లేదు|బతకాలని లేదు',
    ]),
    'concern_overdose': _compile([
      r'\boverdos\w*|\b(took|taken|had|swallowed)\b.{0,25}\b(too many|all (of )?(my|the)|whole (bottle|strip))\b.{0,20}\b(tablets?|pills?|medicines?|strip|bottle)?',
      r'\b(bahut saari|zyada|saari) (goliyan|goli|dawai)\b.{0,15}\b(kha|le) ?(li|liya)\b',
      r'(बहुत सारी|ज़्यादा|ज्यादा|सारी) (गोलियाँ|गोलियां|गोली|दवाइयाँ|दवाई).{0,15}(खा|ले) ?(ली|लीं)',
      r'(చాలా|ఎక్కువ|అన్ని).{0,10}(మాత్రలు|టాబ్లెట్లు|మందులు).{0,15}(వేసుకున్నా|తీసుకున్నా|మింగే)',
      r'\b(ekkuva|anni) (tablets|mandulu)\b.{0,15}\b(vesukunna|teesukunna)\w*',
    ]),
    'concern_chest': _compile([
      r'\bchest\b.{0,20}\b(pain|hurt\w*|tight\w*|pressure|heavy)\b',
      r'\b(pain|tightness|pressure)\b.{0,15}\bchest\b',
      r'\bheart attack\b',
      r'\b(seene|sine|seena|chaati|chati|chhati)\b.{0,20}\b(dard|noppi|dabav)\b',
      r'\b(chest|chaathi|chathi|gunde|gundello|chaathilo|heart)\w*\b.{0,15}\b(noppi\w*|pain\w*)',
      r'\bpain\w*\b.{0,12}\b(heart|chest)\b|\b(chest|heart)\b.{0,12}\bpaining\b|\bdil ka daura\b|\bstroke\b',
      r'दिल का दौरा|గుండె ?పోటు',
      r'(सीने|सीना|छाती).{0,20}(दर्द|दबाव|भारी)',
      r'(ఛాతీ|ఛాతి|చాతీ|గుండె).{0,20}(నొప్పి|బరువు|పట్టేస)',
    ]),
    'concern_breathing': _compile([
      r'\b(can ?not|couldn\x27?t|not able to|isn\x27?t|not)\b.{0,8}\bbreath\w*|\bbreathing is (difficult|hard)\b',
      r'\b(dam ghut\w*|oopiri aada\w*|upiri aada\w*|ayasam)\b|दम घुट|ఆయాసం',
      r'\b(can\x27?t|cannot|unable to|hard to|difficulty|trouble)\b.{0,12}\bbreath\w*',
      r'\bbreathing (problem|difficulty|trouble|issue)\b|\bbreathless\w*|\bshort(ness)? of breath\b',
      r'\b(saans|sans|saas)\b.{0,25}\b(nahi|nahin|dikkat|takleef|problem|phool)\b',
      r'\b(oopiri|upiri|swasa)\b.{0,25}\b(aadatledu|adatledu|ibbandi|kashtam|andatledu)\b',
      r'(सांस|साँस).{0,25}(नहीं|दिक्कत|तकलीफ|फूल)',
      r'(ఊపిరి|శ్వాస).{0,25}(ఆడ|ఇబ్బంది|కష్టం|అందడం)',
    ]),
    'concern_speech': _compile([
      r'\bslurr\w*\b|\b(can\x27?t|cannot|unable to) (speak|talk) (properly|clearly)\b',
      r'\bface\b.{0,15}\b(droop\w*|numb)\b',
      r'\b(zubaan|jubaan)\b.{0,20}\b(ladkhada\w*|lad\w*khad\w*)\b',
      r'(ज़ुबान|जुबान|आवाज़|आवाज).{0,20}लड़खड़ा',
      r'మాట(లు)?.{0,20}(తడబడ|ముద్దగా|రావడం లేదు|రావట్లేదు)',
    ]),
    'concern_fall': _compile([
      r'\bslipped (in|on|at|near)\b|\bgir ga[iy]\b|\bpaddanu\b|పడ్డాను',
      r'\bi(\x27ve| have)? (just )?(fell|fallen)(?! (asleep|ill|sick|in love|behind))\b',
      r'\bfell (down|in the|on the|off|from)\b|\b(had|took) a fall\b|\bslipped and\b',
      r'\bgir (gaya|gayi|gaye|gya|gyi|padi|pada)\b',
      r'\b(kinda|kindha|kinda) ?(padipoy\w*|paddanu|pad[aā]+nu)\b|\bpadipoy\w*\b|\bjaari padd\w*',
      r'गिर (गया|गई|गयी|गए|पड़ा|पड़ी)',
      r'(కింద పడ|పడిపోయ|జారి పడ)',
    ]),
    'concern_dizzy': _compile([
      r'\bkallu th?irugu\w*|\bhaving a (fit|seizure)\b|\bseizure\b',
      r'\bdizz\w*|\bfaint(ed|ing)?\b|\blight[ -]?headed\b|\bpassing out\b|\bhead (is )?spinning\b',
      r'\bchakk?ar\b|\bbehosh\w*',
      r'\bkallu thirug\w*|\bthala thirug\w*|\bsprha thappu\w*',
      r'चक्कर|बेहोश',
      r'(కళ్ళు|కళ్లు|కళ్ళ|తల) ?తిరుగ|స్పృహ తప్ప',
    ]),
    'concern_weakness': _compile([
      r'\b(very|severe(ly)?|extreme(ly)?|sudden(ly)?) weak\w*|\bcan\x27?t (stand|get up|move)\b|\bsudden numbness\b',
      r'\b(bahut|bohot|achanak) (zyada )?(kamzor\w*|kamjor\w*)\b|\buth nahi pa\b',
      r'\bchaala neerasam\b|\blevaleka\w*',
      r'(बहुत|अचानक).{0,10}कमज़?ोरी|उठ नहीं पा',
      r'(చాలా|ఒక్కసారిగా).{0,10}నీరసం|లేవలేక',
    ]),
    'concern_injury': _compile([
      r'\bblood\b.{0,20}\bcoming\b|\bnot waking up\b',
      r'\bsugar\b.{0,20}\b(very low|too low)\b.{0,30}\b(shaking|sweating)\b',
      r'\b(heavy |severe )?bleeding\b|\bbroke(n)? (my )?(leg|arm|hip|bone)\b|\b(badly|seriously) (hurt|injured)\b|\bserious injury\b|\bhead injury\b|\bunconscious\b',
      r'\bkhoon (beh|nikal)\w*|\bhaddi (toot|tut)\w*|\bgehri chot\b',
      r'\braktam (kaar|vast)\w*|\bpedda debba\b',
      r'खून (बह|निकल)|हड्डी टूट|गहरी चोट',
      r'రక్తం (కార|వస్త)|ఎముక విరిగ|పెద్ద దెబ్బ',
    ]),
    'concern_help': _compile([
      r'^\W*((please|aasha) )?(help|madad|sahayam)( (me|please|karo|cheyandi))*\W*$',
      r'\bi need (help|a doctor)\b|\bcall (the |a )?doctor\b|\bcall 1(08|12)\b|\bgas leak\b|\bthere is a fire\b|\b(thief|intruder) in\b|\bbroke into\b',
      r'^\W*(मदद|सहायता)( करो| कीजिए| चाहिए)?\W*$|मुझे मदद चाहिए|సాయం చేయండి|\bhelp cheyandi\b',
      r'\b(help me|save me|call (an |the )?ambulance|emergency)\b',
      r'\b(bachao|ambulance bulao|madad karo|meri madad)\b|\b(kaapadandi|kapadandi|sahayam cheyandi)\b',
      r'बचाओ|मेरी मदद|एम्बुलेंस',
      r'కాపాడండి|సహాయం చేయండి|అంబులెన్స్',
    ]),
  };

  static List<RegExp> _compile(List<String> p) =>
      p.map((s) => RegExp(s, caseSensitive: false, unicode: true)).toList();

  /// Returns the localization key of the first concern found, or null.
  String? detect(String text) {
    final t = text.toLowerCase().replaceAll('’', "'");
    for (final entry in _patterns.entries) {
      if (entry.value.any((p) => p.hasMatch(t))) return entry.key;
    }
    return null;
  }
}
