import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/repository.dart';

enum ReminderKind { first, repeat, becameUnconfirmed, becameMissed }

class ReminderAction {
  const ReminderAction(this.kind, this.event);
  final ReminderKind kind;
  final MedicineEvent event;
}

enum ConfirmOutcome { confirmed, alreadyTaken, nothingDue, needsChoice, notFound }

class ConfirmResult {
  const ConfirmResult(this.outcome, {this.event, this.choices = const []});
  final ConfirmOutcome outcome;
  final MedicineEvent? event;
  final List<MedicineEvent> choices;
}

/// Deterministic dose tracking. Never gives or changes dosage information.
class MedicineService {
  MedicineService(this.repo);
  final Repository repo;

  /// How early a dose may be confirmed.
  static const earlyWindow = Duration(minutes: 60);

  DateTime get _now => repo.clock();

  /// Creates today's dose records for active medicines (idempotent).
  void ensureToday() {
    final now = _now;
    final today = dayKey(now);
    for (final m in repo.medicines.where((m) => m.active)) {
      final at = DateTime(now.year, now.month, now.day, m.hour, m.minute);
      if (at.isBefore(m.createdAt)) continue;
      final id = '${m.id}@$today';
      if (repo.medicineEvents.any((e) => e.id == id)) continue;
      repo.medicineEvents.add(
        MedicineEvent(
          id: id,
          medicineId: m.id,
          medicineName: m.name,
          type: m.type,
          scheduledAt: at,
        ),
      );
    }
  }

  List<MedicineEvent> today() {
    ensureToday();
    final key = dayKey(_now);
    return repo.medicineEvents.where((e) => dayKey(e.scheduledAt) == key).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  List<MedicineEvent> missedOrUnconfirmed() => today()
      .where((e) => e.status == DoseStatus.missed || e.status == DoseStatus.unconfirmed)
      .toList();

  /// Open doses that are due now or within [earlyWindow].
  List<MedicineEvent> confirmable() {
    final now = _now;
    final limit = now.add(earlyWindow);
    ensureToday();
    final todayKey = dayKey(now);
    final window = Duration(minutes: repo.settings.missedAfterMinutes);
    final inactive = {
      for (final m in repo.medicines)
        if (!m.active) m.id,
    };
    // A late-night dose stays confirmable just after midnight.
    return repo.medicineEvents
        .where(
          (e) =>
              e.status != DoseStatus.taken &&
              !e.scheduledAt.isAfter(limit) &&
              !inactive.contains(e.medicineId) &&
              (dayKey(e.scheduledAt) == todayKey || now.isBefore(e.scheduledAt.add(window))),
        )
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  /// Advances every unresolved dose. Also closes out earlier days.
  List<ReminderAction> tick() {
    ensureToday();
    final actions = <ReminderAction>[];
    for (final e in repo.medicineEvents) {
      final a = advance(e, _now);
      if (a != null) actions.add(a);
    }
    return actions;
  }

  /// One step of the reminder state machine:
  /// reminder, one repeat, unconfirmed, and finally missed.
  ReminderAction? advance(MedicineEvent e, DateTime now) {
    if (e.status == DoseStatus.taken || e.status == DoseStatus.missed) return null;
    if (now.isBefore(e.scheduledAt)) return null;
    final s = repo.settings;
    final medicine = repo.medicines.where((m) => m.id == e.medicineId).firstOrNull;
    if (medicine != null && !medicine.active) return null;
    final remind = medicine?.remind ?? true;
    final params = {'medicine': e.medicineName, 'time': clockText(e.scheduledAt)};

    if (!now.isBefore(e.scheduledAt.add(Duration(minutes: s.missedAfterMinutes)))) {
      e.status = DoseStatus.missed;
      repo.log(ActivityType.medicine, 'act_missed', params);
      if (!e.guardianNotified) {
        e.guardianNotified = repo.alertGuardian(AlertCategory.medicine, 'alert_missed', params);
      }
      return ReminderAction(ReminderKind.becameMissed, e);
    }
    if (!remind || e.status == DoseStatus.unconfirmed) return null;

    final waited =
        e.lastRemindedAt == null ||
        !now.isBefore(e.lastRemindedAt!.add(Duration(minutes: s.repeatAfterMinutes)));
    if (!waited) return null;

    if (e.reminderCount < 2) {
      e.reminderCount++;
      e.lastRemindedAt = now;
      repo.log(
        ActivityType.medicine,
        e.reminderCount == 1 ? 'act_reminded' : 'act_repeated',
        params,
      );
      return ReminderAction(e.reminderCount == 1 ? ReminderKind.first : ReminderKind.repeat, e);
    }
    e.status = DoseStatus.unconfirmed;
    repo.log(ActivityType.medicine, 'act_unconfirmed', params);
    e.guardianNotified = repo.alertGuardian(AlertCategory.medicine, 'alert_unconfirmed', params);
    return ReminderAction(ReminderKind.becameUnconfirmed, e);
  }

  /// Confirms exactly one dose. Asks instead of guessing when ambiguous, and
  /// reports an earlier confirmation instead of recording a second one.
  ConfirmResult confirm({String? eventId, MedicineType? type, String? name}) {
    final todays = today();
    final earlier = confirmable().where((e) => !todays.contains(e));
    final all = [...earlier, ...todays];
    bool matches(MedicineEvent e) =>
        (eventId == null || e.id == eventId) &&
        (type == null || e.type == type) &&
        (name == null || e.medicineName.toLowerCase() == name.toLowerCase());

    final scoped = all.where(matches).toList();
    if (scoped.isEmpty) {
      return ConfirmResult(all.isEmpty ? ConfirmOutcome.nothingDue : ConfirmOutcome.notFound);
    }
    final open = confirmable().where(matches).toList();
    if (open.isEmpty) {
      final taken = scoped.where((e) => e.status == DoseStatus.taken).toList();
      return taken.isEmpty
          ? const ConfirmResult(ConfirmOutcome.nothingDue)
          : ConfirmResult(ConfirmOutcome.alreadyTaken, event: taken.last);
    }
    // A just-taken dose of the same kind makes an unnamed second confirmation
    // more likely a repeat than a new dose.
    if (eventId == null &&
        scoped.any(
          (e) => e.takenAt != null && _now.difference(e.takenAt!) < const Duration(minutes: 30),
        )) {
      return ConfirmResult(ConfirmOutcome.needsChoice, choices: open);
    }
    if (open.length > 1) return ConfirmResult(ConfirmOutcome.needsChoice, choices: open);

    final e = open.single;
    e.status = DoseStatus.taken;
    e.takenAt = _now;
    repo.log(ActivityType.medicine, 'act_taken', {
      'medicine': e.medicineName,
      'time': clockText(e.scheduledAt),
    });
    return ConfirmResult(ConfirmOutcome.confirmed, event: e);
  }

  /// Guardian-only schedule edit. Today's untouched dose is rebuilt.
  void upsert(Medicine medicine) {
    final i = repo.medicines.indexWhere((m) => m.id == medicine.id);
    var updated = medicine;
    if (i >= 0) {
      final old = repo.medicines[i];
      final retimed = old.hour != medicine.hour || old.minute != medicine.minute;
      if (retimed || (!old.active && medicine.active)) updated = medicine.copyWith(createdAt: _now);
      // A retimed or switched-off dose must not later count as missed.
      repo.medicineEvents.removeWhere(
        (e) =>
            e.medicineId == medicine.id &&
            dayKey(e.scheduledAt) == dayKey(_now) &&
            (e.status == DoseStatus.pending &&
                    (e.reminderCount == 0 || retimed || !medicine.active) ||
                e.status == DoseStatus.unconfirmed && (retimed || !medicine.active)),
      );
      repo.medicines[i] = updated;
    } else {
      repo.medicines.add(updated);
    }
    repo.log(ActivityType.system, 'act_schedule_changed', {'medicine': updated.name});
    ensureToday();
  }

  void remove(String medicineId) {
    repo.medicines.removeWhere((m) => m.id == medicineId);
    repo.medicineEvents.removeWhere(
      (e) => e.medicineId == medicineId && e.status == DoseStatus.pending,
    );
  }
}
