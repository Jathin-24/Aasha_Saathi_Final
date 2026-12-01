# Testing
**Executed: none.** Flutter/Dart are not installed in the build environment, so no test, analyzer or build has been run. Only Python/shell syntax checks on `backend/main.py` and `scripts/bootstrap.sh` passed.
## Written tests (unrun)
- `core_services_test.dart`: OTP/KYC scam, harmless text, 3-language emergency phrases, dose status progression, disallowed action, simulated alerts.
- `voice_test.dart`: demo provider, Gnani fallthrough, no-speech.
- `engine_test.dart`: mixed-language confirm, invalid LLM output, disallowed LLM action, emergency-before-LLM, no false confirmation.
- `reminder_test.dart`: reminder cadence, missed notice, no reminders when taken.
## Not yet written
Widget/navigation/responsive tests, localization tests, `integration_test/` (demo sequence, reset, persistence), emergency countdown UI tests.
## Commands
`flutter analyze`, `flutter test`, `flutter test integration_test`.
## Unverified
Everything in the app, including compilation, Hive map typing, voice on real devices, Telugu/Hindi recognition, web voice, APK/web builds, Docker, backend runtime.
