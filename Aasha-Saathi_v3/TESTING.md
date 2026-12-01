# Testing report (29 Nov 2026)
| Check | Result |
|---|---|
| `node --test` logic, flows, providers (localisation, intents, mixed language, reminders, scam, emergency, countdown, persistence, fallback, 3 s timeout, summaries) | 33 passed |
| `pytest backend/tests` (no-key start, request shapes against a mock transport, errors, timeout, limits) | 13 passed |
| `tests/e2e.py` in headless Chromium, real timers, te/hi/en | Passed, about 13 s per language |
| `tests/e2e_voice.py device` (stand-in SpeechRecognition) | Passed |
| `tests/e2e_voice.py gnani` (fake mic → WAV → backend → **mock** server) | Passed |
| `docker compose config` | Valid |
| `docker compose build` / `up` | **Not run to completion**: base image blocked (403) |
| Closest substitute | Fresh virtualenv with `requirements.txt` only, started with the Dockerfile's uvicorn command, on Python 3.13 (image uses 3.12) |
| GitHub Actions workflow | **Not run** (runs after you push) |
| Real speech, accents, noise, speakers, physical Android, live Gnani, screen reader | **Not tested** |

The browser test checks: setup validation, 140 px mic, greeting, reminder and mixed-language confirmation, scam warning, countdown timing, Cancel visible at 360×640, three simulated actions, dashboard and summary numbers, reload persistence, simulated API failure and offline, low confidence menu, sample player, fonts, share link, real network-off reload, no external requests and no console errors.
It drives the demo panel, so it does **not** measure recognition accuracy.

## Bugs found and fixed during testing and review
Dashboard summary numbers were blank; the open mic could hear the countdown prompt and cancel an emergency; extra words hid chest-pain phrases; a subject change left a dose pending for ever; chat or music state could block reminders; "good morning" counted as a good mood.

## Run
```sh
npm test
python -m pytest -q backend/tests
pip install playwright && python -m playwright install chromium
python tests/e2e.py http://localhost:3000
# Voice paths: python tests/e2e_voice.py device http://localhost:3000
# Gnani path: python tests/mock_gnani.py; start a second server on 3001 with
#   GNANI_API_KEY=mock GNANI_BASE_URL=http://127.0.0.1:8899
#   then python tests/e2e_voice.py gnani http://localhost:3001
```

## Manual checklist before submitting
- [ ] Fresh clone on another computer: `docker compose up --build`
- [ ] CI `docker` job is green
- [ ] Real microphone in Chrome: greeting, reminder, scam, emergency in each language
- [ ] Native speaker has read the Telugu and Hindi captions
- [ ] Video is public or unlisted and at most 3:00
