import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.demo();
  });

  for (final entry in {
    'I have chest pain': 'concern_chest',
    'I am very dizzy': 'concern_dizzy',
    'I fell down': 'concern_fall',
  }.entries) {
    test('${entry.value} opens a confirmation, not an alert', () async {
      await h.app.handleUtterance(entry.key);
      expect(h.app.emergency.active!.status, EmergencyStatus.awaitingConfirmation);
      expect(h.app.emergency.active!.concernKey, entry.value);
      expect(h.repo.alerts, isEmpty);
    });
  }

  test('confirmation, countdown and simulated guardian alert', () async {
    await h.app.handleUtterance('I have chest pain');
    await h.app.handleUtterance('yes');
    expect(h.app.emergency.active!.status, EmergencyStatus.countdown);
    h.clock.advance(const Duration(seconds: 9));
    await h.app.onTick();
    expect(h.repo.alerts.where((a) => a.category == AlertCategory.emergency), isEmpty);
    h.clock.advance(const Duration(seconds: 1));
    await h.app.onTick();
    final event = h.repo.emergencies.single;
    expect(event.status, EmergencyStatus.alertSimulated);
    expect(event.log, containsAll(['emg_log_call', 'emg_log_guardian', 'emg_log_location']));
    expect(h.repo.alerts.last.simulated, isTrue);
    expect(h.app.reply, contains('No real call'));
  });

  test('cancellation during countdown sends nothing', () async {
    await h.app.pressHelp();
    await h.app.confirmEmergency();
    await h.app.cancelEmergency();
    h.clock.advance(const Duration(minutes: 1));
    await h.app.onTick();
    expect(h.repo.emergencies.single.status, EmergencyStatus.cancelled);
    expect(h.repo.alerts.where((a) => a.category == AlertCategory.emergency), isEmpty);
  });

  test('silence is recorded as an unconfirmed concern', () async {
    await h.app.handleUtterance('I fell down');
    h.clock.advance(const Duration(seconds: 31));
    await h.app.onTick();
    expect(h.repo.emergencies.single.status, EmergencyStatus.unconfirmedConcern);
    expect(h.repo.alerts.single.messageKey, 'alert_unconfirmed_concern');
  });

  test('emergency alerts ignore the other notification switches', () async {
    h.repo.settings
      ..notifyMedicine = false
      ..notifyScam = false
      ..notifyMood = false;
    await h.app.pressHelp();
    await h.app.confirmEmergency();
    h.clock.advance(const Duration(seconds: 11));
    await h.app.onTick();
    expect(h.repo.alerts.single.category, AlertCategory.emergency);
  });

  test('without contacts it does not pretend anyone was notified', () async {
    h.repo.guardians.clear();
    await h.app.pressHelp();
    await h.app.confirmEmergency();
    h.clock.advance(const Duration(seconds: 11));
    await h.app.onTick();
    expect(h.repo.emergencies.single.log, contains('emg_log_no_contact'));
    expect(h.repo.emergencies.single.log, isNot(contains('emg_log_guardian')));
  });

  test('a countdown restored after restart never fires silently', () async {
    await h.app.pressHelp();
    await h.app.confirmEmergency();
    final restored = Harness();
    restored.store.data.addAll(h.store.data);
    restored.repo.load();
    await restored.app.onTick();
    expect(restored.repo.emergencies.single.status, EmergencyStatus.unconfirmedConcern);
    expect(Repository(restored.store, restored.clock.call).emergencies.single.isActive, isFalse);
  });
}
