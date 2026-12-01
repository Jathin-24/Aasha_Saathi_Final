/// Injectable clock so reminder and emergency logic can be tested deterministically.
typedef Clock = DateTime Function();

int _sequence = 0;

String newId(String prefix, DateTime now) =>
    '$prefix-${now.microsecondsSinceEpoch.toRadixString(36)}-${(_sequence++).toRadixString(36)}';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String hhmm(int hour, int minute) {
  final h = hour % 12 == 0 ? 12 : hour % 12;
  return '$h:${minute.toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
}

String clockText(DateTime d) => hhmm(d.hour, d.minute);

T enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}
