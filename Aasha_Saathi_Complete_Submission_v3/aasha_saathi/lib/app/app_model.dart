import 'dart:async';

import 'package:aasha_saathi/app/assistant_controller.dart';
import 'package:aasha_saathi/localization/strings.dart';
import 'package:aasha_saathi/providers/ai/action_dispatcher.dart';
import 'package:aasha_saathi/services/reminder_notifications.dart';
import 'package:flutter/widgets.dart';

/// Connects the pure-Dart controller to the widget tree.
class AppModel extends ChangeNotifier {
  AppModel(this.controller, {this.notifications}) {
    controller.onChanged = _onControllerChanged;
  }

  final AssistantController controller;
  final ReminderNotifications? notifications;
  Timer? _timer;
  bool _ticking = false;
  AppDestination destination = AppDestination.home;

  /// Text shared from another app, waiting for the Scam Check screen.
  String? sharedText;

  Strings get s => controller.strings;

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _syncNotifications();
  }

  Future<void> _tick() async {
    if (_ticking) return;
    _ticking = true;
    try {
      await controller.onTick();
    } finally {
      _ticking = false;
    }
  }

  void _onControllerChanged() {
    final wanted = controller.requestedDestination;
    if (wanted != null) {
      controller.requestedDestination = null;
      destination = wanted;
    }
    notifyListeners();
  }

  void go(AppDestination d) {
    if (destination == d) return;
    destination = d;
    notifyListeners();
  }

  void receiveSharedText(String text) {
    sharedText = text;
    destination = AppDestination.scam;
    notifyListeners();
  }

  /// Applies a guardian or accessibility change, then saves it.
  Future<void> update(void Function() change) async {
    change();
    controller.medicines.ensureToday();
    notifyListeners();
    await controller.persist();
    _syncNotifications();
  }

  void _syncNotifications() {
    final repo = controller.repo;
    if (repo.settings.onboarded) {
      unawaited(notifications?.sync(repo.medicines, repo.profile.language));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppModel> {
  const AppScope({super.key, required AppModel model, required super.child})
    : super(notifier: model);

  static AppModel of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
