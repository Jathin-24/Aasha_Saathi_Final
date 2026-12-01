/// Allow-list for recording a dose without asking. The WHOLE sentence must be
/// a plain first-person statement that the medicine was taken. Anything else
/// that merely sounds like it leads to a yes/no question instead.
class DoseStatement {
  static const _enNoun = r'(medicine|tablet|pill|capsule|insulin)s?';
  static const _kind = r'((bp|blood pressure|sugar|diabetes) )?';

  static final List<RegExp> _patterns = [
    // English
    '(yes )?(i )?(have |ive )?(just |already )?(took|taken|had) (my |the )?$_kind$_enNoun( (just now|now|already|today))?',
    '(yes )?i (have |ive )?(just |already )?(took|taken) it( (just now|now|already))?',
    // Romanised Hindi
    '(haan )?(maine |main ne )?(apni |meri )?((bp|sugar) )?(ki |wali )?(dawai|dawa|davai|goli|tablet) (abhi )?(le li|le liya|kha li|kha liya|li|le chuki|le chuka|kha chuki|kha chuka)( hai| hoon| hun)?',
    // Hindi
    '(हाँ |हां )?(मैंने )?(अपनी |मेरी )?((बीपी|शुगर|BP) )?(की |वाली )?(दवाई|दवा|गोली|टैबलेट) (अभी )?(ले ली|ले लिया|खा ली|खा लिया|ली|ले चुकी|ले चुका)( है| हूँ| हूं)?',
    // Romanised Telugu
    '(avunu )?(nenu )?(naa )?((bp|sugar) )?(tablet|tablets|mandu|mandulu|goli|matra) (ippude )?(teesukunna|teesukunnanu|tisukunna|tisukunnanu|vesukunna|vesukunnanu|veskunna|veskunnanu|esukunnanu)( andi| amma)?',
    // Telugu
    '(అవును )?(నేను )?(నా )?((బీపీ|షుగర్|bp) )?(మందు|మందులు|మాత్ర|మాత్రలు|టాబ్లెట్|tablet) (ఇప్పుడే )?(తీసుకున్నాను|వేసుకున్నాను|మింగేశాను|వేసేసుకున్నాను)( అండి| అమ్మా)?',
  ].map((p) => RegExp('^(?:$p)\$', caseSensitive: false, unicode: true)).toList();

  static bool isExplicit(String text) {
    final t = text
        .toLowerCase()
        .replaceAll(RegExp(r"['’]"), '')
        .replaceAll(RegExp(r'[.,!।]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return _patterns.any((p) => p.hasMatch(t));
  }
}
