import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Receives text shared into the Android app ("Share" -> Aasha Saathi).
class ShareIntent {
  static const _channel = MethodChannel('aasha_saathi/share');

  static Future<void> listen(void Function(String) onText) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'shared' && call.arguments is String) onText(call.arguments as String);
    });
    try {
      final initial = await _channel.invokeMethod<String>('takeInitialText');
      if (initial != null && initial.trim().isNotEmpty) onText(initial);
    } on PlatformException catch (e) {
      debugPrint('Share intent unavailable: $e');
    } on MissingPluginException {
      // Not running on the Android host activity.
    }
  }
}
