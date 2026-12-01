import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/router.dart';
import 'package:aasha_saathi/app/theme.dart';
import 'package:aasha_saathi/models/app_settings.dart';
import 'package:flutter/material.dart';

class AashaApp extends StatefulWidget {
  const AashaApp({super.key, required this.model});
  final AppModel model;

  @override
  State<AashaApp> createState() => _AashaAppState();
}

class _AashaAppState extends State<AashaApp> {
  late final _router = AppRouterDelegate(widget.model);
  final _parser = DestinationParser();
  // Created once: a new provider on each rebuild would replay the first route.
  late final _routes = PlatformRouteInformationProvider(
    initialRouteInformation: RouteInformation(
      uri: Uri.parse(WidgetsBinding.instance.platformDispatcher.defaultRouteName),
    ),
  );
  final _back = RootBackButtonDispatcher();

  @override
  void dispose() {
    _router.dispose();
    _routes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    model: widget.model,
    child: ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final settings = widget.model.controller.repo.settings;
        return MaterialApp.router(
          title: 'Aasha Saathi',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(brightness: Brightness.light, highContrast: settings.highContrast),
          darkTheme: buildTheme(brightness: Brightness.dark, highContrast: settings.highContrast),
          themeMode: switch (settings.theme) {
            ThemePreference.light => ThemeMode.light,
            ThemePreference.dark => ThemeMode.dark,
            ThemePreference.system => ThemeMode.system,
          },
          routerDelegate: _router,
          routeInformationParser: _parser,
          routeInformationProvider: _routes,
          backButtonDispatcher: _back,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            // The in-app size multiplies the device's own text setting.
            final system = media.textScaler.scale(20) / 20;
            final scale = (system * settings.textScale).clamp(0.9, 2.0);
            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            );
          },
        );
      },
    ),
  );
}
