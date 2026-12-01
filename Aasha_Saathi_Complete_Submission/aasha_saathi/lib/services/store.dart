import 'package:hive_flutter/hive_flutter.dart';

/// JSON-map persistence. HiveStore for the app, MemoryStore for tests/demo fallback.
abstract class Store {
  List<Map> all(String collection);
  Future<void> put(String collection, String id, Map<String, dynamic> json);
  Future<void> clear(String collection);
}

class MemoryStore implements Store {
  final Map<String, Map<String, Map>> _d = {};
  @override
  List<Map> all(String c) => (_d[c] ?? {}).values.toList();
  @override
  Future<void> put(String c, String id, Map<String, dynamic> j) async => (_d[c] ??= {})[id] = j;
  @override
  Future<void> clear(String c) async => _d.remove(c);
}

class HiveStore implements Store {
  final Map<String, Box> _boxes = {};
  static Future<HiveStore> open(List<String> collections) async {
    final s = HiveStore();
    for (final c in collections) {
      s._boxes[c] = await Hive.openBox(c);
    }
    return s;
  }
  @override
  List<Map> all(String c) => _boxes[c]!.values.map((v) => Map.from(v as Map)).toList();
  @override
  Future<void> put(String c, String id, Map<String, dynamic> j) => _boxes[c]!.put(id, j);
  @override
  Future<void> clear(String c) => _boxes[c]!.clear();
}

const collections = ['medicines', 'medicine_events', 'guardians', 'activity', 'profile'];
