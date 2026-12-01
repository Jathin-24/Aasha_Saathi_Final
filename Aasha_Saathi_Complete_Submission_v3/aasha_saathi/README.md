# Aasha Saathi

**Your caring voice companion, always by your side.**

A voice-first elder-care companion for India in Telugu, Hindi and English. One Flutter codebase for Android and the web.

> **Verification status:** core logic is tested on a real Dart SDK and the whole app passes Dart static analysis. It had **not yet been compiled with Flutter** when packaged: no APK, web build or Docker run. See [BUILD_STATUS.md](BUILD_STATUS.md).
>
> **Safety:** this is a prototype. Calls, guardian messages and location sharing are **simulated**. In a real emergency in India, phone **112**.

## Problem
Many elderly people in India spend much of the day alone. They may feel lonely, forget BP or diabetes medicines, hide health worries, struggle with small English interfaces, fall for OTP and KYC scams, or find it hard to reach family in an emergency. Families have no simple view of how the day went.

## Solution and intended impact
A companion that listens, reminds, reads devotional text, screens suspicious messages, runs an emergency practice flow and summarises the day for a guardian. The aim is better safety, independence, connection and guardian confidence. These are **goals, not proven results**; see [the launch plan](docs/LAUNCH_PLAN.md) for how to measure them.

## Features
Telugu, Hindi and English interface · voice and typed conversation · medicine reminders with repeat and missed tracking · on-device scam and emergency rules · short devotional and peaceful readings · mood notes with a sharing control · guardian timeline and daily summary · large-text and high-contrast options · Demo Mode.

## Five screens
| Screen | What it does |
|---|---|
| Home | Large mic, live transcript, large reply, text fallback, provider status |
| Medicine | Today's doses: pending, taken, unconfirmed, missed |
| Scam Check | Type, paste, speak or (Android) share a message; risk, reasons, advice |
| Emergency | Help button, 30 s question, 10 s cancellable countdown, history |
| Guardian | Today / 7 days / all, alerts, mood, scams, timeline, summary, settings |

Settings open from the Guardian screen: profile, contacts, schedules, language, greeting style, voice, speed, volume, text size, contrast, theme, optional features, alerts, privacy and retention. Emergency help and emergency alerts have no off switch. The elder/guardian switch has **no password** in this prototype.

## Architecture and stack
Flutter, Dart, Material 3, `ChangeNotifier` + `InheritedNotifier` for state, Router API for five URL routes, Hive CE storage, `speech_to_text`, `flutter_tts`, `record` + `audioplayers` (Gnani), `flutter_local_notifications`. Optional FastAPI proxy. Safety decisions are fixed Dart rules. Details: [ARCHITECTURE](docs/ARCHITECTURE.md).

## Requirements
- Flutter **3.50.1** stable (the version the code was analysed against)
- Android: Android Studio or SDK, JDK 17, a device or emulator
- Web: a current Chrome or Edge
- Optional: Docker; Python 3.12+ for the proxy

## Run it
```bash
git clone <your-repo-url> aasha_saathi && cd aasha_saathi
flutter --version            # expect 3.50.1
flutter pub get
flutter run -d chrome        # web
flutter devices
flutter run -d <android-id>  # Android
```
On first start choose **Try with a demo profile** (pick a language first if you like).

### Docker (no keys)
```bash
docker compose up --build    # open http://localhost:3000
```
The first build downloads Flutter, so it is slow and needs internet.

## Demo Mode
Needs no API keys, backend, microphone or phone service; type instead of speaking. After installing or building, the Android app works offline. Web needs the page to be served (there is no promise of offline reload).

**Long-press the logo** (top left) for 13 demo steps. They call the same services as real use and save their results. If the current profile is not a demo profile, the app asks before replacing its data. Script: [DEMO_SCRIPT](docs/DEMO_SCRIPT.md).

## Build
```bash
flutter build web --release --no-web-resources-cdn   # build/web/
flutter build apk --debug                            # build/app/outputs/flutter-apk/app-debug.apk
flutter build apk --release                          # .../app-release.apk
```
Without `android/key.properties`, the release APK is **debug-signed**: fine for a demo, not for a store. For real signing, create that git-ignored file with `storeFile` (path relative to `android/`), `storePassword`, `keyAlias`, `keyPassword`.

Install: `adb install -r build/app/outputs/flutter-apk/app-debug.apk`, or copy the APK to the phone and allow installs from that source. Then test the microphone, speech in each language, a reminder with the app closed, and sharing a text into the app.

## Publish to GitHub (builds the APK and website for you)
Create an empty **public** repository, then:
```bash
git init -b main
git add .
git commit -m "Aasha Saathi hackathon prototype"
git remote add origin https://github.com/<you>/<repo>.git
git push -u origin main
```
Use the command line or GitHub Desktop; drag-and-drop upload can skip the hidden `.github` folder.

1. In **Settings → Pages**, set **Source** to **GitHub Actions** (do this before pushing, or re-run the workflow).
2. Open **Actions**. The workflow runs tests, backend tests, web and Android as separate jobs.
3. Download the `apk` and `web-build` artifacts from the run page.
4. The site address appears on the `pages` job, normally `https://<you>.github.io/<repo>/`.

## Other hosting
GitHub Pages is the default (free for public repositories at the time of writing; terms can change). Routes use `#/`, so no rewrite rule is required.
```bash
flutter build web --release --no-web-resources-cdn
npx firebase-tools login && npx firebase-tools deploy --only hosting --project <project-id>
# or
npx netlify-cli deploy --prod --dir=build/web
```
After deploying, check: page loads on phone and desktop; Telugu and Hindi render; five destinations work; refresh keeps data; demo panel opens; microphone prompt appears on HTTPS; typing works if the mic is denied; Demo Mode banner is visible.

## Optional backend and APIs
```bash
cp .env.example .env     # add your own keys; never commit this file
docker compose --profile backend up --build
# or: cd backend && pip install -r requirements.txt && uvicorn app:app --port 8000 --no-access-log
flutter run -d chrome --web-port 3000 --dart-define=BACKEND_URL=http://localhost:8000
```
Then, in Guardian → Settings → Online services, turn **Demo Mode off** and enable cloud AI and/or Gnani voice. For an Android phone use an HTTPS backend (debug builds also allow `http`). See [API_INTEGRATION](docs/API_INTEGRATION.md).

## Tests
```bash
flutter analyze --no-fatal-infos
flutter test
flutter test integration_test -d <android-id>
pip install -r backend/requirements-dev.txt && pytest -q backend
```
Actual results so far are in [TESTING](docs/TESTING.md).

## Limitations
- Not a medical device. No diagnosis and no dose advice.
- No real calls, SMS, WhatsApp, location or cloud guardian sync.
- Keyword rules will miss some emergencies and scams and will raise some false alarms. "Safe-looking" never means safe.
- Offline conversation is rule-based and limited. Open conversation needs the optional cloud model.
- Speech and voice support differ by phone and browser, especially for Telugu. Typing always works.
- In-app reminders need the app open. Android background reminders are inexact and generic, repeat daily even after a dose is taken, and need notification permission. The browser has no background reminders. Meal reminders and check-ins need the app open.
- Days on which the app never ran have no dose records.
- Local data is not encrypted by the app.
- The Hanuman Chalisa is an opening excerpt only. Have a fluent reader check all Telugu and Hindi text.
- Material imports show deprecation notices on Flutter 3.50; they are informational.

## Documents
[Architecture](docs/ARCHITECTURE.md) · [Privacy and safety](docs/PRIVACY_AND_SAFETY.md) · [API integration](docs/API_INTEGRATION.md) · [Testing](docs/TESTING.md) · [Demo script](docs/DEMO_SCRIPT.md) · [Launch plan](docs/LAUNCH_PLAN.md) · [Hackathon submission](docs/HACKATHON_SUBMISSION.md) · [Assumptions](docs/ASSUMPTIONS.md)

Fonts: Noto Sans (SIL Open Font License, `assets/fonts/OFL.txt`). Logo made for this project.
