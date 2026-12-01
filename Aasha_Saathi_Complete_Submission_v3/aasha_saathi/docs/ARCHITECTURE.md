# Architecture

## Flutter app
```mermaid
flowchart TD
  UI[Five screens + onboarding + settings] --> M[AppModel: ChangeNotifier]
  Demo[Hidden demo panel] --> M
  M --> C[AssistantController, pure Dart]
  C --> E[ConversationEngine] --> D[ActionDispatcher]
  D --> S[Medicine, Emergency, Scam, Mood, Spiritual, Summary services]
  C --> V[VoiceProvider]
  S --> R[Repository] --> K[KeyValueStore: Hive or memory]
```
`lib/core`, `models`, `localization`, `services` (except `hive_store`, `reminder_notifications`, `share_intent`), `providers/ai` (except `backend_llm_provider`) and the controller import no Flutter code, so they can be tested quickly and behave the same on both platforms.

State uses Flutter's built-in `ChangeNotifier`/`InheritedNotifier`. A small `RouterDelegate` keeps exactly five URL destinations; settings is pushed from Guardian and onboarding replaces the shell until complete. Below 760 px the app uses a bottom bar, above it a rail (extended from 1100 px).

## AI: three layers
```mermaid
flowchart LR
  T[Speech or typed text] --> P[Offline IntentParser]
  P -->|emergency, scam, medicine confirm, yes/no, dose advice| D[ActionDispatcher]
  P -->|anything else, cloud on| L[LlmProvider via proxy] --> X[Strict validator] --> D
  L -->|timeout or error| D
  X -->|invalid| D
  D --> A[Allow-listed tools] --> Out[Templated reply]
```
- **Speech recognition** returns a transcript, plus language and confidence only if the engine reports them.
- **Understanding:** the cloud model returns JSON (intent, language, entities, action, confirmation flag, reply). The validator rejects unknown intents or tools, mismatched pairs, bad types and oversized text. The last six turns are kept in memory.
- **Execution:** nine tools: `get_medicine_schedule`, `confirm_medicine_taken`, `get_missed_medicines`, `check_suspicious_message`, `create_emergency_event`, `get_guardian_contacts`, `create_mood_event`, `retrieve_spiritual_content`, `create_daily_summary`. No tool calls a number, sends a message, edits a schedule or touches files.

The offline parser is a pattern-based fallback, **not** a language model. Open-ended natural conversation depends on the cloud model.

### Safety invariants
1. A dose is recorded without a question only when the **whole sentence** matches an allow-list of plain first-person statements, or by a button press with confirmation. Other "took it" wording gets "Did you take X?".
2. A cloud model alone can never record a dose.
3. A spoken "yes" expires after 3 minutes and is cleared by other prompts and buttons.
4. Emergency wording is checked on the device first and only opens a question.
5. Cloud free text that mentions medicines, calls, messages, safety, links or money is discarded; replies about stored data are templates.

## Medicine state
```mermaid
stateDiagram-v2
  [*] --> pending
  pending --> pending: reminder, then one repeat
  pending --> unconfirmed: no answer after repeat
  pending --> taken
  unconfirmed --> taken
  pending --> missed: window closes
  unconfirmed --> missed: window closes
  missed --> taken: late confirmation the same day
```
Defaults: repeat after 10 minutes, missed after 120. If the app opens after a window has closed, the dose goes straight to missed.

## Emergency state
```mermaid
stateDiagram-v2
  [*] --> awaitingConfirmation
  awaitingConfirmation --> countdown: yes
  awaitingConfirmation --> cancelled: no
  awaitingConfirmation --> unconfirmedConcern: 30 s silence
  countdown --> cancelled: cancel
  countdown --> alertSimulated: 10 s
```
An event restored after a restart becomes an unconfirmed concern; a countdown never resumes silently. Timers run only while the app is running.

## Voice
`VoiceProvider` has `DeviceVoiceProvider` (phone/browser engines), `GnaniVoiceProvider` (push-to-talk 16 kHz recording and WAV playback through the proxy) and `DemoVoiceProvider` (no hardware; used by tests). If Gnani speech output fails, the device voice speaks. If Gnani recognition fails, the next attempt uses the device engine until restart. Demo Mode never uses cloud services. Text is always available.

```mermaid
flowchart LR
  Mic[Microphone or text] --> VP{VoiceProvider}
  VP --> Dev[Device engines]
  VP --> Gn[GnaniVoiceProvider] --> Px[Proxy] --> V[Gnani Vachana]
  VP --> Dm[DemoVoiceProvider]
  Gn -. on failure .-> Dev
```

## Storage
JSON collections in one Hive box. Writes are queued in order. Damaged records are skipped individually and the original is kept under `<key>.corrupt`. If Hive cannot open, the app starts with memory storage and shows a warning. Retention pruning runs on each save.

```mermaid
flowchart LR
  Svc[Services] --> Repo[Repository: validate, prune, queued saves]
  Repo --> KV[KeyValueStore]
  KV --> H[Hive box]
  KV -. if Hive cannot open .-> Mem[Memory store]
  Repo -. damaged record .-> Bk[corrupt backup]
```

## Safety services
```mermaid
flowchart TD
  In[Sentence or button] --> ED[EmergencyDetector] --> ES[EmergencyService: confirm, countdown, simulated log]
  In --> SD[ScamDetector] --> SS[ScamService: risk, reasons, redaction]
  In --> DS[Dose statement allow-list] --> MS[MedicineService]
  ES --> GA[Simulated guardian alert]
  MS --> GA
  SS --> GA
```

## Backend
Stateless FastAPI proxy: `/health`, `/v1/converse`, `/v1/voice/stt`, `/v1/voice/tts`. It holds keys, validates sizes, rate-limits per client and never returns provider error bodies. It has no user database.

```mermaid
flowchart LR
  App -->|HTTPS, optional| F[FastAPI: limits and token]
  F -->|/v1/converse| A[Anthropic Messages API]
  F -->|/v1/voice/stt and tts| G[Gnani Vachana]
```

## Mobile and web
No app code imports `dart:io`. Notifications and the share channel are guarded by platform checks. Recording uses a PCM stream, so no file-system plugin is needed.

```mermaid
flowchart TD
  Shared[Shared Dart: UI, services, AI, storage interface]
  Shared --> Android[Android: notifications, share channel, device engines]
  Shared --> Web[Web: browser speech, browser storage, no background reminders]
```

## Deployment
```mermaid
flowchart LR
  GH[GitHub repository] --> CI[GitHub Actions]
  CI --> APK[APK artifact]
  CI --> Pages[GitHub Pages]
  Repo[Local clone] --> Docker[Flutter build + nginx :3000]
  App -. optional HTTPS .-> Proxy --> LLM[Anthropic API] & Gnani[Gnani Vachana]
```

## Future synchronisation (not built)
Authenticated elder and guardian accounts, server-enforced roles and consent, an append-only event queue with client-generated IDs for idempotent upload, encrypted transport and storage, push delivery with receipts and escalation, and deletion that reaches every copy. The 30-second alert target can only be measured once this exists.
