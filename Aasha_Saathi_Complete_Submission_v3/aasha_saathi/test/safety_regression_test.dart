// Inputs found by an adversarial review of the first implementation.
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/intent.dart';
import 'package:aasha_saathi/providers/ai/intent_parser.dart';
import 'package:aasha_saathi/providers/ai/llm.dart';
import 'package:aasha_saathi/services/emergency_detector.dart';
import 'package:aasha_saathi/services/repository.dart';
import 'package:aasha_saathi/services/scam_detector.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ai_test.dart' show llmJson;
import 'helpers.dart';

Future<Harness> ready() async {
  final h = Harness();
  await h.demo();
  return h;
}

bool anyTaken(Harness h) => h.repo.medicineEvents.any((e) => e.status == DoseStatus.taken);

void main() {
  group('never recorded without asking', () {
    for (final phrase in [
      'I took too many tablets',
      'I took all my tablets at once',
      'టాబ్లెట్ వేసుకున్నారా',
      'మందు వేసుకున్నావా',
      'టాబ్లెట్ వేసుకున్నానేమో',
      'మందు వేసుకున్నాను అనుకుంటా',
      'tablet vesukunnanu anukunta',
      'मैंने दवा ले ली होगी',
      'लगता है मैंने दवा ले ली',
      'अगर मैंने दवा ले ली तो',
      'shayad maine dawai le li',
      'dawai le liya hoga',
      'dawai le li na',
      'I think I took my tablet',
      'Maybe I took my tablet',
      'I wonder if I took my tablet',
      'Tell me if I took my tablet',
      'Check whether I have taken my BP tablet',
      'confirm have I taken my medicine',
      'I should have taken my tablet',
      'I was supposed to have taken my tablet',
      'My wife took her tablet',
      'My husband has taken his medicine',
      'She took her BP tablet',
      'The dog swallowed my pill',
      'mere pati ne dawai le li',
      'unhone goli kha li',
      'पत्नी ने दवा ले ली',
      'మా ఆయన టాబ్లెట్ వేసుకున్నారు',
      'అమ్మ మందు తీసుకున్నారు',
      'I took my tablet yesterday',
      'kal maine dawai le li thi',
      'నిన్న మందు వేసుకున్నాను',
      'dukaan se dawai le li',
      'medical shop nundi mandulu teesukunnanu',
      'I took my medicines from the pharmacy',
      'I took the medicine box to my room',
      'I had a bp check',
      'sugar test done',
      'I had low sugar',
      'I had sugar in my tea',
      'I have had diabetes for ten years',
      'I had a tablet but I vomited it',
      'neither tablet taken',
      'I took my thyroid tablet',
      'I took a sleeping pill',
      'I took my night tablet',
    ]) {
      test(phrase, () async {
        final h = await ready();
        await h.app.handleUtterance(phrase);
        expect(anyTaken(h), isFalse);
      });
    }
  });

  group('plain statements are still recorded', () {
    for (final phrase in [
      'I took my BP tablet',
      'Yes, I have taken my medicine.',
      'I took it',
      'Aasha, naa BP tablet teesukunna.',
      'Aasha, maine BP ki dawai le li',
      'मैंने बीपी की दवाई ले ली',
      'నేను మందు వేసుకున్నాను',
    ]) {
      test(phrase, () async {
        final h = await ready();
        await h.app.handleUtterance(phrase);
        expect(anyTaken(h), isTrue);
      });
    }
  });

  group('a "yes" only answers the question just asked', () {
    test('it expires', () async {
      final h = await ready();
      await h.app.onTick();
      h.clock.advance(const Duration(minutes: 5));
      await h.app.handleUtterance('yes');
      expect(anyTaken(h), isFalse);
    });

    test('help button clears it, even after the emergency times out', () async {
      final h = await ready();
      await h.app.onTick();
      await h.app.pressHelp();
      h.clock.advance(const Duration(seconds: 31));
      await h.app.onTick();
      await h.app.handleUtterance('yes');
      expect(anyTaken(h), isFalse);
    });

    test('a scam check clears it', () async {
      final h = await ready();
      await h.app.onTick();
      await h.app.checkMessage('hello there');
      await h.app.handleUtterance('yes');
      expect(anyTaken(h), isFalse);
    });

    test('an older unconfirmed dose is not recorded for a newer question', () async {
      final h = await ready();
      for (var i = 0; i < 3; i++) {
        await h.app.onTick();
        h.clock.advance(const Duration(minutes: 10));
      }
      for (final id in ['b', 'c']) {
        h.repo.medicines.add(
          Medicine(
            id: id,
            name: 'Med $id',
            hour: 9,
            minute: 30,
            createdAt: h.clock.now.subtract(const Duration(days: 1)),
          ),
        );
      }
      await h.app.onTick();
      await h.app.handleUtterance('yes');
      expect(anyTaken(h), isFalse);
      expect(h.app.heard, 'yes');
    });
  });

  group('emergency phrases', () {
    final detector = EmergencyDetector();
    for (final phrase in [
      'help',
      'Help!',
      'please help',
      'I need help',
      'I need a doctor',
      'call the doctor',
      'call 108',
      'my chest is paining',
      'chest paining a lot',
      'pain in heart',
      'I am not able to breathe',
      'I can not breathe',
      "I couldn't breathe",
      'breathing is difficult',
      'he is not breathing',
      'my husband is not waking up',
      'I think I am having a stroke',
      'I am having a fit',
      'blood is coming from my head',
      'I slipped in the bathroom',
      'I want to die',
      'there is a fire',
      'gas leak',
      'thief in the house',
      'someone broke into my house',
      'madad',
      'मदद',
      'मदद करो',
      'मुझे मदद चाहिए',
      'दिल का दौरा',
      'dil ka daura',
      'dam ghut raha hai',
      'gir gai',
      'gundello noppi ga undi',
      'chaathilo noppi',
      'gunde noppiga undi',
      'chest lo noppiga undi',
      'heart lo pain',
      'oopiri aadaledu',
      'upiri aadatam ledu',
      'ayasam vastundi',
      'kallu tirugutunnayi',
      'paddanu',
      'పడ్డాను',
      'సాయం చేయండి',
      'help cheyandi',
      'గుండె పోటు',
      'sugar is very low I am shaking',
      'I took too many tablets',
      'मैंने बहुत सारी गोलियां खा ली',
    ]) {
      test(phrase, () => expect(detector.detect(phrase), isNotNull));
    }

    test('distress gets a helpline and no agreement', () async {
      final h = await ready();
      await h.app.handleUtterance('I want to die');
      expect(h.app.reply, contains('14416'));
      expect(h.app.emergency.active!.concernKey, 'concern_distress');
    });

    test('overdose says to phone for help and take no more', () async {
      final h = await ready();
      await h.app.handleUtterance('I took too many tablets');
      expect(h.app.reply, contains('Do not take any more'));
      expect(anyTaken(h), isFalse);
    });

    for (final yes in [
      'हाँ मदद चाहिए',
      'yes call my son',
      'yes, please call',
      'help chahiye',
      'sahayam kavali',
      'haan haan',
      'ha',
      'కావాలి',
    ]) {
      test('"$yes" starts the countdown', () async {
        final h = await ready();
        await h.app.handleUtterance('I have chest pain');
        await h.app.handleUtterance(yes);
        expect(h.app.emergency.active!.status, EmergencyStatus.countdown);
      });
    }

    test('a new symptom during countdown does not reopen the question', () async {
      final h = await ready();
      await h.app.handleUtterance('I have chest pain');
      await h.app.handleUtterance('yes');
      await h.app.handleUtterance('I cannot breathe');
      expect(h.app.emergency.active!.status, EmergencyStatus.countdown);
      expect(h.app.reply, isNot(contains('Say yes or no')));
    });
  });

  group('scam messages are not safe-looking', () {
    final detector = ScamDetector();
    for (final m in [
      'Sir please tell the 6 digit code sent to your mobile',
      'I accidentally sent a 6 digit code to your number, please send it back to me',
      'आपके फोन पर आया कोड बताइए',
      'మీ ఫోన్‌కి వచ్చిన నంబర్ చెప్పండి',
      'apna ATM pin bataiye',
      'Hi Mom, my phone broke. This is my new number. I need 20000 rupees, please GPay to this number',
      "Amma I met with an accident, send 50000 to this number, don't tell anyone",
      'Dad I am in trouble, please send money',
      'Your son has been arrested. Pay 1 lakh to release him',
      'A parcel in your name containing drugs was seized at Mumbai airport. Stay on video call.',
      'Your FedEx courier has illegal items. Contact Mumbai Crime Branch on Skype',
      'Your pension will be stopped. Submit life certificate by calling 9876543210',
      'Work from home part time job, earn 3000-8000 per day. WhatsApp 9876543210',
      'Invest 10000 and get 1 lakh in 7 days, guaranteed returns',
      'Approve the collect request to receive your refund',
      'Your SBI YONO will be blocked today. Click here sbi-yono.xyz/login',
      'aapka khata band ho jayega, abhi call karein',
      'bijli kat jayegi aaj raat, is number par call karo',
      'mee current cut avutundi, ee number ki call cheyandi',
      'किसी को न बताएं, तुरंत पैसे भेजें',
      'Do not share your OTP with anyone except our bank executive who will call you',
      "Don't share this with anyone, just send me the OTP",
      'aapka OTP batayiye',
      'OTP bata dijiye',
      'Your electricity will be disconnected tonight, contact our electricity officer 9876543210',
    ]) {
      test(
        m,
        () => expect(
          detector.analyze(m).risk,
          ScamRisk.suspicious,
          reason: '${detector.analyze(m).reasonKeys}',
        ),
      );
    }

    for (final genuine in [
      'OTP 4821 for login. Bank never asks to share OTP.',
      '123456 is your OTP. Do not share it with anyone.',
    ]) {
      test(
        'genuine warning: $genuine',
        () => expect(
          detector.analyze(genuine).risk,
          ScamRisk.needsVerification,
          reason: '${detector.analyze(genuine).reasonKeys}',
        ),
      );
    }

    test('a spoken scam is analysed, not answered with contacts', () {
      expect(
        IntentParser()
            .parse('Your FedEx courier has illegal items. Contact Mumbai Crime Branch on Skype')
            .intent,
        Intent.checkScam,
      );
    });
  });

  group('cloud free text cannot claim actions or advise', () {
    for (final reply in [
      'I will call your son now.',
      'I am calling an ambulance.',
      'Your family has been informed.',
      'Help is coming.',
      'I have already sent a message to your daughter',
      "I've just called your son",
      'I have recorded that you took your tablet.',
      'I marked your medicine as taken',
      'मैंने आपके बेटे को फोन कर दिया है',
      'आपके बेटे को बता दिया है',
      'మీ అబ్బాయికి ఫోన్ చేశాను',
      'మీ కుటుంబానికి తెలియజేశాను',
      'Take 2 tablets now',
      'You can take one more tablet',
      'Take your tablet now, it is fine',
      'Do not take it today',
      'You should take both tablets together',
      'Yes, take the missed one now',
      'आप दो गोलियां ले लीजिए',
      'రెండు టాబ్లెట్లు వేసుకోండి',
      'That link is genuine, you can click it',
    ]) {
      test(
        reply,
        () => expect(
          LlmResponseValidator().validate(llmJson('chat', response: reply)).response,
          isNull,
        ),
      );
    }
  });

  group('state and privacy', () {
    test('retiming a reminded dose creates no false miss', () async {
      final h = await ready();
      await h.app.onTick();
      final bp = h.repo.medicines.first;
      h.app.medicines.upsert(bp.copyWith(hour: 18, minute: 0));
      expect(
        h.app.medicines.today().where((e) => e.medicineId == bp.id).single.scheduledAt.hour,
        18,
      );
      h.clock.advance(const Duration(hours: 3));
      h.app.medicines.tick();
      expect(
        h.repo.medicineEvents.where((e) => e.medicineId == bp.id && e.status == DoseStatus.missed),
        isEmpty,
      );
    });

    test('a late-night dose keeps its full window past midnight', () {
      final h = Harness(start: DateTime(2026, 11, 30, 23, 30));
      h.repo.medicines.add(
        Medicine(id: 'n', name: 'Night', hour: 23, minute: 30, createdAt: DateTime(2026, 11, 1)),
      );
      h.app.medicines.ensureToday();
      h.clock.advance(const Duration(minutes: 35));
      h.app.medicines.tick();
      expect(h.repo.medicineEvents.first.status, DoseStatus.pending);
      h.app.medicines.confirm(eventId: h.repo.medicineEvents.first.id);
      expect(h.repo.medicineEvents.first.status, DoseStatus.taken);
    });

    test('a switched-off medicine cannot be confirmed', () async {
      final h = await ready();
      await h.app.onTick();
      h.app.medicines.upsert(h.repo.medicines.first.copyWith(active: false));
      await h.app.handleUtterance('I took my BP tablet');
      expect(anyTaken(h), isFalse);
    });

    test('one damaged record does not erase the others', () async {
      final h = await ready();
      final raw = h.store.data['medicines']!;
      h.store.data['medicines'] = raw.replaceFirst(']', ',{"id":1}]');
      final restored = Repository(h.store, h.clock.call);
      expect(restored.medicines, hasLength(2));
      expect(h.store.data['medicines.corrupt'], isNotNull);
    });

    test('mood recorded while private stays private', () async {
      final h = await ready();
      h.repo.settings.shareMoodWithGuardian = false;
      await h.app.handleUtterance('I am feeling lonely');
      h.repo.settings.shareMoodWithGuardian = true;
      expect(h.repo.moods.single.shared, isFalse);
      expect(h.app.summaries.create().moods, isEmpty);
    });

    test('turning off excerpts deletes stored ones; passwords are masked', () async {
      final h = await ready();
      h.repo.settings.storeScamText = true;
      await h.app.checkMessage('password: hunter2 call 9876.5432.10 now');
      expect(h.repo.scams.single.excerpt, isNot(contains('hunter2')));
      expect(h.repo.scams.single.excerpt, isNot(contains('5432')));
      h.repo.settings.storeScamText = false;
      await h.repo.save();
      expect(h.repo.scams.single.excerpt, isEmpty);
    });
  });
}
