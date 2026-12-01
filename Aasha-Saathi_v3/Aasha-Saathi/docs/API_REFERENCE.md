# API
| Method | Path | Request | Success |
|---|---|---|---|
| GET | `/api/health` | — | `{"status":"ok"}` |
| GET | `/api/config` | — | `{"gnani_configured":false,"demo_mode":true}` |
| POST | `/api/stt` | multipart `audio` (WAV, ≤1.5 MB), `language` en-IN / hi-IN / te-IN | `{"transcript":"…","confidence":null,"detected_language":"hi-IN"}` |
| POST | `/api/tts` | `{"text":"…(≤500)","language":"te-IN"}` | `audio/wav` |

```sh
curl -F audio=@speech.wav -F language=hi-IN http://localhost:3000/api/stt
curl -H 'Content-Type: application/json' -d '{"text":"नमस्ते","language":"hi-IN"}' http://localhost:3000/api/tts -o out.wav
```
Errors: 413 too large, 415 not WAV, 422 invalid, 429 rate limit (40/min per client), 503 `key_not_set`, 504 `provider_timeout`, 502 `provider_unreachable` / `provider_http_<code>` / `provider_bad_response`.

## Upstream (Gnani), as documented on 29 Nov 2026
- Auth header `X-API-Key-ID`, base `https://api.vachana.ai`
- STT `POST /stt/v3`: `audio_file`, `model=prisma-v3.0`, `language_code=indic-auto` ([quick start](https://docs.gnani.ai/api/introduction/quick-start))
- TTS `POST /api/v1/tts/inference`: text, voice, model, language, speed, audio_config ([TTS](https://docs.gnani.ai/api/TTS/tts-inference))

**Verify with a real key:** no live call has been made. Check that the voice `Lakshmi` with `timbre-v3.0` works for your account and sounds right in Telugu and Hindi.
