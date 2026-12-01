# Master development prompt
Give this file and the repository to any coding agent.

## Your task
Continue **Aasha Saathi**, a voice-first companion, medicine reminder and safety helper for Indians aged 65+ who are often alone, and for their sons and daughters. It exists because elders feel lonely, forget BP or diabetes medicines, hide symptoms, and face scams on phones that are hard for them to use. Initial region: Telangana, Andhra Pradesh, Maharashtra. Languages: Telugu, Hindi, English. It is not a doctor, diagnostic device, family replacement or certified emergency service.

Read first: `README.md`, `docs/DEVELOPMENT_STATUS.md`, `docs/ARCHITECTURE.md`, `docs/PRIVACY_AND_SAFETY.md`. Full original requirements: `docs/ORIGINAL_PROJECT_BRIEF.md`.

## Rules
1. Preserve working behaviour. Extend the architecture; do not rewrite it without a documented reason.
2. Run `npm test`, `python -m pytest -q backend/tests` and `python tests/e2e.py <url>` before and after changes. Never report a test you did not run.
3. `docker compose up --build` must show the app on port 3000 with no `.env` and no keys.
4. Keys stay on the server. Take provider formats from official docs; never invent endpoints or confidence scores.
5. All inputs go through `Controller.handle`. No demo-only logic paths.
6. User-facing sentences live in locale files. (Fixed exceptions: demo panel, simulation log lines, start-up error.)
7. Safety invariants, each with a test: danger phrases are checked before the confidence gate; silence alone never alerts; shared text never triggers an emergency; the mic is closed while the countdown prompt plays; that prompt contains no cancel word; the countdown does not wait for speech or network; simulations stay labelled; never call a message safe.
8. Never present targets as results or simulated actions as real.

## Map
| File | Contents |
|---|---|
| `web/js/main.js` | Boot, browser adapters, voice callbacks, share handling |
| `web/js/core/controller.js` | States, timers, medicine, scam, emergency, summary |
| `web/js/core/nlu.js` / `scam.js` / `store.js` / `setup.js` | Understanding / detector / data / validation |
| `web/js/voice/providers.js` | `VoiceProvider`: canListen, listen(lang, {onSpeech,onResult,onSilence,onError}), stop, speak, cancelSpeech; Local, Gnani, Demo, Router |
| `web/js/ui/screens.js`, `setup-view.js`, `demo-panel.js`, `dom.js` | UI (text only, no innerHTML) |
| `web/assets/locales/*.json`, `content.json` | Strings, keywords, sample content |
| `web/sw.js`, `manifest.webmanifest`, `styles.css`, `index.html` | PWA and design |
| `backend/app/main.py`, `gnani.py`, `config.py` | API, provider, settings |
| `tests/`, `backend/tests/` | Logic, provider, browser, voice-path and API tests |

Models: see `docs/DATABASE_SCHEMA.md`. Stack reasons: `docs/TECH_STACK.md`. Stack note: Flutter + Hive was requested originally; a PWA was built because Flutter was unavailable to the builder.
When you change cached web files, bump `CACHE` in `sw.js`.

## Priorities, in order
1. CI Docker job green; test on a real Android phone.
2. Native-speaker review of strings, keywords, scam patterns and scripture text.
3. Measure recognition misses and false alarms with consented elder audio; validate live Gnani.
4. Consented remote guardian sync with authentication and delivery acknowledgement.
5. Reliable background reminders (native Android).
6. Verified emergency integration, only with consent and a tested escalation policy.
7. amma/nanna setting, licensed audio, Marathi.

Demo: `docs/DEMO_VIDEO_SCRIPT.md`. Roadmap: `docs/ROADMAP.md`.
