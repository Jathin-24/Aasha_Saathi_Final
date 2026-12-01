# Architecture
```mermaid
flowchart LR
  Mic[User tap] --> V[VoiceProvider chain<br/>Gnani stub > Device > Demo]
  V -->|transcript| E[ConversationEngine]
  T[Typed text / Demo panel] --> E
  E -->|1 always| EM[EmergencyDetector]
  E -->|2 optional| L[LLMProvider -> Backend proxy]
  L --> P[parseIntent validation]
  P -->|invalid/unavailable| R[RuleUnderstander]
  E --> D[AppServices.dispatch<br/>whitelist]
  D --> S[(Hive / Memory store)]
  D --> UI[Five screens]
```
## Layers
1. **Speech**: `VoiceProvider` returns transcript, language, confidence only if the engine reports it, and typed errors. Fallback chain; one user-initiated session at a time.
2. **Understanding**: LLM (optional) returns structured JSON, validated in Dart. Rule understander handles offline/mixed-language.
3. **Execution**: `AppServices.dispatch` accepts only 9 whitelisted tools. LLM cannot call, message, edit schedules/dosage, or run code. Replies are composed from executed results.

## Safety services (deterministic)
Emergency phrases (te/hi/en), scam rules, dose status derivation (pending <15 min, unconfirmed 15–60, missed ≥60; assumption), reminder cadence.
## Storage
Hive collections as JSON; MemoryStore fallback on failure/tests.
## Mobile/web
Single codebase; `speech_to_text`/`flutter_tts` have browser support varying by browser. No `dart:io` in app code. Notifications: not implemented.
## Backend
FastAPI proxy (`/chat`, `/health`, `/stt` stub). Holds keys, server-side prompt, rate limit, CORS allow-list.
```mermaid
flowchart TB
  Dev[Flutter build web] --> Host[Static host: Firebase / Netlify / Cloudflare Pages / nginx container]
  App[Flutter app] -.optional.-> API[FastAPI proxy] --> LLM[Cloud LLM]
```
## Future sync
Guardian sync would need auth, encrypted transport, consent records, and server storage; not built.
