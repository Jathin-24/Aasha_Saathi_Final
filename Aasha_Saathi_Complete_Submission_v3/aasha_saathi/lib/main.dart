import 'package:aasha_saathi/app/app.dart';
import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/assistant_controller.dart';
import 'package:aasha_saathi/core/config.dart';
import 'package:aasha_saathi/providers/ai/backend_llm_provider.dart';
import 'package:aasha_saathi/providers/voice/device_voice_provider.dart';
import 'package:aasha_saathi/providers/voice/gnani_voice_provider.dart';
import 'package:aasha_saathi/services/hive_store.dart';
import 'package:aasha_saathi/services/key_value_store.dart';
import 'package:aasha_saathi/services/reminder_notifications.dart';
import 'package:aasha_saathi/services/repository.dart';
import 'package:aasha_saathi/services/share_intent.dart';
import 'package:aasha_saathi/services/wellbeing_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  KeyValueStore store;
  var storageFailed = false;
  try {
    store = await HiveStore.open();
  } catch (e) {
    // The app must still start; data will not survive a restart.
    debugPrint('Storage unavailable: $e');
    store = MemoryStore();
    storageFailed = true;
  }

  SpiritualService spiritual;
  try {
    spiritual = SpiritualService.fromJson(
      await rootBundle.loadString('assets/spiritual_content/content.json'),
    );
  } catch (e) {
    debugPrint('Reading content unavailable: $e');
    spiritual = SpiritualService(const []);
  }

  final repo = Repository(store, DateTime.now);
  if (storageFailed) repo.storageError = true;

  final controller = AssistantController(
    repo: repo,
    voice: DeviceVoiceProvider(),
    llm: AppConfig.hasBackend ? BackendLlmProvider() : null,
    spiritual: spiritual,
  );
  if (AppConfig.hasBackend) controller.cloudVoice = GnaniVoiceProvider();

  final model = AppModel(controller, notifications: ReminderNotifications())..start();
  runApp(AashaApp(model: model));
  await ShareIntent.listen(model.receiveSharedText);
}
