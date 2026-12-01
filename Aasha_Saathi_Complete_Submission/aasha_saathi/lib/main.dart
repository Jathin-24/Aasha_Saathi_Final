import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app/app.dart';
import 'app/providers.dart';
import 'services/core_services.dart';
import 'services/demo_seed.dart';
import 'services/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Store store;
  try { store = await HiveStore.open(collections); } catch (_) { store = MemoryStore(); } // storage failure: run in-memory
  final services = AppServices(store);
  await DemoSeed.seedIfEmpty(services);
  runApp(ProviderScope(overrides: [servicesProvider.overrideWithValue(services)], child: const AashaSaathiApp()));
}
