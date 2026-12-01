# Architecture

## Why a PWA (not Flutter) for the hackathon
The hackathon grader runs `docker-compose up` and opens a port. A Flutter-Android APK cannot do that. A **PWA** installs on Android like an app (Share-to-Aasha via Web Share Target, offline via service worker), runs in Docker, and works with zero keys. The `VoiceProvider` + i18n + NLU modules are plain JS and port 1:1 to Flutter later (see MASTER_PROMPT.md).

## Diagram
```mermaid
flowchart LR
  subgraph Browser/PWA
    UI[5 screens + caption] --> DM[Dialogue manager app.js]
    DM --> NLU[nlu.js rules: intents, mood, scam]
    DM --> V[Voice manager voice.js]
    DM --> ST[(store.js localStorage)]
    DM --> I18N[i18n/en,hi,te.json]
    V -->|primary| CP[CloudProvider]
    V -->|fallback/offline| DP[DeviceProvider Web Speech]
    SW[sw.js offline cache]
  end
  CP --> SRV
  subgraph Docker: Node server zero-deps
    SRV[server/index.js] -->|/api/stt /api/tts| G[Gnani AI]
    SRV -->|/api/chat| LLM[Groq or OpenRouter free tier]
  end
  DM -.demo mode.-> SIM[Simulated WhatsApp/Call → activity log]
```

## File tree
```
aasha-saathi/
├─ docker-compose.yml  Dockerfile  package.json  .env.example  .gitignore  README.md
├─ server/index.js          static + /api/health /api/stt /api/tts /api/chat (keys stay server-side)
├─ public/
│  ├─ index.html style.css manifest.json sw.js icon.svg
│  ├─ i18n/ index.json en.json hi.json te.json   (strings + verses + keywords per language)
│  ├─ audio/ (drop hanuman_chalisa.mp3 here; else text is read by TTS)
│  └─ js/ app.js (dialogue, screens, demo panel) · nlu.js · voice.js · store.js · i18n.js
└─ docs/ BRIEF.md ARCHITECTURE.md MASTER_PROMPT.md DEMO_SCRIPT.md LAUNCH_PLAN.md PITCH_DECK.pdf
```

## Tech stack (all free-tier)
| Concern | Choice | Why |
|---|---|---|
| Voice STT/TTS | Gnani AI (Indic) via server proxy; fallback Web Speech API | Indic accuracy; fallback = zero cost, offline-capable |
| Understanding | Rule-based keywords across 3 languages | Offline, deterministic, safe for emergencies |
| Open chat | Groq `llama-3.1-8b-instant` or OpenRouter `:free` model | Free tiers; canned reply if no key |
| Storage | localStorage on device (Hive equivalent) | Privacy; later Supabase/Neon sync for real guardian phones |
| Hosting | Docker (any VPS/Render/Fly free tier) | One command |

## Palette (high contrast, WCAG AA+)
Cream `#FFF8EC` bg · Ink `#1B1B1F` text · Saffron `#C2410C` mic/primary · Navy `#1E3A8A` header/actions · Green `#1B7F3B` listening/taken · Red `#B91C1C` SOS/danger.

## Key decisions / assumptions
- Single `deliver()` input path: mic, demo panel and share target all feed the same dialogue → testable without a mic.
- Emergency keywords bypass confidence checks (always err toward alerting).
- Gnani endpoints in `server/index.js` are an **adapter to verify against Gnani's official docs**; without keys the app silently uses device voice.
- Guardian "dashboard" is on the same device in the prototype; real multi-device alerts need the Supabase/Neon + push/WhatsApp Business API step (Phase 2).
- Bhajan audio isn't bundled (copyright); place a licensed file at `public/audio/hanuman_chalisa.mp3`.

## v0.2 changes
- Server split: `server/index.js` (routes), `server/gnani.js` (STT/TTS/LLM adapter + disk cache), `server/env.js` (.env loader). Endpoints: `/api/health /api/stt /api/tts /api/chat /api/music`.
- Client: `voice.js` chain = local cache → Gnani → on-device AI → Web Speech; 16 kHz WAV recorder with silence detection; `music.js` (YouTube embed or YouTube/YT Music/Spotify deep links); `demo-script.json` (elder lines per language).
- Tooling: pnpm (`packageManager` pinned), `pnpm gen:demo`, `pnpm test`.
