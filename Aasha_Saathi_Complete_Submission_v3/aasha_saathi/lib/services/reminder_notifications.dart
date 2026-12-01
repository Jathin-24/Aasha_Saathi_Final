import 'package:aasha_saathi/localization/strings.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Daily Android reminders that work while the app is closed. Browsers cannot
/// schedule these, so on the web only in-app reminders are used.
class ReminderNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String _lastSignature = '';

  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> _initialise() async {
    if (!supported) return false;
    if (_ready) return true;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    return _ready = true;
  }

  Future<bool> requestPermission() async {
    try {
      if (!await _initialise()) return false;
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Reschedules only when the schedule changes. The wording is generic so a
  /// lock screen does not reveal medicine names. Times use a fixed UTC offset,
  /// which is correct in India (no daylight saving).
  Future<void> sync(List<Medicine> medicines, AppLanguage language) async {
    final active = medicines.where((m) => m.active && m.remind).toList();
    final signature =
        '${language.name}|${active.map((m) => '${m.id}:${m.hour}:${m.minute}').join(',')}';
    if (signature == _lastSignature) return;
    try {
      if (!await _initialise()) return;
      await _plugin.cancelAll();
      final s = Strings(language);
      final now = DateTime.now();
      for (var i = 0; i < active.length; i++) {
        final m = active[i];
        var at = DateTime(now.year, now.month, now.day, m.hour, m.minute);
        if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
        await _plugin.zonedSchedule(
          id: i + 1,
          title: s('reminder_generic_title'),
          body: s('reminder_generic_body'),
          scheduledDate: tz.TZDateTime.from(at, tz.UTC),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'medicine',
              'Medicine reminders',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          // Inexact alarms need no special permission; delivery may drift.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
      _lastSignature = signature;
    } catch (e) {
      debugPrint('Reminder scheduling failed: $e');
    }
  }
}
