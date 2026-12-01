/// Minimal persistence port. Hive implements it in the app; tests use memory.
abstract class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> clear();
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> data = {};
  bool failWrites = false;

  @override
  String? read(String key) => data[key];

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('storage unavailable');
    data[key] = value;
  }

  @override
  Future<void> clear() async => data.clear();
}
