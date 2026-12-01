# Aasha Saathi – voice-first companion for elders (prototype v0.2)
Package manager: **pnpm** (zero runtime dependencies). Node ≥ 20.

```bash
cp .env.example .env          # paste your keys (all optional)
corepack enable && pnpm install
pnpm start                    # http://localhost:3000  (Chrome; mic needs localhost or HTTPS)
# Docker:  docker compose up --build
pnpm test                     # NLU / scam / i18n tests
pnpm gen:demo                 # needs GNANI_API_KEY: pre-generates every voice clip locally
```

## Keys (.env) – the app starts without any
| Key | Enables |
|---|---|
| `GNANI_API_KEY` | STT (Prisma v3.0, `/stt/v3`), TTS (Timbre v3.0, `/api/v1/tts/inference`), LLM chat (`evon-v3.5`) – per docs.gnani.ai |
| `YOUTUBE_API_KEY` | YouTube Data API v3 (free quota): bhajans/songs play **inside the app** |
| `GROQ_API_KEY` / `OPENROUTER_API_KEY` | free chat fallback if no Gnani key |
Never commit `.env` (git-ignored). Keys stay on the server.

## Voice chain (automatic fallback)
1. **Local audio cache** – `public/audio/cache/*.mp3` (made by `pnpm gen:demo` or saved automatically after every Gnani TTS call). Plays offline, costs nothing.
2. **Gnani cloud** (STT/TTS). >3 s or error → silently falls back, says "Internet is slow" once.
3. **On-device AI** (Setup → "Use on-device AI models"): Whisper-tiny STT + Kokoro English TTS in the browser via transformers.js (downloads once). *Whisper-tiny is weak for Telugu; Kokoro is English-only. Untested on real devices.*
4. **Browser Web Speech** (always available in Chrome).
Gnani STT returns no confidence score, so the app derives one (empty = 0, very short = 0.4, truncated = 0.6, else 0.85); the 0.5 / 0.75 rules use that. Real confidence works with device voice.

## Music (voice: "Play Hanuman Chalisa", "play <anything>", "stop")
- With `YOUTUBE_API_KEY`: searches YouTube and plays it in an embedded player (YouTube / YT Music setting).
- Without: opens YouTube / YouTube Music / Spotify search (Android app via intent, else web) **and** shows one big green ▶ button, because browsers may block links opened after a voice command.
- Choose the app in Family → Setup → Music app. Say "stop" to stop.

## Demo (no microphone, real voices)
Long-press the 🙏 logo → **▶ Run full demo**. Plays the *elder's* line (different voice) then Aasha's reply: greeting → mood → reminder → scam → emergency → dashboard, in the chosen language (~2 min). Other buttons inject single sentences, low/medium confidence, and the reminder.
Run `pnpm gen:demo` once with your Gnani key and commit `public/audio/cache/` so the demo sounds identical for anyone, offline, with no key.

## Assumptions
- PWA (Docker needs a web app); logic ports to Flutter later. Demo Mode is always on: calls/WhatsApp are simulated and logged.
- Gnani adapter is written from the official docs and tested only against a mock server (no real key available to me) – verify with your key. TTS voices default to Timbre v3.0 `Lakshmi` (Aasha) and `Avinash` (elder); change via env.
- Voices are tied to cache keys by exact text; changing a string means regenerating clips.
- Guardian dashboard shares the device. Setup lives in the Guardian screen (keeps 5 screens). Not a medical device.
- Pocket TTS: no browser build I could verify, so Kokoro is used; swap inside `LocalProvider.speak`.
