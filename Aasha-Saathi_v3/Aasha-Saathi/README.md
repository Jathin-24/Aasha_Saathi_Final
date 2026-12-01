# Aasha Saathi

**A voice-first companion, medicine reminder and safety helper for elders in India** (Telugu, Hindi, English).
Hackathon Round 2 prototype. Theme: Healthcare access. Not a medical device or emergency service.

## Run it
```sh
docker compose up --build
```
Open **http://localhost:3000** (or **http://localhost:3000/?demo=1** to open the testing panel). No `.env` or API key needed.
Then choose a language and tap **Use sample demo data**.

Without Docker (Python 3.12+): `sh scripts/setup.sh && .venv/bin/uvicorn backend.app.main:app --port 3000`

## Try the core flow
Long-press (or double-click) the logo to open the demo panel. Injected sentences go through the same pipeline as the microphone.

1. Greeting → reply in the chosen language
2. **Start medicine reminder** → **Medicine taken (mixed)**
3. **Scam message** → warning and simulated guardian notice
4. **Emergency phrase** → **Emergency: yes** → 5-second countdown → simulated call and two alerts
5. Close the panel → Home → **Guardian Dashboard**

With a real microphone, use Chrome, tap the mic and speak. Microphone access needs `localhost` or HTTPS.

## What works
| Area | Behaviour |
|---|---|
| Voice | Gnani speech-to-text and text-to-speech through the backend if a key is set; otherwise the browser's own speech services |
| Languages | Keywords from all three are matched together, so mixed sentences work; replies use the chosen language |
| Medicine | Daily times, 20 s reply window, one repeat, then "missed"; open doses are followed up after 10 min |
| Scam check | Read aloud, paste, or Android share (installed app); 8 rule groups |
| Emergency | Phrase → one question → cancellable 5 s countdown → **simulated** call and alerts |
| Mood, music, scripture | Keyword mood log; short sample texts with a synthetic tone |
| Guardian | Schedule, doses, moods, scam alerts, emergencies, activity log, daily summary |

## Read this before relying on it
- **Nothing is sent.** Calls, WhatsApp notices and alerts are simulations in a local log.
- **The guardian dashboard is on the same device.** There is no remote sync yet.
- **Reminders work only while the app is open.** Browsers cannot guarantee background alarms.
- **Offline:** the installed app, keyword rules, reminders and buttons work offline. *Speech recognition* may not: Chrome's recogniser usually needs a network.
- **Not tested with real people, real Indian-accent audio, a physical phone, or the live Gnani API.** See `docs/TESTING.md`.
- Gnani's documented STT response has **no confidence score**, so the confidence bands apply only when a score exists (device recogniser, demo panel).
- Browser speech may use the browser vendor's servers. Telugu/Hindi voices depend on what the device has; captions always show.

## Why a web app and not Flutter
The original build spec asked for Flutter with Hive. The Flutter SDK and its packages were unavailable in the build environment, so Flutter code could not have been compiled or tested.
This is an installable web app (PWA) with the same five screens and a `VoiceProvider` interface; `localStorage` behind a repository class replaces Hive. **There is no APK.**

On Android: host it over HTTPS, open it in Chrome, choose **Add to Home screen / Install app**. It can then appear in the Share menu. This has not been tested on a physical phone.

## Configuration (optional)
Copy `.env.example` to `.env` and set `GNANI_API_KEY`. The key stays on the server. A public deployment with a real key needs authentication; the built-in rate limit is only basic.

## Layout
`web/js/core` logic (no DOM) · `web/js/voice` providers · `web/js/ui` screens · `web/assets/locales` one file per language · `backend/` FastAPI · `tests/`, `backend/tests/` · `docs/` · `presentation/`

Submission files: the deck is `presentation/Aasha_Saathi_Pitch_Deck.pdf`; the video script is `docs/DEMO_VIDEO_SCRIPT.md`.

**Add a language:** add `web/assets/locales/<code>.json` (strings, keywords, speech code), list it in `index.json` and `sw.js`, add its code to `Language` in `backend/app/main.py` for Gnani, add a font if needed, and extend the scam patterns in `scam.js` (these are the one language-specific part outside the locale files).

## Tests
`npm test` · `python -m pytest -q backend/tests` · with the app running, `python tests/e2e.py http://localhost:3000` (needs Playwright).

## Troubleshooting
| Problem | Fix |
|---|---|
| Port 3000 busy | Change the mapping to `"3001:3000"` locally |
| No sound on first load | Browsers block audio until a tap; tap the mic |
| "Voice input is not available" | Use Chrome and allow the microphone, or use the demo panel |
| No Telugu/Hindi voice | Install the language voice in the device's speech settings, or set a Gnani key |
| Old screen after an update | Reload twice, or clear site data |

## Assumptions
- Setup consent covers automatic notices for emergencies, scam alerts and missed doses; nothing else is sent without a tap.
- A scheduled dose triggers within 30 minutes of its time.
- Silence escalates only after a danger phrase has been heard. Only a clearly heard "no" cancels at the question stage; an unclear answer starts the cancellable countdown.
- The mic stays closed while the countdown prompt plays, so the app cannot cancel itself. Cancel is by the green button, or by voice once the prompt ends (the prompt may use most of the 5 seconds).
- Slow speech is only a weak "low mood" hint, used when answering "How are you?".
- Telugu and Hindi greetings and reminders say "amma", as in the spec. This should become a setting (amma / nanna).
- Telugu and Hindi wording and keywords were AI-drafted and **need native-speaker review**.
- Sample phone numbers are placeholders.

## Content and licences
Code: MIT. Fonts: Noto Sans Telugu and Devanagari (SIL OFL, licences in `web/assets/fonts`). Audio: synthetic tones generated for this project. Texts: original sample bhajan lines; two lines of Tulsidas's Hanuman Chalisa; Bhagavad Gita 2.47; Quran 112 (Arabic, no audio). **Have a knowledgeable reader proofread the scripture text before publishing.**
