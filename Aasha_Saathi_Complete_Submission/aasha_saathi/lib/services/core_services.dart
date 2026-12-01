import '../models/models.dart';
import '../models/profile.dart';
import 'store.dart';
import 'scam_detector.dart';
import 'emergency_detector.dart';

/// Single owner of persisted app data and all validated actions.
/// Voice, typed input and Demo Mode ALL go through [dispatch].
class AppServices {
  final Store store;
  final DateTime Function() now;
  AppServices(this.store, {DateTime Function()? clock}) : now = clock ?? DateTime.now;

  // ---- reads ----
  List<Medicine> medicines() => store.all('medicines').map(Medicine.fromJson).toList();
  List<Guardian> guardians() => store.all('guardians').map(Guardian.fromJson).toList();
  List<MedicineEvent> medEvents() => store.all('medicine_events').map(MedicineEvent.fromJson).toList();
  List<ActivityEvent> activity() => store.all('activity').map(ActivityEvent.fromJson).toList()..sort((a, b) => b.at.compareTo(a.at));
  ElderProfile profile() { final p = store.all('profile'); return p.isEmpty ? const ElderProfile() : ElderProfile.fromJson(p.first); }

  // ---- writes ----
  Future<void> saveMedicine(Medicine m) => store.put('medicines', m.id, m.toJson());
  Future<void> saveGuardian(Guardian g) => store.put('guardians', g.id, g.toJson());
  Future<void> saveProfile(ElderProfile p) => store.put('profile', 'me', p.toJson());
  Future<void> log(String type, String title, {String detail = '', bool simulated = false}) {
    final e = ActivityEvent(type: type, title: title, detail: detail, at: now(), simulated: simulated);
    return store.put('activity', e.id, e.toJson());
  }

  // ---- medicine ----
  /// pending: due soon/now, awaiting reply. unconfirmed: reminder repeated, no reply (>=15 min).
  /// missed: >=60 min with no confirmation. Status is derived, never invented.
  DoseStatus derive(MedicineEvent e) {
    if (e.status == DoseStatus.taken) return DoseStatus.taken;
    final mins = now().difference(e.scheduledAt).inMinutes;
    if (mins >= 60) return DoseStatus.missed;
    if (mins >= 15) return DoseStatus.unconfirmed;
    return DoseStatus.pending;
  }

  Future<MedicineEvent> ensureDose(Medicine m, DateTime at) async {
    final ex = medEvents().where((e) => e.medicineId == m.id && e.scheduledAt == at);
    if (ex.isNotEmpty) return ex.first;
    final e = MedicineEvent(medicineId: m.id, scheduledAt: at);
    await store.put('medicine_events', e.id, e.toJson());
    return e;
  }

  /// Marks the oldest not-yet-taken dose (optionally matching a name) as taken.
  Future<Medicine?> confirmTaken({String? medicineName}) async {
    final meds = medicines().where((m) => m.active).toList();
    final open = medEvents().where((e) => e.status != DoseStatus.taken).toList()..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    for (final e in open) {
      final m = meds.where((x) => x.id == e.medicineId).firstOrNull;
      if (m == null) continue;
      final q = medicineName?.toLowerCase();
      if (q != null && q.isNotEmpty && !(m.name.toLowerCase().contains(q) || q.contains(m.name.toLowerCase()) || q.contains(m.kind))) continue;
      final t = MedicineEvent(id: e.id, medicineId: e.medicineId, scheduledAt: e.scheduledAt, status: DoseStatus.taken, confirmedAt: now());
      await store.put('medicine_events', t.id, t.toJson());
      await log('medicine', 'Confirmed: ${m.name}');
      return m;
    }
    return null;
  }

  List<String> missedMedicines() {
    final meds = {for (final m in medicines()) m.id: m.name};
    return [for (final e in medEvents()) if (derive(e) == DoseStatus.missed && meds[e.medicineId] != null) meds[e.medicineId]!];
  }

  // ---- emergency (ALL external actions simulated and labelled) ----
  Future<void> createEmergency(String kind, {bool userConfirmed = false}) async {
    await log('emergency', userConfirmed ? 'Emergency confirmed: $kind' : 'Possible emergency (unconfirmed): $kind', simulated: false);
    if (!userConfirmed) return;
    final gs = guardians();
    if (gs.isNotEmpty) {
      final c = gs.firstWhere((g) => g.isEmergency, orElse: () => gs.first);
      await log('emergency', '[SIMULATED] Emergency call to ${c.name}', detail: 'No real call was placed.', simulated: true);
    }
    for (final g in guardians()) {
      await log('emergency', '[SIMULATED] Alert sent to ${g.name}', detail: 'No real message or call was made.', simulated: true);
    }
    await log('emergency', '[SIMULATED] Location shared', simulated: true);
  }
  Future<void> cancelEmergency() => log('emergency', 'Emergency cancelled by user');

  // ---- scam ----
  Future<ScamResult> checkMessage(String text) async {
    final r = ScamDetector.analyze(text);
    await log('scam', 'Message checked: ${r.risk.name}', detail: r.reasons.join(', '));
    if (r.risk == Risk.suspicious) {
      for (final g in guardians()) {
        await log('scam', '[SIMULATED] Guardian notified: ${g.name}', simulated: true);
      }
    }
    return r;
  }

  // ---- mood / summary ----
  Future<void> createMood(String mood) => log('mood', 'Mood: $mood');

  String dailySummary() {
    final d = now(); final today = activity().where((a) => a.at.year == d.year && a.at.month == d.month && a.at.day == d.day).toList();
    final c = (String t) => today.where((a) => a.type == t).length;
    return 'Medicines confirmed: ${c('medicine')}; missed: ${missedMedicines().length}; mood notes: ${c('mood')}; scam checks: ${c('scam')}; emergency events: ${c('emergency')}.';
  }

  // ---- single validated entry point ----
  static const allowedActions = {'confirm_medicine_taken', 'get_missed_medicines', 'check_suspicious_message', 'create_emergency_event', 'create_mood_event', 'create_daily_summary', 'get_medicine_schedule', 'get_guardian_contacts', 'retrieve_spiritual_content'};

  /// Returns a short machine result; unknown/unsafe actions are rejected (LLM can never bypass this).
  Future<Map<String, dynamic>> dispatch(String action, Map<String, dynamic> args) async {
    if (!allowedActions.contains(action)) return {'ok': false, 'error': 'action_not_allowed'};
    switch (action) {
      case 'confirm_medicine_taken':
        final m = await confirmTaken(medicineName: args['medicine'] as String?);
        return {'ok': m != null, 'medicine': m?.name};
      case 'get_missed_medicines': return {'ok': true, 'missed': missedMedicines()};
      case 'get_medicine_schedule': return {'ok': true, 'medicines': medicines().map((m) => m.toJson()).toList()};
      case 'get_guardian_contacts': return {'ok': true, 'guardians': guardians().map((g) => g.name).toList()};
      case 'check_suspicious_message':
        final r = await checkMessage(args['text'] as String? ?? '');
        return {'ok': true, 'risk': r.risk.name, 'reasons': r.reasons, 'action': r.action};
      case 'create_emergency_event':
        await createEmergency(args['kind'] as String? ?? 'unspecified', userConfirmed: args['confirmed'] == true);
        return {'ok': true, 'simulated': true};
      case 'create_mood_event': await createMood(args['mood'] as String? ?? 'unknown'); return {'ok': true};
      case 'create_daily_summary': return {'ok': true, 'summary': dailySummary()};
      case 'retrieve_spiritual_content': return {'ok': true, 'kind': args['kind'] ?? 'peaceful'};
    }
    return {'ok': false, 'error': 'unhandled'};
  }
}
