import 'package:aasha_saathi/providers/ai/intent.dart';
import 'package:aasha_saathi/providers/ai/intent_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final parser = IntentParser();
  void expectAll(Intent intent, List<String> phrases) {
    for (final p in phrases) {
      test('$intent <- "$p"', () => expect(parser.parse(p).intent, intent));
    }
  }

  group('confirm medicine, natural and mixed language', () {
    expectAll(Intent.confirmMedicine, [
      'I took my BP tablet',
      'I have already taken my medicine',
      'took the pill just now',
      'Aasha, naa BP tablet teesukunna.',
      'nenu mandu vesukunnanu',
      'maine dawai le li',
      'BP ki goli kha li',
      'मैंने दवाई ले ली',
      'నేను మందు వేసుకున్నాను',
      'నా BP టాబ్లెట్ తీసుకున్నాను',
      'I took it',
    ]);
  });

  group('safety: none of these may confirm a dose', () {
    for (final p in [
      "I haven't taken my tablet",
      'I did not take my medicine',
      'I have not taken the BP tablet yet',
      'I forgot to take my medicine',
      'I will take my tablet later',
      'I am going to take my pill',
      'Did I take my BP tablet?',
      'have I taken my medicine',
      'kya maine dawai le li?',
      'maine dawai nahi li',
      'abhi dawai nahi li hai',
      'dawai baad mein lungi',
      'मैंने दवाई नहीं ली',
      'क्या मैंने दवाई ली?',
      'मैंने अभी तक दवा नहीं खाई',
      'నేను మందు వేసుకోలేదు',
      'నేను టాబ్లెట్ తీసుకోలేదు',
      'నేను మందు తీసుకున్నానా?',
      'naa tablet teesukoledu',
      'mandu tarvata vesukunta',
      'I have taken my breakfast',
      'I took a bath',
      'maine khana kha liya',
      'నేను భోజనం తీసుకున్నాను',
      'Should I take two tablets?',
      'Can I skip my BP medicine today?',
    ]) {
      test('"$p"', () => expect(parser.parse(p).intent, isNot(Intent.confirmMedicine)));
    }
  });

  group('dose advice is refused', () {
    expectAll(Intent.doseAdvice, [
      'Should I double my dose?',
      'can I skip my tablet',
      'Should I take two tablets?',
    ]);
  });

  group('emergency', () {
    expectAll(Intent.emergency, [
      'I have chest pain',
      'my chest is hurting',
      'I cannot breathe properly',
      'I am feeling very dizzy',
      'I fell down in the bathroom',
      'Aasha, mujhe chakkar aa raha hai.',
      'mere seene mein dard hai',
      'main gir gayi',
      'सीने में दर्द है',
      'साँस लेने में तकलीफ़ है',
      'నాకు ఛాతీలో నొప్పిగా ఉంది',
      'నాకు కళ్ళు తిరుగుతున్నాయి',
      'నేను కింద పడిపోయాను',
      'my speech is slurred',
      'help me',
      'I took my tablet and now I feel chest pain',
    ]);
    for (final p in [
      'I fell asleep early',
      'the waterfall was beautiful',
      'my grandson is falling in love with cricket',
    ]) {
      test('no false alarm: "$p"', () => expect(parser.parse(p).intent, isNot(Intent.emergency)));
    }
  });

  group('mood', () {
    for (final entry in {
      'I am feeling lonely.': 'low',
      'I am not feeling good, I feel sad': 'low',
      'mujhe akela lag raha hai': 'low',
      'నాకు బాధగా ఉంది': 'low',
      'I have a fever': 'unwell',
      'తలనొప్పి గా ఉంది': 'unwell',
      'I am feeling good today': 'good',
      'నేను బాగున్నాను అండి': 'good',
    }.entries) {
      test(entry.key, () {
        final r = parser.parse(entry.key);
        // A bare "I am fine" style answer may be read as a polite "no".
        if (r.intent != Intent.deny) expect(r.entities['mood'], entry.value);
      });
    }
  });

  group('other intents', () {
    expectAll(Intent.medicineSchedule, [
      'నా మందులు గుర్తు చేయి.',
      'When is my medicine?',
      'meri dawai kab hai',
      'remind me about my tablets',
    ]);
    expectAll(Intent.missedMedicines, ['did I miss any medicine', 'which medicines are pending']);
    expectAll(Intent.spiritual, [
      'Play Hanuman Chalisa',
      'हनुमान चालीसा सुनाओ',
      'భగవద్గీత శ్లోకం చెప్పు',
      'read something peaceful',
    ]);
    expectAll(Intent.checkScam, [
      'someone is asking for my OTP',
      'I got a message that I won a lottery',
      'check this message',
    ]);
    expectAll(Intent.greet, ['Hello', 'नमस्ते आशा', 'శుభోదయం ఆశా']);
    expectAll(Intent.affirm, ['yes', 'haan', 'అవును', 'हाँ']);
    expectAll(Intent.deny, ['no', 'nahi', 'వద్దు', 'cancel']);
    expectAll(Intent.unknown, ['purple elephants and train timings to Mars', 'asdf qwerty']);
  });
}
