# Data model
Storage: one JSON document in `localStorage` (key `aasha.v1`) behind `Store`. It replaces Hive from the original spec. Timestamps are epoch milliseconds; `day` is the local date. Each event list keeps the latest 200 rows.

| Spec model | Stored as | Fields |
|---|---|---|
| ElderProfile + AppSettings | `profile` | name, language, consent, sample |
| GuardianContact | `profile.guardians[2]`, `profile.emergencyNumber` | phone strings |
| Medicine + MedicineSchedule | `profile.medicines[]` | id, name, category, time (HH:MM, daily) |
| MedicineEvent | `events.medicine` | id, at, medicineId, name, time, day, status: pending / not_yet / taken / missed |
| MoodEvent | `events.mood` | id, at, mood: good / low / unwell, source: words / pace |
| ScamEvent | `events.scam` | id, at, day, risk, reasons[], flagged, source, excerpt (digits masked, max 160) |
| EmergencyEvent | `events.emergency` | id, at, trigger, reason, status: pending / cancelled / alerted |
| VoiceInteraction | `events.voice` | id, at, who, text (digits masked), confidence, source, key |
| ActivityLog | `events.activity` | id, at, kind, detail |

Relationship: MedicineEvent.medicineId → Medicine.id; one row per medicine per day. The summary is computed from these rows. No audio is stored. A taken status means the elder **said** so.
