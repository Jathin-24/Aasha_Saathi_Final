# Build status — 30 November 2026

**Overall: complete source, generated and partly verified. Not yet compiled by Flutter.**

## Generated
Flutter source (five screens, onboarding, settings, demo panel), Android and web configuration, FastAPI proxy, tests, Dockerfile and compose, nginx/Firebase/Netlify config, GitHub Actions workflow, documentation. No pitch deck (supplied by the owner).

## Tested
- 342/342 pure-Dart tests passed on Dart SDK 3.14.1 with a temporary local test runner.
- 12/12 backend tests passed with mocked providers.
- Dart static analysis of the whole app against Flutter 3.50.1 sources: no errors or warnings, 18 deprecation notices.
- One independent adversarial safety review, with fixes and regression tests (fixes not re-reviewed).
- Compose, XML, YAML and JSON files parse.

## Not run
`flutter pub get`, widget tests, integration test, `flutter build web`, `flutter build apk`, Docker image build, any device or browser run, microphone/speech/notification/share features, live Gnani or LLM calls.

## Built
- APK: **none**
- Web build: **none**
- Docker image: **none**

## Deployed / published
Nothing. No public URL and no GitHub repository.

## Needs your action
1. Push to a public GitHub repository and enable Pages (README). CI will resolve packages, run all tests and build the APK and web app.
2. Fix anything CI reports. Likeliest areas: package resolution, Android Gradle versions, widget layout tests.
3. Verify `docker compose up --build` on a machine with Docker.
4. Complete the manual checklist in docs/TESTING.md.
5. Optional: your own Gnani and LLM keys; release signing key.
