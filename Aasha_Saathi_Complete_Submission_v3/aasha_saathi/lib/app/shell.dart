import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/theme.dart';
import 'package:aasha_saathi/features/demo/demo_panel.dart';
import 'package:aasha_saathi/features/emergency/emergency_screen.dart';
import 'package:aasha_saathi/features/guardian/guardian_screen.dart';
import 'package:aasha_saathi/features/home/home_screen.dart';
import 'package:aasha_saathi/features/medicine/medicine_screen.dart';
import 'package:aasha_saathi/features/scam_check/scam_screen.dart';
import 'package:aasha_saathi/providers/ai/action_dispatcher.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';

/// Exactly five destinations, in a fixed order, on every screen size.
const destinationInfo = <AppDestination, (IconData, String)>{
  AppDestination.home: (Icons.home, 'navHome'),
  AppDestination.medicine: (Icons.medication, 'navMedicine'),
  AppDestination.scam: (Icons.shield, 'navScam'),
  AppDestination.emergency: (Icons.sos, 'navEmergency'),
  AppDestination.guardian: (Icons.family_restroom, 'navGuardian'),
};

const railBreakpoint = 760.0;

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final s = model.s;
    final repo = model.controller.repo;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= railBreakpoint;
    final index = model.destination.index;
    void select(int i) => model.go(AppDestination.values[i]);

    final screen = switch (model.destination) {
      AppDestination.home => const HomeScreen(),
      AppDestination.medicine => const MedicineScreen(),
      AppDestination.scam => const ScamScreen(),
      AppDestination.emergency => const EmergencyScreen(),
      AppDestination.guardian => const GuardianScreen(),
    };

    Widget icon(AppDestination d) => Icon(
      destinationInfo[d]!.$1,
      size: 30,
      color: d == AppDestination.emergency ? AppColors.emergency : null,
    );

    final content = Column(
      children: [
        if (repo.settings.demoMode)
          Semantics(
            container: true,
            child: Container(
              key: const Key('demoBanner'),
              width: double.infinity,
              color: AppColors.gold,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Text(
                s('demoMode'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (repo.storageError)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Notice(s('errStorage')),
          ),
        // An active emergency stays reachable from every destination.
        if (model.controller.emergency.active != null &&
            model.destination != AppDestination.emergency)
          Padding(
            padding: const EdgeInsets.all(8),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.emergency,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(64),
              ),
              icon: const Icon(Icons.sos),
              label: Text(s('emergencyAskTitle')),
              onPressed: () => model.go(AppDestination.emergency),
            ),
          ),
        Expanded(
          child: KeyedSubtree(key: ValueKey(model.destination), child: screen),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Tooltip(
          message: s('appName'),
          triggerMode: TooltipTriggerMode.manual,
          child: GestureDetector(
            key: const Key('logo'),
            behavior: HitTestBehavior.opaque,
            onLongPress: () => showDemoPanel(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    width: 42,
                    height: 42,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      s('appName'),
                      style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: IntrinsicHeight(
                          child: NavigationRail(
                            extended: width >= 1100,
                            minWidth: 104,
                            minExtendedWidth: 232,
                            labelType: width >= 1100
                                ? NavigationRailLabelType.none
                                : NavigationRailLabelType.all,
                            selectedIndex: index,
                            onDestinationSelected: select,
                            destinations: [
                              for (final d in AppDestination.values)
                                NavigationRailDestination(
                                  icon: icon(d),
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  label: Text(
                                    s(destinationInfo[d]!.$2),
                                    style: const TextStyle(fontSize: 17),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      bottomNavigationBar: wide
          ? null
          // Five labels must fit a small phone, so their scaling is capped.
          : MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.15,
              child: NavigationBar(
                height: 84,
                selectedIndex: index,
                onDestinationSelected: select,
                destinations: [
                  for (final d in AppDestination.values)
                    NavigationDestination(icon: icon(d), label: s(destinationInfo[d]!.$2)),
                ],
              ),
            ),
    );
  }
}
