import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/medicine_service.dart';
import 'package:aasha_saathi/services/repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.demo();
  });
  MedicineEvent bp() => h.app.medicines.today().firstWhere((e) => e.type == MedicineType.bp);

  test('schedule creates one dose per active medicine and is idempotent', () {
    h.app.medicines.ensureToday();
    h.app.medicines.ensureToday();
    expect(h.app.medicines.today(), hasLength(2));
  });

  test('a medicine added after its time is not shown as missed today', () {
    h.app.medicines.upsert(
      Medicine(id: 'x', name: 'Early', hour: 6, minute: 0, createdAt: h.clock.now),
    );
    expect(h.app.medicines.today().where((e) => e.medicineName == 'Early'), isEmpty);
  });

  test('reminder, one repeat, unconfirmed, then missed', () {
    List<ReminderKind> tick() => h.app.medicines.tick().map((a) => a.kind).toList();
    expect(tick(), [ReminderKind.first]);
    expect(tick(), isEmpty);
    expect(bp().status, DoseStatus.pending);
    h.clock.advance(const Duration(minutes: 10));
    expect(tick(), [ReminderKind.repeat]);
    h.clock.advance(const Duration(minutes: 10));
    expect(tick(), [ReminderKind.becameUnconfirmed]);
    expect(bp().status, DoseStatus.unconfirmed);
    expect(h.repo.alerts, hasLength(1));
    expect(h.repo.alerts.single.simulated, isTrue);
    h.clock.now = bp().scheduledAt.add(const Duration(minutes: 120));
    expect(tick(), contains(ReminderKind.becameMissed));
    expect(bp().status, DoseStatus.missed);
    expect(h.repo.alerts, hasLength(1), reason: 'no duplicate alert');
  });

  test('guardian alert follows the notification preference', () {
    h.repo.settings.notifyMedicine = false;
    for (var i = 0; i < 3; i++) {
      h.app.medicines.tick();
      h.clock.advance(const Duration(minutes: 10));
    }
    expect(bp().status, DoseStatus.unconfirmed);
    expect(h.repo.alerts, isEmpty);
  });

  test('confirmation records a timestamp and persists across restart', () async {
    final result = h.app.medicines.confirm(type: MedicineType.bp);
    expect(result.outcome, ConfirmOutcome.confirmed);
    await h.repo.save();
    final restored = Repository(h.store, h.clock.call);
    final event = restored.medicineEvents.firstWhere((e) => e.type == MedicineType.bp);
    expect(event.status, DoseStatus.taken);
    expect(event.takenAt, h.clock.now);
  });

  test('a second confirmation is not recorded twice', () {
    h.app.medicines.confirm(type: MedicineType.bp);
    final again = h.app.medicines.confirm(type: MedicineType.bp);
    expect(again.outcome, ConfirmOutcome.alreadyTaken);
  });

  test('a dose far in the future cannot be confirmed', () {
    expect(h.app.medicines.confirm(type: MedicineType.diabetes).outcome, ConfirmOutcome.nothingDue);
  });

  test('two open doses require a choice instead of a guess', () {
    h.clock.advance(const Duration(hours: 3));
    expect(h.app.medicines.confirm().outcome, ConfirmOutcome.needsChoice);
    expect(h.app.medicines.today().where((e) => e.status == DoseStatus.taken), isEmpty);
  });

  test('an open dose from yesterday is closed as missed', () {
    h.app.medicines.ensureToday();
    h.clock.advance(const Duration(days: 1));
    h.app.medicines.tick();
    final old = h.repo.medicineEvents.where((e) => e.scheduledAt.day == 30);
    expect(old.every((e) => e.status == DoseStatus.missed), isTrue);
  });

  test('inactive medicine gets no dose', () {
    final m = h.repo.medicines.last;
    h.app.medicines.upsert(m.copyWith(active: false));
    expect(h.app.medicines.today().where((e) => e.medicineId == m.id), isEmpty);
  });
}
