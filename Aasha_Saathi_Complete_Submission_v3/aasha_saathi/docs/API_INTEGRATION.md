# API integration

All keys live in the proxy (`backend/`). The app receives only `BACKEND_URL` and an optional `BACKEND_TOKEN` at build time. Anything built into the app is public.

**No live provider call has been made.** The proxy is tested with mocked responses.

## Gnani (Vachana)
Official documentation: [quick start](https://docs.gnani.ai/api/introduction/quick-start) and [TTS REST](https://docs.gnani.ai/api/TTS/tts-inference). Re-check them before use.

| | Speech to text | Text to speech |
|---|---|---|
| Endpoint | `POST https://api.vachana.ai/stt/v3` | `POST https://api.vachana.ai/api/v1/tts/inference` |
| Auth header | `X-API-Key-ID` | `X-API-Key-ID` |
| Request | multipart `audio_file`, `model`, `language_code` | JSON `text`, `model`, `voice`, `language`, `speed`, `audio_config` |
| Response | JSON with `transcript` | WAV bytes |

Confirm with your account that your chosen model and voice support Telugu, Hindi and English. The default voice `Nalini` with `timbre-v2.5` follows the documentation example; Telugu output with that pair is **unverified**. Set `GNANI_TTS_VOICE` and `GNANI_TTS_MODEL` to a supported pair. The in-app voice list controls the device voice only. The app caps recording at 15 s; the proxy caps audio at 2 MB and text at 1500 characters.

## Cloud LLM
The proxy uses the [Anthropic Messages API](https://docs.claude.com/en/api/messages): `POST /v1/messages` with `x-api-key` and `anthropic-version: 2023-06-01`. `LLM_MODEL` defaults to `claude-haiku-5-5`. To change provider, edit only `converse()` in `backend/app.py`; keep the `{"raw": "<model text>"}` response.

Expected model JSON:
```json
{"intent":"confirm_medicine_taken","language":"te","entities":{"type":"bp"},
 "action":"confirm_medicine_taken","requires_confirmation":false,"response":"..."}
```

## Proxy endpoints
| Route | Body | Reply |
|---|---|---|
| `GET /health` | none | which keys are configured |
| `POST /v1/converse` | `utterance`, `language`, `history` | `raw` |
| `POST /v1/voice/stt` | `audio_file`, `language_code` | `transcript`, maybe `detected_language_code` |
| `POST /v1/voice/tts` | `text`, `language`, `speed` | `audio/wav` |

## Environment variables
| Name | Purpose |
|---|---|
| `LLM_API_KEY`, `LLM_MODEL` | cloud model |
| `GNANI_API_KEY`, `GNANI_STT_MODEL`, `GNANI_TTS_MODEL`, `GNANI_TTS_VOICE` | speech |
| `ALLOWED_ORIGINS` | comma-separated web origins |
| `BACKEND_TOKEN` | optional shared bearer token |
| `RATE_LIMIT_PER_MINUTE` | per client address, in memory |

`docker compose` reads `.env`; running uvicorn directly needs the variables exported. A shared token is not user authentication. Do not expose this proxy publicly with paid keys without real authentication, quotas and TLS. Behind a reverse proxy the simple rate limit may see one address for everyone.

## When something is missing
| Situation | Behaviour |
|---|---|
| No `BACKEND_URL` | Cloud switches hidden; offline rules and device voice |
| Demo Mode on | No cloud calls |
| Missing key | Proxy returns 503; app falls back |
| Provider or network error, or no reply in 8 s (AI) | Offline rules, with a notice |
| Invalid model JSON | Same fallback |
| Gnani output fails | Device voice |
| Gnani recognition fails | Notice; next attempt uses the device engine; typing works |
