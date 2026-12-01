import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/repository.dart';

/// Confirmation, countdown and cancellation state machine. Every external
/// action here is SIMULATED: no call, message or location leaves the device.
class EmergencyService {
  EmergencyService(this.repo);
  final Repository repo;

  static const confirmationWindow = Duration(seconds: 30);
  static const countdownLength = Duration(seconds: 10);

  DateTime? _deadline;

  EmergencyEvent? get active => repo.emergencies.where((e) => e.isActive).lastOrNull;

  int get secondsLeft {
    if (_deadline == null || active == null) return 0;
    final ms = _deadline!.difference(repo.clock()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  /// Opens the "do you need help?" question. Reuses an already active event.
  EmergencyEvent raise(String concernKey) {
    final existing = active;
    if (existing != null) return existing;
    final now = repo.clock();
    final event = EmergencyEvent(id: newId('emg', now), createdAt: now, concernKey: concernKey)
      ..log.add('emg_log_asked');
    repo.emergencies.add(event);
    _deadline = now.add(confirmationWindow);
    repo.log(ActivityType.emergency, 'act_emergency_asked');
    return event;
  }

  /// The elder confirmed: start the cancellable countdown.
  bool confirm() {
    final e = active;
    if (e == null || e.status != EmergencyStatus.awaitingConfirmation) return false;
    e.status = EmergencyStatus.countdown;
    e.log.add('emg_log_countdown');
    _deadline = repo.clock().add(countdownLength);
    return true;
  }

  bool cancel() {
    final e = active;
    if (e == null) return false;
    e.status = EmergencyStatus.cancelled;
    e.resolvedAt = repo.clock();
    e.log.add('emg_log_cancelled');
    _deadline = null;
    repo.log(ActivityType.emergency, 'act_emergency_cancelled');
    return true;
  }

  /// Call about once a second. Returns the event when its state changed.
  EmergencyEvent? tick() {
    final e = active;
    if (e == null) return null;
    if (_deadline == null) {
      // Restored after a restart: never resume a countdown silently.
      return _unconfirmed(e);
    }
    if (repo.clock().isBefore(_deadline!)) return null;
    return e.status == EmergencyStatus.countdown ? _simulateAlert(e) : _unconfirmed(e);
  }

  EmergencyEvent _simulateAlert(EmergencyEvent e) {
    e.status = EmergencyStatus.alertSimulated;
    e.resolvedAt = repo.clock();
    _deadline = null;
    final contact = repo.guardians.where((g) => g.isEmergencyContact).firstOrNull;
    if (contact != null) e.log.add('emg_log_call');
    if (repo.alertGuardian(AlertCategory.emergency, 'alert_emergency')) {
      e.log.addAll(['emg_log_guardian', 'emg_log_location']);
    } else {
      e.log.add('emg_log_no_contact');
    }
    repo.log(ActivityType.emergency, 'act_emergency_alert');
    return e;
  }

  /// No answer is not a medical confirmation: it is recorded as a concern.
  EmergencyEvent _unconfirmed(EmergencyEvent e) {
    e.status = EmergencyStatus.unconfirmedConcern;
    e.resolvedAt = repo.clock();
    _deadline = null;
    e.log.add('emg_log_unconfirmed');
    if (repo.alertGuardian(AlertCategory.emergency, 'alert_unconfirmed_concern')) {
      e.log.add('emg_log_guardian');
    }
    repo.log(ActivityType.emergency, 'act_emergency_unconfirmed');
    return e;
  }
}
