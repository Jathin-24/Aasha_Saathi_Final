import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/repository.dart';

/// Fictional demo profile. Phone numbers are placeholders, not real people.
void seedDemoData(Repository repo, {AppLanguage language = AppLanguage.te}) {
  final now = repo.clock();
  final yesterday = now.subtract(const Duration(days: 1));
  repo.profile = ElderProfile(id: 'elder', name: 'Lakshmi', language: language, updatedAt: now);
  repo.guardians = [
    Guardian(
      id: 'g1',
      name: 'Ravi (demo)',
      phone: '+91 00000 00001',
      relation: 'Son',
      isEmergencyContact: true,
      createdAt: now,
    ),
    Guardian(
      id: 'g2',
      name: 'Priya (demo)',
      phone: '+91 00000 00002',
      relation: 'Daughter',
      createdAt: now,
    ),
  ];
  // Times are relative to now so the demo has one due and one later dose.
  Medicine med(String id, String name, MedicineType type, Duration offset) {
    var at = now.add(offset);
    // Stay inside today so the demo works close to midnight too.
    if (dayKey(at) != dayKey(now)) {
      at = offset.isNegative
          ? DateTime(now.year, now.month, now.day)
          : DateTime(now.year, now.month, now.day, 23, 59);
    }
    return Medicine(
      id: id,
      name: name,
      type: type,
      hour: at.hour,
      minute: at.minute,
      createdAt: yesterday,
    );
  }

  repo.medicines = [
    med('m-bp', 'BP tablet', MedicineType.bp, const Duration(minutes: -5)),
    med('m-sugar', 'Sugar tablet', MedicineType.diabetes, const Duration(hours: 3)),
  ];
  repo.settings.onboarded = true;
  repo.settings.demoMode = true;
}
