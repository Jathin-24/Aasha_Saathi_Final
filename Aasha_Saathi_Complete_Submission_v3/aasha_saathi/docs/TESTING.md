# Testing

## What was actually run (30 November 2026, Linux cloud workspace)
| Check | Result |
|---|---|
| Pure-Dart tests, Dart SDK 3.14.1 | **342 / 342 passed** |
| Backend tests (`pytest`, mocked providers) | **12 / 12 passed** |
| `dart analyze` over lib, test, integration_test against Flutter 3.50.1 and plugin sources from GitHub | **0 errors, 0 warnings**; 18 deprecation notices for `material.dart` |
| `docker compose config` | valid |
| Android XML, YAML and JSON parsing | passed |
| Flutter widget tests (`test/widget_test.dart`) | **NOT RUN** |
| Integration test | **NOT RUN** |
| `flutter pub get`, web build, APK build, Docker image build | **NOT RUN** |

**Why:** Flutter engine files and pub.dev were blocked, and no Docker daemon or Android SDK was available. The Dart SDK came from conda-forge.

**How the Dart tests ran:** `package:flutter_test` was unavailable, so a temporary local runner (not shipped) supplied `test`, `group`, `setUp`, `expect` and `throwsA` on top of the real `matcher` library. The test files use the normal `flutter_test` API; confirm with `flutter test`. Analysis used locally assembled package sources, some newer than the releases pub will resolve, and without `flutter_lints` rules.

## Coverage
| File | Cases |
|---|---|
| `intent_test.dart` | English, Hindi, Telugu and romanised variations; negations, questions, other things "taken"; unknown input |
| `safety_regression_test.dart` | Inputs from an independent adversarial review: false dose confirmations, stale "yes", emergency phrases, scams, unsafe cloud text, state and privacy |
| `medicine_test.dart` | Schedule, reminder → repeat → unconfirmed → missed, preferences, persistence, double dose, ambiguity |
| `scam_test.dart` | OTP, KYC, short URL, lottery, payment, ordinary message, redaction, storage |
| `emergency_test.dart` | Chest pain, dizziness, fall, confirm, cancel, silence, simulated alert, restart |
| `ai_test.dart` | Structured output, invalid replies, unknown tools, context, fallback, cloud restrictions |
| `demo_test.dart` | Full demo in three languages, reset, midnight, voice pipeline, failures, localisation |
| `widget_test.dart` (not run) | Onboarding, phone and desktop navigation, four sizes × three languages at large text, typing, emergency buttons, guardian gate, demo panel, routes |
| `backend/tests` | Keys, token, rate and size limits, request shapes, error privacy |

## Independent review
A separate review agent attacked the first version. It found 20 groups of defects that the original 168 tests missed, including an overdose report recorded as a normal dose, a "yes" confirming the wrong medicine, and bare "help" not raising an emergency. They were addressed and their examples added as tests, except backfilling days when the app never ran, which is a stated limitation. The fixes did **not** get a second independent review. Passing tests show these examples work, not that all phrasings do.

## Run
```bash
flutter analyze --no-fatal-infos && flutter test
flutter test integration_test -d <android-id>
pip install -r backend/requirements-dev.txt && pytest -q backend
```

## Manual checklist (all unverified)
- [ ] Microphone allow and deny on Android and Chrome
- [ ] Speech recognition and speech output for te-IN, hi-IN, en-IN
- [ ] Android notification permission, reminder with app closed and after reboot
- [ ] Share text from a messaging app, app closed and open
- [ ] Data survives restart and browser refresh
- [ ] Small phone, large phone, tablet, desktop and mobile browser at largest text
- [ ] TalkBack and keyboard navigation
- [ ] Browser back/forward and direct `#/medicine` link
- [ ] Airplane mode on the installed APK
- [ ] Live Gnani and LLM calls with your own keys
- [ ] Native-speaker check of all text and readings

## Known limitations
See the README. Pattern matching cannot cover every phrasing, accent or speech-recognition error. Negated symptoms ("no chest pain") can still ask for confirmation, by design.
