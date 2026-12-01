# API Integration
## Gnani
**Not integrated.** `GnaniVoiceProvider` is a stub reporting `notConfigured`; `/stt` returns 501. I have not verified Gnani's official request formats and no endpoints are invented here. To integrate: obtain official docs and credentials, add audio capture (e.g. a recording plugin), implement `/stt` and `/tts` in the backend, then flip `isAvailable()`.
## LLM
Backend `POST /chat` → Anthropic Messages API (`x-api-key`, `anthropic-version: 2023-06-01`). Model from `LLM_MODEL` (default `claude-sonnet-5-5`, unverified; confirm against current docs).
## Environment variables
See `.env.example`. Flutter: `--dart-define=BACKEND_URL=...`.
## Fallbacks / missing credentials
No `BACKEND_URL` → rule engine. Backend without key → 503 → rule engine. Gnani unconfigured → device voice → demo voice. Device STT missing/denied → typed input.
