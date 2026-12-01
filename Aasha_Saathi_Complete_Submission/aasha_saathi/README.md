# Aasha Saathi — Your caring voice companion, always by your side

Voice-first, multilingual (Telugu / Hindi / English) elderly-care companion for India. One Flutter codebase: Android + responsive Web.

> **Status: generated, NOT yet compiled or run.** See `BUILD_STATUS.md` and `docs/TESTING.md`. Expect a first-compile fix-up pass.

## Problem
Many elders in India spend long hours alone: they forget BP/diabetes medicines, hesitate to worry family, struggle with phone UIs and English, and are targets of OTP/KYC/WhatsApp scams. Guardians lack a simple view of daily wellbeing.

## Solution
Five fixed screens: **Home** (voice), **Medicine**, **Scam Check**, **Emergency**, **Guardian Dashboard**. Elder Mode is large-text and voice-first; Guardian Mode (local switch in the prototype) edits medicines, contacts and preferences.

## Intended impact (targets, not results)
Aims to improve everyday safety, independence and wellbeing. Proposed long-term target: 10,000 elders in Telangana, Andhra Pradesh, Maharashtra. Proposed pilot indicators are in `docs/LAUNCH_PLAN.md`; none have been achieved or measured.

## Architecture (short)
Speech (VoiceProvider: Gnani stub / device / demo) → ConversationEngine (deterministic emergency check → optional LLM via backend proxy → validation → rule fallback) → `AppServices.dispatch()` (whitelisted actions only) → local Hive storage. Details: `docs/ARCHITECTURE.md`.

## Setup
Requires Flutter (stable, Dart ≥ 3.3), Android SDK for APK, Chrome for web.
```bash
sh scripts/bootstrap.sh          # generates android/ + web/ scaffolding, applies manifest
flutter analyze && flutter test
flutter run -d chrome            # web
flutter run                      # Android device/emulator
flutter build web --release      # -> build/web/
flutter build apk --debug        # -> build/app/outputs/flutter-apk/
```
Docker (web only): `docker compose up --build` → http://localhost:3000

## Demo Mode
Works with no keys, internet, microphone or backend. Long-press the **Aasha Saathi** logo on Home to open the demo panel (13 scenarios). All simulated external actions (calls, guardian alerts, location) are labelled `[SIMULATED]`; nothing real is sent.

## Optional backend
`cd backend && pip install -r requirements.txt && ANTHROPIC_API_KEY=... uvicorn main:app --port 8000`, then `flutter run --dart-define=BACKEND_URL=http://localhost:8000`. See `docs/API_INTEGRATION.md`.

## Deployment
`firebase.json`, `netlify.toml`, `web/_redirects` provided. Publishing needs your account. See `docs/HACKATHON_SUBMISSION.md`.

## Known limitations
Not compiled/tested yet; Gnani not integrated; no OS notifications (reminders run only while the app is open); Telugu/Hindi text needs native review; spiritual texts are short excerpts; keyword-based scam/emergency rules; guardian mode has no authentication; no onboarding wizard yet.
