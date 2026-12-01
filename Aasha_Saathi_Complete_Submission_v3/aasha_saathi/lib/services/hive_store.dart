import 'package:aasha_saathi/services/key_value_store.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

/// Local persistence (a file on Android, IndexedDB on the web). The prototype
/// does not encrypt the box; see docs/PRIVACY_AND_SAFETY.md.
class HiveStore implements KeyValueStore {
  HiveStore._(this._box);
  final Box<String> _box;

  static Future<HiveStore> open() async {
    await Hive.initFlutter();
    return HiveStore._(await Hive.openBox<String>('aasha_saathi'));
  }

  @override
  String? read(String key) => _box.get(key);

  @override
  Future<void> write(String key, String value) => _box.put(key, value);

  @override
  Future<void> clear() async {
    await _box.clear();
  }
}
