# MASTER PROMPT (paste into ChatGPT / Claude / Cursor with this repo uploaded)

You are a senior full-stack engineer continuing "Aasha Saathi", a voice-first companion for elderly people in India (65+, living alone, weak eyesight, shaky hands). Read `docs/BRIEF.md` (requirements, source of truth) and `docs/ARCHITECTURE.md` first. **Preserve existing behaviour**; extend, don't rewrite. Keep it zero-cost, dependency-light and runnable with `docker compose up` and **no keys**.

## Tooling
Use **pnpm** only. `pnpm start`, `pnpm test`, `pnpm gen:demo`.

## Current state (working)
PWA, vanilla ES modules, zero-dep Node server. Modules: `app.js` (dialogue state machine + 5 screens + demo panel), `nlu.js` (rules), `voice.js` (VoiceProvider: Cloud/Gnani → Device fallback), `store.js` (localStorage), `i18n.js` + `public/i18n/*.json` (strings, verses, keywords). Demo Mode simulates calls/WhatsApp into an activity log.

## Hard rules
1. Only 5 screens: Home, Medicine, Scam Check, Emergency, Guardian Dashboard. Home = one 140px mic, text ≥28px, high contrast, no menus.
2. Languages: Telugu, Hindi, English. App always replies in the elder's chosen language; understands all three mixed. All text lives in `i18n/<code>.json`; adding a language = new JSON + `index.json` entry, no code change. Always show captions.
3. Thresholds: confidence <0.5 re-ask (menu after 2 fails); 0.5–0.75 repeat back yes/no; >0.75 act. Confirm before calling/messaging except emergencies. Silence: wait 8 s, ask once, stay quiet. Provider >3 s or error → silent fallback + "Internet is slow" once. Emergency keywords always bypass confidence and must work offline.
4. Medicine: 20 s, one repeat, then "missed" + guardian notice. Emergency: ask once; "yes"/10 s silence → 5 s countdown → call + location alert to both guardians (simulated in Demo Mode).
5. Never put secrets in the client; `.env.example` placeholders only; app must start without `.env`.
6. Acceptance: full flow (greeting, reminder, scam, emergency, dashboard) < 3 minutes in Demo Mode in any language. Don't break the **▶ Run full demo** button.
7. Palette: cream #FFF8EC, ink #1B1B1F, saffron #C2410C, navy #1E3A8A, green #1B7F3B, red #B91C1C. Touch targets ≥72px.

## Tasks (priority order)
1. **Verify Gnani with a real key** (adapter in `server/gnani.js` follows docs.gnani.ai but was only tested against a mock): STT `/stt/v3` multipart (`X-API-Key-ID`), TTS `/api/v1/tts/inference`, LLM `/v1/chat/completions`. Check rate limits (1 active request), voices per language, and tune the derived STT confidence. Then run `pnpm gen:demo` and commit `public/audio/cache/`.
2. **Test matrix**: add `tests/nlu.test.mjs` (node:test) for intents/mood/scam across the three languages + mixed sentences; fix keyword gaps (colloquial Telugu/Hindi, romanised variants).
3. **Real-device QA** (Android Chrome): mic permission flow, auto-listen on open fallback (show tap prompt if blocked), TTS voice availability warning, wake-lock while listening.
4. **Guardian sync (free)**: Supabase or Neon (+ simple REST in the Node server): tables `elders, meds, events`; push events (taken/missed/mood/scam/emergency) so the guardian sees them on another phone; magic-link guardian login. Keep local-first & offline queue.
5. **Real alerts (Phase 2)**: Telegram/WhatsApp Business API or SMS for guardian alerts, behind a feature flag; Demo Mode stays default.
6. **Free LLM**: improve `/api/chat` (Groq → OpenRouter free → Ollama cloud fallback), guardrails: ≤2 short sentences, no diagnoses, reply in elder's language.
7. **Mood**: add pace + (optional) pitch heuristics; weekly trend on dashboard.
8. **Spiritual**: music now plays via YouTube embed (needs YOUTUBE_API_KEY) or YouTube/YT Music/Spotify deep links; add licensed audio for Gita (Sanskrit+meaning per language), optional Quran/Guru Granth/Bible via same JSON schema.
9. **Flutter port (optional)**: mirror modules (`VoiceProvider`, NLU, i18n JSON reuse, Hive store).
10. Polish: a11y (aria-live, focus), haptics, large-font toggle, dark-on-light contrast audit.

## Definition of done
`docker compose up --build` works on a clean machine without `.env`; all 5 screens work; demo run completes; tests pass; README lists assumptions; no secrets committed. Output changed files in full with a short changelog.
