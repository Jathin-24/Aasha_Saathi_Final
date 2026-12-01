import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/shell.dart';
import 'package:aasha_saathi/features/onboarding/onboarding_screen.dart';
import 'package:aasha_saathi/providers/ai/action_dispatcher.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

const destinationPaths = {
  AppDestination.home: '/',
  AppDestination.medicine: '/medicine',
  AppDestination.scam: '/scam-check',
  AppDestination.emergency: '/emergency',
  AppDestination.guardian: '/guardian',
};

AppDestination destinationFor(Uri uri) {
  for (final e in destinationPaths.entries) {
    if (e.value == uri.path) return e.key;
  }
  return AppDestination.home;
}

class DestinationParser extends RouteInformationParser<AppDestination> {
  @override
  Future<AppDestination> parseRouteInformation(RouteInformation routeInformation) =>
      SynchronousFuture(destinationFor(routeInformation.uri));

  @override
  RouteInformation restoreRouteInformation(AppDestination configuration) =>
      RouteInformation(uri: Uri.parse(destinationPaths[configuration]!));
}

/// Keeps browser URLs and back/forward in step with the five destinations.
class AppRouterDelegate extends RouterDelegate<AppDestination>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<AppDestination> {
  AppRouterDelegate(this.model) {
    model.addListener(notifyListeners);
  }

  final AppModel model;

  @override
  final navigatorKey = GlobalKey<NavigatorState>();

  @override
  AppDestination get currentConfiguration => model.destination;

  @override
  Future<void> setNewRoutePath(AppDestination configuration) async => model.go(configuration);

  /// Android back returns to Home before leaving the app.
  @override
  Future<bool> popRoute() async {
    if (await super.popRoute()) return true;
    if (model.destination != AppDestination.home) {
      model.go(AppDestination.home);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final onboarded = model.controller.repo.settings.onboarded;
    return Navigator(
      key: navigatorKey,
      pages: [
        MaterialPage<void>(
          key: ValueKey(onboarded),
          child: ListenableBuilder(
            listenable: model,
            builder: (_, _) => onboarded ? const AppShell() : const OnboardingScreen(),
          ),
        ),
      ],
      onDidRemovePage: (_) {},
    );
  }

  @override
  void dispose() {
    model.removeListener(notifyListeners);
    super.dispose();
  }
}
