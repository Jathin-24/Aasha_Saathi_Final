# Status (29 Nov 2026)
**Completed:** five screens and setup; te/hi/en with mixed input; confidence, silence and menu rules; reminders; scam rules with paste and share link; emergency flow with simulation; mood log; sample spiritual content; dashboard and summary; demo panel; persistence; offline cache; FastAPI Gnani proxy; Docker files; tests; documents and deck.

**Partial:** Android (installable web app, no APK, untested on a phone); share-to-app (query handling tested, real Android share sheet not); reminders (only while open); notifications (shown only while the app runs, if permitted); speech pace (weak hint); companionship (three scripted prompts); localisation (demo panel and simulation log lines are English; sample data is English).

**Pending:** remote guardian access; real calls and messages; authentication; licensed audio; pilot instrumentation; native-speaker review.

**Blocked in the build environment:** Flutter build (SDK unavailable); Docker image build and `compose up` (Docker Hub blocked); live Gnani calls (no key, host blocked); real microphone and phone.

**Differences from the spec:** PWA instead of Flutter/Hive; plain modules instead of Riverpod; flat backend modules instead of nested folders; `web/` instead of `android_app/`; "10 seconds of silence" applies only after a danger phrase.
